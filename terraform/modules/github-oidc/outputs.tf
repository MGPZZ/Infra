# bootstrap 출력으로 전달되어 GitHub Actions 환경 변수 AWS_ECR_PUSH_ROLE_ARN에 등록되는 값들
output "oidc_provider_arn" {
  description = "GitHub Actions OIDC 공급자 ARN"
  value       = local.oidc_provider_arn
}

output "ecr_push_role_arn" {
  description = "GitHub Actions ECR 푸시용 IAM Role ARN"
  value       = aws_iam_role.ecr_push.arn
}

output "ecr_push_role_name" {
  description = "GitHub Actions ECR 푸시용 IAM Role 이름"
  value       = aws_iam_role.ecr_push.name
}
