data "aws_eks_cluster" "cluster" {
  name = "side-project-eks"
}

data "aws_subnet" "cluster" {
  for_each = toset(data.aws_eks_cluster.cluster.vpc_config[0].subnet_ids)
  id       = each.key
}

data "aws_security_groups" "eks_nodes" {
  filter {
    name   = "vpc-id"
    values = [data.aws_eks_cluster.cluster.vpc_config[0].vpc_id]
  }

  tags = {
    "karpenter.sh/discovery" = data.aws_eks_cluster.cluster.name
  }
}

locals {
  subnets_by_zone = {
    for subnet in data.aws_subnet.cluster : subnet.availability_zone => subnet.id...
  }
}

module "waiting_node" {
  source   = "terraform-aws-modules/eks/aws//modules/eks-managed-node-group"
  version  = "20.37.2"
  for_each = local.subnets_by_zone

  name                   = "waiting-node-${substr(each.key, -1, 1)}"
  use_name_prefix        = false
  cluster_name           = data.aws_eks_cluster.cluster.name
  cluster_version        = data.aws_eks_cluster.cluster.version
  cluster_endpoint       = data.aws_eks_cluster.cluster.endpoint
  cluster_auth_base64    = data.aws_eks_cluster.cluster.certificate_authority[0].data
  cluster_service_cidr   = data.aws_eks_cluster.cluster.kubernetes_network_config[0].service_ipv4_cidr
  subnet_ids             = each.value
  vpc_security_group_ids = data.aws_security_groups.eks_nodes.ids
  ami_type               = "AL2023_x86_64_STANDARD"
  instance_types         = ["t3.small"]
  capacity_type          = "ON_DEMAND"
  min_size               = 1
  max_size               = 1
  desired_size           = 1

  node_repair_config = {
    enabled = true
  }

  labels = {
    role = "waiting"
  }

  taints = {
    dedicated = {
      key    = "dedicated"
      value  = "waiting"
      effect = "NO_SCHEDULE"
    }
  }
}
