data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_partition" "current" {}

data "terraform_remote_state" "bootstrap" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.bootstrap_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

data "terraform_remote_state" "network" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.network_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

# 1. 기존 VPC/서브넷을 공유하는 임시 KRR 검증 전용 EKS 클러스터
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

locals {
  cnpg_backup_bucket_name = data.terraform_remote_state.bootstrap.outputs.cnpg_backup_bucket_name
  thanos_bucket_name      = data.terraform_remote_state.bootstrap.outputs.thanos_bucket_name
}

# 2. 검증 클러스터용 AWS Load Balancer Controller IRSA
data "http" "aws_lb_controller_policy" {
  url = "https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v3.4.0/docs/install/iam_policy.json"
}

module "aws_lb_controller_iam" {
  source = "../../../modules/iam-irsa"

  role_name                  = "${module.eks.cluster_name}-aws-lb-controller"
  policy_name                = "${module.eks.cluster_name}-aws-lb-controller"
  policy_description         = "IAM policy for validation cluster AWS Load Balancer Controller"
  policy_json                = data.http.aws_lb_controller_policy.response_body
  oidc_provider_arn          = module.eks.oidc_provider_arn
  namespace_service_accounts = ["kube-system:aws-load-balancer-controller"]
}

# 3. 검증 클러스터용 CNPG S3 IRSA
module "cnpg_irsa" {
  source = "../../../modules/iam-irsa"

  role_name                  = "${var.name_prefix}-cnpg-s3-role"
  policy_name                = "${var.name_prefix}-cnpg-s3-policy"
  policy_description         = "IAM Policy for validation CNPG to access S3 backup bucket"
  force_detach_policies      = true
  oidc_provider_arn          = module.eks.oidc_provider_arn
  namespace_service_accounts = ["backend:side-project-db"]

  policy_statements = [
    {
      effect  = "Allow"
      actions = ["s3:PutObject", "s3:GetObject", "s3:DeleteObject", "s3:ListBucket"]
      resources = [
        "arn:${data.aws_partition.current.partition}:s3:::${local.cnpg_backup_bucket_name}",
        "arn:${data.aws_partition.current.partition}:s3:::${local.cnpg_backup_bucket_name}/*"
      ]
    }
  ]
}

# 4. 검증 클러스터용 Thanos S3 IRSA
module "thanos_irsa" {
  source = "../../../modules/iam-irsa"

  role_name             = "${var.name_prefix}-thanos-s3-role"
  policy_name           = "${var.name_prefix}-thanos-s3-policy"
  policy_description    = "IAM Policy for validation Thanos to access S3 metrics bucket"
  force_detach_policies = true
  oidc_provider_arn     = module.eks.oidc_provider_arn
  namespace_service_accounts = [
    "monitoring:prometheus-stack-kube-prom-prometheus",
    "monitoring:thanos-store",
    "monitoring:thanos-query",
    "monitoring:thanos-compactor"
  ]

  policy_statements = [
    {
      effect    = "Allow"
      actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
      resources = ["arn:${data.aws_partition.current.partition}:s3:::${local.thanos_bucket_name}"]
    },
    {
      effect    = "Allow"
      actions   = ["s3:PutObject", "s3:GetObject", "s3:DeleteObject"]
      resources = ["arn:${data.aws_partition.current.partition}:s3:::${local.thanos_bucket_name}/*"]
    }
  ]
}

# 5. 검증 클러스터용 External Secrets Operator IRSA (/validation SSM 접두사)
module "eso_irsa" {
  source = "../../../modules/iam-irsa"

  role_name                  = "${var.name_prefix}-eso-role"
  policy_name                = "${var.name_prefix}-eso-policy"
  policy_description         = "Read-only access to Secrets Manager and validation SSM parameters for ESO"
  force_detach_policies      = true
  oidc_provider_arn          = module.eks.oidc_provider_arn
  namespace_service_accounts = ["external-secrets:external-secrets"]

  policy_statements = [
    {
      sid       = "ReadSecretsManagerPrefix"
      actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret", "secretsmanager:ListSecretVersionIds"]
      resources = ["arn:${data.aws_partition.current.partition}:secretsmanager:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:secret:${var.secrets_manager_prefix}/*"]
    },
    {
      sid       = "ReadValidationSSMPrefix"
      actions   = ["ssm:GetParameter", "ssm:GetParameters", "ssm:GetParametersByPath"]
      resources = ["arn:${data.aws_partition.current.partition}:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter${var.ssm_prefix}/*"]
    }
  ]
}

# 6. 검증 클러스터용 Karpenter AWS 인프라
module "karpenter_aws" {
  source = "../../../modules/karpenter-aws"

  cluster_name      = module.eks.cluster_name
  oidc_provider_arn = module.eks.oidc_provider_arn
}
