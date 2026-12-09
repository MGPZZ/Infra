module "karpenter" {
  source  = "terraform-aws-modules/eks/aws//modules/karpenter"
  version = "~> 20.0"

  cluster_name = var.cluster_name

  enable_irsa                     = true
  irsa_oidc_provider_arn          = var.oidc_provider_arn
  irsa_namespace_service_accounts = ["kube-system:karpenter"]

  create_node_iam_role          = true
  node_iam_role_name            = var.node_iam_role_name != "" ? var.node_iam_role_name : "karpenter-node-role-${var.cluster_name}"
  node_iam_role_use_name_prefix = false

  create_access_entry     = true
  enable_spot_termination = true
}

# Karpenter Controller가 InstanceProfile 조회 및 Spot SLR 생성을 수행할 추가 권한
data "aws_iam_policy_document" "karpenter_extra" {
  statement {
    sid       = "AllowListInstanceProfiles"
    effect    = "Allow"
    actions   = ["iam:ListInstanceProfiles"]
    resources = ["*"]
  }

  statement {
    sid       = "AllowCreateSpotServiceLinkedRole"
    effect    = "Allow"
    actions   = ["iam:CreateServiceLinkedRole"]
    resources = ["arn:aws:iam::*:role/aws-service-role/spot.amazonaws.com/AWSServiceRoleForEC2Spot"]

    condition {
      test     = "StringEquals"
      variable = "iam:AWSServiceName"
      values   = ["spot.amazonaws.com"]
    }
  }
}

resource "aws_iam_role_policy" "karpenter_extra" {
  name   = "karpenter-list-instance-profiles"
  role   = basename(module.karpenter.iam_role_arn)
  policy = data.aws_iam_policy_document.karpenter_extra.json
}
