output "cluster_name" {
  description = "EKS 클러스터 이름"
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "EKS API 서버 엔드포인트"
  value       = module.eks.cluster_endpoint
}

output "cluster_certificate_authority_data" {
  description = "Base64 인코딩된 CA 데이터"
  value       = module.eks.cluster_certificate_authority_data
}

output "cluster_security_group_id" {
  description = "클러스터 보안 그룹 ID"
  value       = module.eks.cluster_security_group_id
}

output "node_security_group_id" {
  description = "노드 보안 그룹 ID"
  value       = module.eks.node_security_group_id
}

output "oidc_provider_arn" {
  description = "OIDC Provider ARN"
  value       = module.eks.oidc_provider_arn
}

output "cluster_oidc_issuer_url" {
  description = "OIDC Issuer URL"
  value       = module.eks.cluster_oidc_issuer_url
}
