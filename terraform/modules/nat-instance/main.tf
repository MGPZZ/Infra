data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

resource "random_id" "nat_id" {
  byte_length = 4
}

resource "aws_iam_role" "nat_ssm_role" {
  name = "${var.name}-ssm-role-${random_id.nat_id.hex}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "nat_ssm_attach" {
  role       = aws_iam_role.nat_ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "nat_ssm_profile" {
  name = "${var.name}-ssm-profile-${random_id.nat_id.hex}"
  role = aws_iam_role.nat_ssm_role.name
}

resource "aws_instance" "nat" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = var.security_group_ids
  key_name               = var.key_name
  iam_instance_profile   = aws_iam_instance_profile.nat_ssm_profile.name

  source_dest_check = false

  user_data = <<-EOF
              #!/bin/bash
              sysctl -w net.ipv4.ip_forward=1
              echo "net.ipv4.ip_forward = 1" > /etc/sysctl.d/custom-ip-forwarding.conf

              yum install -y iptables-services
              systemctl enable iptables
              systemctl start iptables

              iptables -P FORWARD ACCEPT
              iptables -I FORWARD -j ACCEPT
              iptables -t nat -A POSTROUTING -s ${var.vpc_cidr} -j MASQUERADE
              iptables -t mangle -A FORWARD -p tcp --tcp-flags SYN,RST SYN -j TCPMSS --clamp-mss-to-pmtu
              iptables-save > /etc/sysconfig/iptables
              EOF

  tags = {
    Name = var.name
    Role = "NAT-Instance"
  }
}

resource "aws_eip" "nat_eip" {
  domain = "vpc"

  tags = {
    Name = "${var.name}-eip"
  }
}

resource "aws_eip_association" "nat_eip_assoc" {
  instance_id   = aws_instance.nat.id
  allocation_id = aws_eip.nat_eip.id
}

# AZ별 기본 Egress 경로 (NAT Controller가 장애 시 반대 AZ NAT ENI로 전환)
resource "aws_route" "private_nat_default" {
  count = var.private_route_table_id != null ? 1 : 0

  route_table_id         = var.private_route_table_id
  destination_cidr_block = "0.0.0.0/0"
  network_interface_id   = aws_instance.nat.primary_network_interface_id

  lifecycle {
    ignore_changes = [network_interface_id]
  }
}

# Failback 검사용 고정 경로: 기본 경로를 우회해도 복구 검사는 원래 AZ의 NAT를 통과합니다.
resource "aws_route" "nat_recovery_probe" {
  for_each = var.private_route_table_id != null ? toset(var.recovery_probe_ips) : toset([])

  route_table_id         = var.private_route_table_id
  destination_cidr_block = "${each.value}/32"
  network_interface_id   = aws_instance.nat.primary_network_interface_id
}
