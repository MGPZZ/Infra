variable "aws_region" {
  description = "AWS 리전"
  type        = string
  default     = "ap-northeast-2"
}

variable "aws_profile" {
  description = "로컬 AWS CLI 프로파일 이름 (CI 환경에서는 null 지정)"
  type        = string
  default     = "admin"
}

variable "state_bucket" {
  description = "원격 상태 S3 버킷 이름"
  type        = string
  default     = "side-project-tfstate-564928162046"
}

variable "state_region" {
  description = "원격 상태 S3 버킷 리전"
  type        = string
  default     = "ap-northeast-2"
}

variable "bootstrap_state_key" {
  description = "bootstrap 상태 파일 키"
  type        = string
  default     = "bootstrap/terraform.tfstate"
}

variable "network_state_key" {
  description = "01-network 상태 파일 키"
  type        = string
  default     = "dev/01-network/terraform.tfstate"
}

variable "eks_state_key" {
  description = "02-eks 상태 파일 키"
  type        = string
  default     = "dev/02-eks/terraform.tfstate"
}

variable "name_prefix" {
  description = "IAM 역할 및 정책 이름 접두사"
  type        = string
  default     = "side-project"
}

variable "secrets_manager_prefix" {
  description = "ESO가 조회할 Secrets Manager 시크릿 접두사"
  type        = string
  default     = "side-project"
}

variable "ssm_prefix" {
  description = "ESO가 조회할 SSM Parameter 경로 접두사"
  type        = string
  default     = "/dev"
}
