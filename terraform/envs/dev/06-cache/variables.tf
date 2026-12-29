variable "aws_region" {
  description = "AWS 리전"
  type        = string
  default     = "ap-northeast-2"
}

variable "aws_profile" {
  description = "로컬 AWS CLI 프로파일 이름 (미지정 시 AWS_PROFILE 환경변수 또는 기본 자격 증명 사용)"
  type        = string
  default     = null
}

variable "state_bucket" {
  description = "원격 상태 S3 버킷 이름"
  type        = string
}

variable "state_region" {
  description = "원격 상태 S3 버킷 리전"
  type        = string
  default     = "ap-northeast-2"
}

variable "network_state_key" {
  description = "01-network 상태 파일 키"
  type        = string
  default     = "dev/01-network/terraform.tfstate"
}

variable "cache_name" {
  description = "대기실 ElastiCache Serverless Valkey 캐시 이름"
  type        = string
  default     = "side-project-waiting-valkey"
}

variable "major_engine_version" {
  description = "Valkey 메이저 엔진 버전"
  type        = string
  default     = "8"
}

variable "max_data_storage_gb" {
  description = "Valkey 최대 데이터 스토리지 (GB)"
  type        = number
  default     = 5
}

variable "max_ecpu_per_second" {
  description = "Valkey 초당 최대 ECPU"
  type        = number
  default     = 5000
}

variable "ssm_parameter_name" {
  description = "ESO가 읽어 갈 Valkey 엔드포인트 SSM Parameter 경로"
  type        = string
  default     = "/dev/waiting/valkey-endpoint"
}
