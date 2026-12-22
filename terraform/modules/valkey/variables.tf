variable "name" {
  description = "ElastiCache Serverless Valkey 캐시 이름"
  type        = string
}

variable "vpc_id" {
  description = "보안 그룹을 생성할 VPC ID"
  type        = string
}

variable "subnet_ids" {
  description = "Valkey 엔드포인트 ENI가 배치될 Private Subnet ID 목록"
  type        = list(string)
}

variable "allowed_security_group_ids" {
  description = "6379 포트 접근을 허용할 EKS 노드 보안 그룹 ID 목록"
  type        = list(string)
}

variable "major_engine_version" {
  description = "Valkey 메이저 엔진 버전"
  type        = string
  default     = "8"
}

variable "max_data_storage_gb" {
  description = "Serverless Valkey 최대 데이터 스토리지 (GB)"
  type        = number
  default     = 5
}

variable "max_ecpu_per_second" {
  description = "Serverless Valkey 초당 최대 ECPU"
  type        = number
  default     = 5000
}

variable "ssm_parameter_name" {
  description = "ESO가 읽어 갈 엔드포인트 SSM Parameter 이름"
  type        = string
}
