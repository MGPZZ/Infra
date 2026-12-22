output "iam_role_arn" {
  description = "생성한 IRSA 역할 ARN"
  value       = try(aws_iam_role.this[0].arn, null)
}

output "iam_role_name" {
  description = "생성한 IRSA 역할 이름"
  value       = try(aws_iam_role.this[0].name, null)
}

output "policy_arn" {
  description = "생성한 관리형 정책 ARN"
  value       = try(aws_iam_policy.this[0].arn, null)
}
