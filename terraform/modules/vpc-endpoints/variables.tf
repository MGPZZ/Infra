variable "name" {
  description = "Endpoint 이름 접두사"
  type        = string
}

variable "vpc_id" {
  description = "Endpoint를 생성할 VPC ID"
  type        = string
}

variable "subnet_ids" {
  description = "Interface Endpoint를 배치할 AZ별 서브넷 ID 목록"
  type        = list(string)
  default     = []
}

variable "security_group_ids" {
  description = "Interface Endpoint에 연결할 보안 그룹 ID 목록"
  type        = list(string)
  default     = []
}

variable "services" {
  description = "Interface Endpoint를 생성할 AWS 서비스 이름 집합"
  type        = set(string)
  default     = []
}

variable "enable_s3_gateway" {
  description = "S3 Gateway Endpoint 생성 여부"
  type        = bool
  default     = false
}

variable "gateway_route_table_ids" {
  description = "S3 Gateway Endpoint를 연결할 Route Table ID 목록"
  type        = list(string)
  default     = []
}
