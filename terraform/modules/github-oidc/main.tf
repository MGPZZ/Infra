# 현재 실행 중인 AWS 계정 ID와 리전을 동적으로 조회
# 팀원 계정에서도 계정 ID·리전 하드코딩 없이 ECR ARN을 생성하기 위해 사용
data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

# 계정에 이미 GitHub OIDC 공급자가 있을 때(create_oidc_provider = false) 기존 공급자 ARN을 조회
data "aws_iam_openid_connect_provider" "existing" {
  count = var.create_oidc_provider ? 0 : 1

  url = "https://token.actions.githubusercontent.com"
}

# 계정에 GitHub OIDC 공급자가 없을 때(create_oidc_provider = true)
# AWS IAM에 GitHub을 신뢰할 수 있는 OIDC 발급자로 신규 등록
resource "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 1 : 0

  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = var.thumbprint_list
}

# 신규 생성 / 기존 조회 분기 결과 중 실제로 사용할 OIDC 공급자 ARN을 하나로 통일
locals {
  oidc_provider_arn = var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.existing[0].arn
}

# 신뢰 정책(Trust Policy): 누가 이 IAM Role을 빌릴 수 있는지 제한
# aud는 sts.amazonaws.com, sub는 허용된 GitHub 저장소 클레임과 일치해야 통과
data "aws_iam_policy_document" "assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = var.allowed_subjects
    }
  }
}

# GitHub Actions가 OIDC 임시 자격 증명으로 수임(AssumeRole)할 IAM Role 본체
resource "aws_iam_role" "ecr_push" {
  name               = var.role_name
  description        = "GitHub Actions OIDC role for pushing images to ECR"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

# ECR 푸시 최소 권한 정책
# 1) GetAuthorizationToken: 로그인 토큰 발급 권한 (AWS 제약상 Resource "*" 필수)
# 2) 아래 액션들: 현재 계정·리전의 ECR 저장소에 이미지 레이어 업로드·푸시·조회만 허용
data "aws_iam_policy_document" "ecr_push" {
  statement {
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchGetImage",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
      "ecr:DescribeRepositories",
      "ecr:DescribeImages",
    ]
    resources = [
      "arn:aws:ecr:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:repository/*"
    ]
  }
}

# 위 ECR 푸시 권한 정책을 Role에 인라인 정책으로 연결
resource "aws_iam_role_policy" "ecr_push" {
  name   = "ecr-push-policy"
  role   = aws_iam_role.ecr_push.id
  policy = data.aws_iam_policy_document.ecr_push.json
}
