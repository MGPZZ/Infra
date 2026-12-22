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

data "terraform_remote_state" "eks" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.eks_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

locals {
  cluster_name             = data.terraform_remote_state.eks.outputs.cluster_name
  oidc_provider_arn        = data.terraform_remote_state.eks.outputs.oidc_provider_arn
  cnpg_backup_bucket_name  = data.terraform_remote_state.bootstrap.outputs.cnpg_backup_bucket_name
  thanos_bucket_name       = data.terraform_remote_state.bootstrap.outputs.thanos_bucket_name
  nat_controller_targets   = data.terraform_remote_state.network.outputs.nat_controller_targets
  private_route_table_arns = values(data.terraform_remote_state.network.outputs.private_route_table_arns_by_az_key)
}

# 1. AWS Load Balancer Controller IRSA (v3.4.0 공식 정책 사용)
data "http" "aws_lb_controller_policy" {
  url = "https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v3.4.0/docs/install/iam_policy.json"
}

module "aws_lb_controller_iam" {
  source = "../../../modules/iam-irsa"

  role_name                  = "${local.cluster_name}-aws-lb-controller"
  policy_name                = "${local.cluster_name}-aws-lb-controller"
  policy_description         = "IAM policy for AWS Load Balancer Controller"
  policy_json                = data.http.aws_lb_controller_policy.response_body
  oidc_provider_arn          = local.oidc_provider_arn
  namespace_service_accounts = ["kube-system:aws-load-balancer-controller"]
}

# 2. CNPG PostgreSQL WAL S3 백업 IRSA
module "cnpg_irsa" {
  source = "../../../modules/iam-irsa"

  role_name                  = "${var.name_prefix}-cnpg-s3-role"
  policy_name                = "${var.name_prefix}-cnpg-s3-policy"
  policy_description         = "IAM Policy for CNPG to access S3 backup bucket"
  force_detach_policies      = true
  oidc_provider_arn          = local.oidc_provider_arn
  namespace_service_accounts = ["backend:side-project-db", "finops:krr-data-db"]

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

# 3. Thanos 메트릭 장기 보관 S3 IRSA
module "thanos_irsa" {
  source = "../../../modules/iam-irsa"

  role_name             = "${var.name_prefix}-thanos-s3-role"
  policy_name           = "${var.name_prefix}-thanos-s3-policy"
  policy_description    = "IAM Policy for Thanos to access S3 metrics bucket"
  force_detach_policies = true
  oidc_provider_arn     = local.oidc_provider_arn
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

# 4. NAT Controller 장애조치용 EC2/RouteTable 제어 IRSA
module "nat_controller_irsa" {
  source = "../../../modules/iam-irsa"

  role_name                  = "${var.name_prefix}-nat-controller-role"
  policy_name                = "${var.name_prefix}-nat-controller-policy"
  policy_description         = "Read NAT state and manage approved NAT instances and private route tables"
  oidc_provider_arn          = local.oidc_provider_arn
  namespace_service_accounts = ["manage:nat-controller"]

  policy_statements = [
    {
      sid       = "ReadNATState"
      actions   = ["ec2:DescribeInstances", "ec2:DescribeInstanceStatus", "ec2:DescribeRouteTables"]
      resources = ["*"]
      condition = [
        {
          test     = "StringEquals"
          variable = "aws:RequestedRegion"
          values   = [data.aws_region.current.name]
        }
      ]
    },
    {
      sid     = "RebootNATInstances"
      actions = ["ec2:RebootInstances"]
      resources = [
        for target in values(local.nat_controller_targets) :
        "arn:${data.aws_partition.current.partition}:ec2:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:instance/${target.instance_id}"
      ]
    },
    {
      sid       = "SwitchNATRoutes"
      actions   = ["ec2:ReplaceRoute"]
      resources = local.private_route_table_arns
    }
  ]
}

# 5. External Secrets Operator (ESO) 읽기 전용 IRSA (Day-1 Secrets Manager + SSM 동기화)
module "eso_irsa" {
  source = "../../../modules/iam-irsa"

  role_name                  = "${var.name_prefix}-eso-role"
  policy_name                = "${var.name_prefix}-eso-policy"
  policy_description         = "Read-only access to Secrets Manager and SSM Parameter Store for External Secrets Operator"
  force_detach_policies      = true
  oidc_provider_arn          = local.oidc_provider_arn
  namespace_service_accounts = ["external-secrets:external-secrets"]

  policy_statements = [
    {
      sid       = "ReadSecretsManagerPrefix"
      actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret", "secretsmanager:ListSecretVersionIds"]
      resources = ["arn:${data.aws_partition.current.partition}:secretsmanager:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:secret:${var.secrets_manager_prefix}/*"]
    },
    {
      sid       = "ReadSSMParameterPrefix"
      actions   = ["ssm:GetParameter", "ssm:GetParameters", "ssm:GetParametersByPath"]
      resources = ["arn:${data.aws_partition.current.partition}:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter${var.ssm_prefix}/*"]
    },
    {
      sid       = "DecryptSSMSecureString"
      actions   = ["kms:Decrypt"]
      resources = ["arn:${data.aws_partition.current.partition}:kms:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:key/*"]
      condition = [
        {
          test     = "StringEquals"
          variable = "kms:ViaService"
          values   = ["ssm.${data.aws_region.current.name}.amazonaws.com"]
        }
      ]
    }
  ]
}

# 6. Karpenter AWS 인프라 (IRSA, Node Role, SQS Spot Interruption Queue)
module "karpenter_aws" {
  source = "../../../modules/karpenter-aws"

  cluster_name      = local.cluster_name
  oidc_provider_arn = local.oidc_provider_arn
}
