data "aws_security_group" "valkey_clients" {
  name   = "side-project-eks-node-sg"
  vpc_id = data.aws_eks_cluster.cluster.vpc_config[0].vpc_id
}

resource "aws_security_group" "valkey" {
  name        = "side-project-waiting-room-valkey"
  description = "Allow Valkey TLS connections from EKS nodes"
  vpc_id      = data.aws_eks_cluster.cluster.vpc_config[0].vpc_id

  ingress {
    description     = "Valkey TLS from EKS nodes"
    from_port       = 6379
    to_port         = 6380
    protocol        = "tcp"
    security_groups = [data.aws_security_group.valkey_clients.id]
  }
}

module "waiting_room_valkey" {
  source = "../../../../modules/19-valkey"

  name                 = "side-project-waiting-room"
  security_group_id    = aws_security_group.valkey.id
  subnet_ids           = data.aws_eks_cluster.cluster.vpc_config[0].subnet_ids
  major_engine_version = "7"
}
