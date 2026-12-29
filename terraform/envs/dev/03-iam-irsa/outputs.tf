output "lbc_role_arn" {
  description = "AWS Load Balancer Controller IRSA Role ARN"
  value       = module.aws_lb_controller_iam.iam_role_arn
}

output "cnpg_role_arn" {
  description = "CNPG S3 백업 IRSA Role ARN"
  value       = module.cnpg_irsa.iam_role_arn
}

output "thanos_role_arn" {
  description = "Thanos S3 IRSA Role ARN"
  value       = module.thanos_irsa.iam_role_arn
}

output "nat_controller_role_arn" {
  description = "NAT Controller IRSA Role ARN"
  value       = module.nat_controller_irsa.iam_role_arn
}

output "eso_role_arn" {
  description = "External Secrets Operator IRSA Role ARN"
  value       = module.eso_irsa.iam_role_arn
}

output "karpenter_role_arn" {
  description = "Karpenter Controller IRSA Role ARN"
  value       = module.karpenter_aws.iam_role_arn
}

output "karpenter_node_iam_role_name" {
  description = "Karpenter 노드가 사용할 IAM Role 이름"
  value       = module.karpenter_aws.node_iam_role_name
}

output "karpenter_queue_name" {
  description = "Karpenter Spot 중단 알림 SQS 큐 이름"
  value       = module.karpenter_aws.queue_name
}
