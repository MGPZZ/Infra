output "tfstate_bucket_name" {
  description = "Terraform 원격 상태 저장용 S3 버킷 이름"
  value       = module.foundation.tfstate_bucket_name
}

output "cnpg_backup_bucket_name" {
  description = "CNPG PostgreSQL WAL 백업용 S3 버킷 이름"
  value       = module.foundation.cnpg_backup_bucket_name
}

output "thanos_bucket_name" {
  description = "Thanos 메트릭 장기 보관용 S3 버킷 이름"
  value       = module.foundation.thanos_bucket_name
}

output "krr_results_bucket_name" {
  description = "KRR 검증 및 부하 테스트 결과 저장용 S3 버킷 이름"
  value       = module.foundation.krr_results_bucket_name
}

output "acm_certificate_arn" {
  description = "발급된 ACM 인증서 ARN"
  value       = module.foundation.acm_certificate_arn
}

output "ecr_repository_urls" {
  description = "ECR 저장소별 URL 맵"
  value       = { for name, repo in module.ecr : name => repo.repository_url }
}

output "ecr_repository_arns" {
  description = "ECR 저장소별 ARN 맵"
  value       = { for name, repo in module.ecr : name => repo.repository_arn }
}

# terraform apply 후 출력되며, 팀원은 github_ecr_push_role_arn 값을 GitHub Environment 변수에 등록
output "github_oidc_provider_arn" {
  description = "GitHub Actions OIDC 공급자 ARN"
  value       = var.enable_github_oidc ? module.github_oidc[0].oidc_provider_arn : null
}

output "github_ecr_push_role_arn" {
  description = "GitHub Actions 환경 변수 AWS_ECR_PUSH_ROLE_ARN에 등록할 IAM Role ARN"
  value       = var.enable_github_oidc ? module.github_oidc[0].ecr_push_role_arn : null
}
