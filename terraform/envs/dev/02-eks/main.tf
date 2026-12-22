data "terraform_remote_state" "network" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.network_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

module "eks" {
  source = "../../../modules/eks"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version
  vpc_id          = data.terraform_remote_state.network.outputs.vpc_id
  subnet_ids      = data.terraform_remote_state.network.outputs.private_subnet_ids

  node_security_group_tags = {
    "karpenter.sh/discovery" = var.cluster_name
  }

  admin_users = var.eks_admin_users

  node_group_defaults = {
    ami_type               = "AL2023_x86_64_STANDARD"
    vpc_security_group_ids = [data.terraform_remote_state.network.outputs.eks_node_sg_id]
    node_repair_config = {
      enabled = true
    }
  }

  ebs_csi_node_selector = {
    "ebs-csi-enabled" = "true"
  }

  node_groups = var.node_groups
}
