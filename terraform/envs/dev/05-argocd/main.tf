data "aws_caller_identity" "current" {}

data "terraform_remote_state" "bootstrap" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.bootstrap_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

data "terraform_remote_state" "eks" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.eks_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

data "terraform_remote_state" "iam_irsa" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.iam_irsa_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

data "terraform_remote_state" "addons" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.addons_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

locals {
  account_id = data.aws_caller_identity.current.account_id

  # GitOps 저장소에 개인 계정 ID·도메인·버킷·IRSA를 하드코딩하지 않고 현재 배포 대상 계정의 값을 동적 주입
  cluster_values_override = {
    awsAccountId   = local.account_id
    region         = var.aws_region
    ecrRegistry    = "${local.account_id}.dkr.ecr.${var.aws_region}.amazonaws.com"
    domain         = var.domain_name
    clusterName    = local.eks_cluster_name
    targetRevision = var.gitops_target_revision
    buckets = {
      cnpgBackup    = data.terraform_remote_state.bootstrap.outputs.cnpg_backup_bucket_name
      thanosMetrics = data.terraform_remote_state.bootstrap.outputs.thanos_bucket_name
    }
    irsa = {
      cnpgRoleArn          = data.terraform_remote_state.iam_irsa.outputs.cnpg_role_arn
      thanosRoleArn        = data.terraform_remote_state.iam_irsa.outputs.thanos_role_arn
      natControllerRoleArn = data.terraform_remote_state.iam_irsa.outputs.nat_controller_role_arn
    }
    features = {
      cloudflareTunnel = var.enable_cloudflare_tunnel
    }
  }
}

module "argocd" {
  source = "../../../modules/argocd"

  environment             = var.environment
  priority_class_name     = data.terraform_remote_state.addons.outputs.priority_class_names["service-critical"]
  gitops_repo_url         = var.gitops_repo_url
  gitops_target_revision  = var.gitops_target_revision
  deploy_root_application = var.deploy_root_application
  extra_value_files       = var.extra_value_files
  cluster_values_override = local.cluster_values_override
}
