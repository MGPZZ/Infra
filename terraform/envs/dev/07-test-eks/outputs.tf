output "cluster_name" {
  description = "검증 EKS 클러스터 이름"
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "검증 EKS API 서버 엔드포인트"
  value       = module.eks.cluster_endpoint
}

output "oidc_provider_arn" {
  description = "검증 EKS OIDC Provider ARN"
  value       = module.eks.oidc_provider_arn
}

output "lbc_role_arn" {
  description = "검증 클러스터 LBC IRSA Role ARN"
  value       = module.aws_lb_controller_iam.iam_role_arn
}

output "cnpg_role_arn" {
  description = "검증 클러스터 CNPG S3 IRSA Role ARN"
  value       = module.cnpg_irsa.iam_role_arn
}

output "thanos_role_arn" {
  description = "검증 클러스터 Thanos S3 IRSA Role ARN"
  value       = module.thanos_irsa.iam_role_arn
}

output "eso_role_arn" {
  description = "검증 클러스터 ESO IRSA Role ARN"
  value       = module.eso_irsa.iam_role_arn
}

output "karpenter_role_arn" {
  description = "검증 클러스터 Karpenter Controller IRSA Role ARN"
  value       = module.karpenter_aws.iam_role_arn
}

output "karpenter_node_iam_role_name" {
  description = "검증 클러스터 Karpenter 노드 IAM Role 이름"
  value       = module.karpenter_aws.node_iam_role_name
}

output "karpenter_queue_name" {
  description = "검증 클러스터 Karpenter SQS 큐 이름"
  value       = module.karpenter_aws.queue_name
}
