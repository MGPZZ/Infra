resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.name}-vpc"
  }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.name}-igw"
  }
}

resource "aws_subnet" "public" {
  for_each = var.public_subnets

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr_block
  availability_zone       = each.value.az
  map_public_ip_on_launch = true

  tags = {
    Name                     = "${var.name}-public-subnet-${each.key}"
    "kubernetes.io/role/elb" = "1"
  }
}

resource "aws_subnet" "private" {
  for_each = var.private_subnets

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr_block
  availability_zone       = each.value.az
  map_public_ip_on_launch = false

  tags = merge(
    {
      Name = "${var.name}-private-subnet-cluster-${each.key}"
    },
    var.karpenter_cluster_name != "" ? {
      "karpenter.sh/discovery" = var.karpenter_cluster_name
    } : {}
  )
}

# Pod prefix는 .32~.239에 예약하고 .4~.31 및 .240~.254는 개별 IP 할당에 사용합니다.
resource "aws_ec2_subnet_cidr_reservation" "pod_prefix" {
  for_each = {
    for pair in setproduct(keys(var.private_subnets), keys(var.pod_prefix_ranges)) :
    "${pair[0]}-${pair[1]}" => {
      subnet_key = pair[0]
      range_cfg  = var.pod_prefix_ranges[pair[1]]
    } if var.enable_cidr_reservations
  }

  subnet_id        = aws_subnet.private[each.value.subnet_key].id
  cidr_block       = cidrsubnet(var.private_subnets[each.value.subnet_key].cidr_block, each.value.range_cfg.newbits, each.value.range_cfg.netnum)
  reservation_type = var.reservation_type
}

# Public Route Table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = {
    Name = "${var.name}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# Private Route Tables (AZ별로 분리해 NAT 장애 우회 지원)
resource "aws_route_table" "private" {
  for_each = var.private_subnets

  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.name}-private-rt-${each.key}"
  }
}

resource "aws_route_table_association" "private" {
  for_each = aws_subnet.private

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private[each.key].id
}
