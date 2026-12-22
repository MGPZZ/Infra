output "tfstate_bucket_name" {
  description = "Terraform remote state S3 bucket name"
  value       = aws_s3_bucket.this["tfstate"].id
}

output "cnpg_backup_bucket_name" {
  description = "CNPG WAL backup S3 bucket name"
  value       = aws_s3_bucket.this["cnpg_backup"].id
}

output "thanos_bucket_name" {
  description = "Thanos metrics S3 bucket name"
  value       = aws_s3_bucket.this["thanos"].id
}

output "krr_results_bucket_name" {
  description = "KRR validation reports S3 bucket name"
  value       = aws_s3_bucket.this["krr_results"].id
}

output "acm_certificate_arn" {
  description = "Validated ACM certificate ARN (null if create_acm is false)"
  value       = var.create_acm ? aws_acm_certificate_validation.this[0].certificate_arn : null
}
