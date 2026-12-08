variable "grafana_admin_password" {
  description = "Grafana admin 계정 비밀번호"
  type        = string
  sensitive   = true
}

variable "bank_jwt_secret_name" {
  description = "Frontend/Backend가 참조할 사전 생성 JWT Kubernetes Secret 이름"
  type        = string
}

variable "aws_profile" { type = string }
variable "thanos_role_arn" {
  description = "IAM role ARN for Thanos and the Prometheus sidecar"
  type        = string
}

variable "cnpg_role_arn" {
  description = "IAM role ARN for CNPG service and KRR database backups"
  type        = string
}

variable "nat_controller" {
  type = object({
    image_repository    = string
    role_arn            = string
    config              = any
    webhook_secret_name = string
    token_version       = string
  })
}

variable "observability_priority_class_name" {
  description = "PriorityClass for metric collection and alerting pods."
  type        = string
}

variable "service_priority_class_name" {
  description = "PriorityClass for service and management pods."
  type        = string
}

variable "support_priority_class_name" {
  description = "PriorityClass for analysis, dashboards and supporting pods."
  type        = string
}

variable "domain_name" {
  description = "The domain name for the environment"
  type        = string
}


variable "krr_analyzer_image_repository" {
  description = "KRR Analyzer가 사용하는 ECR Repository URL"
  type        = string
  default     = ""
}

variable "enable_krr_demo_seed" {
  description = "Prometheus 기동 전 KRR 시연용 더미 이력 데이터를 채우는 initContainer 활성화 여부 (dev/데모 환경 전용, 기본 비활성)"
  type        = bool
  default     = false
}

variable "krr_demo_seed_image" {
  description = "KRR 더미 이력 시딩 initContainer 이미지 (enable_krr_demo_seed=true일 때만 사용)"
  type        = string
  default     = ""
}

variable "route_via_backend_queue" {
  type    = bool
  default = false
}
