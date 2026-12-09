data "aws_caller_identity" "current" {}

locals {
  account_id              = data.aws_caller_identity.current.account_id
  tfstate_bucket_name     = var.tfstate_bucket_name != "" ? var.tfstate_bucket_name : "${var.prefix}-tfstate-${local.account_id}"
  cnpg_bucket_name        = var.cnpg_backup_bucket_name != "" ? var.cnpg_backup_bucket_name : "${var.prefix}-cnpg-backup-${local.account_id}"
  thanos_bucket_name      = var.thanos_bucket_name != "" ? var.thanos_bucket_name : "${var.prefix}-thanos-metrics-${local.account_id}"
  krr_results_bucket_name = var.krr_results_bucket_name != "" ? var.krr_results_bucket_name : "${var.prefix}-krr-results-${local.account_id}"

  buckets = {
    tfstate     = local.tfstate_bucket_name
    cnpg_backup = local.cnpg_bucket_name
    thanos      = local.thanos_bucket_name
    krr_results = local.krr_results_bucket_name
  }
}

resource "aws_s3_bucket" "this" {
  for_each = local.buckets

  bucket        = each.value
  force_destroy = var.force_destroy

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.this["tfstate"].id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "all" {
  for_each = aws_s3_bucket.this

  bucket = each.value.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "all" {
  for_each = aws_s3_bucket.this

  bucket                  = each.value.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "thanos_metrics" {
  bucket = aws_s3_bucket.this["thanos"].id

  rule {
    id     = "delete-after-30-days"
    status = "Enabled"

    filter {}

    expiration {
      days = var.thanos_retention_days
    }
  }
}

# Optional ACM Certificate + Route53 DNS Validation
data "aws_route53_zone" "this" {
  count = var.create_acm ? 1 : 0

  name         = var.domain_name
  private_zone = false
}

resource "aws_acm_certificate" "this" {
  count = var.create_acm ? 1 : 0

  domain_name               = var.domain_name
  subject_alternative_names = ["*.${var.domain_name}"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "cert_validation" {
  for_each = var.create_acm ? {
    for dvo in aws_acm_certificate.this[0].domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  } : {}

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = data.aws_route53_zone.this[0].zone_id
}

resource "aws_acm_certificate_validation" "this" {
  count = var.create_acm ? 1 : 0

  certificate_arn         = aws_acm_certificate.this[0].arn
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
}
