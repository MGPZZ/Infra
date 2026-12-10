variable "prefix" {
  description = "Naming prefix for bootstrap S3 buckets"
  type        = string
  default     = "side-project"
}

variable "tfstate_bucket_name" {
  description = "Optional explicit Terraform state bucket name (auto-generated with account ID if empty)"
  type        = string
  default     = ""
}

variable "cnpg_backup_bucket_name" {
  description = "Optional explicit CNPG backup bucket name"
  type        = string
  default     = ""
}

variable "thanos_bucket_name" {
  description = "Optional explicit Thanos metrics bucket name"
  type        = string
  default     = ""
}

variable "krr_results_bucket_name" {
  description = "Optional explicit KRR validation results bucket name"
  type        = string
  default     = ""
}

variable "force_destroy" {
  description = "Allow deleting non-empty buckets on destroy (keep false in real environments)"
  type        = bool
  default     = false
}

variable "thanos_retention_days" {
  description = "Thanos S3 object expiration days"
  type        = number
  default     = 30
}

variable "create_acm" {
  description = "Whether to provision and validate an ACM wildcard certificate in Route53"
  type        = bool
  default     = true
}

variable "domain_name" {
  description = "Root domain name for ACM certificate (required when create_acm = true)"
  type        = string
  default     = ""
}
