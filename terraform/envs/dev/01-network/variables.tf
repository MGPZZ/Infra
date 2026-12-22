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

variable "name_prefix" {
  description = "네트워크 리소스 명칭 접두사"
  type        = string
  default     = "side-project"
}

variable "cluster_name" {
  description = "Karpenter 디스커버리 태그에 사용할 기본 EKS 클러스터 이름"
  type        = string
  default     = "side-project-eks"
}

variable "ssm_prefix" {
  description = "SSM Parameter Store 환경 경로 접두사"
  type        = string
  default     = "/dev"
}

variable "vpc_cidr" {
  description = "VPC CIDR 블록"
  type        = string
  default     = "10.0.0.0/16"
}

variable "azs" {
  description = "사용할 가용 영역 2개"
  type        = list(string)
  default     = ["ap-northeast-2a", "ap-northeast-2c"]
}

variable "public_subnet_cidrs" {
  description = "AZ별 Public Subnet CIDR 목록"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "AZ별 Private Subnet CIDR 목록"
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.30.0/24"]
}

variable "nat_instance_type" {
  description = "NAT 인스턴스 EC2 타입"
  type        = string
  default     = "t3.micro"
}

variable "nat_service_probe_targets" {
  description = "Blackbox 및 NAT Controller가 확인하는 일반 외부 접속 검사 대상"
  type        = list(string)
  default     = ["1.1.1.1:53", "8.8.8.8:53"]
}

variable "nat_recovery_probe_ips" {
  description = "NAT 복구 확인용 호스트 라우팅 고정 IP 목록"
  type        = list(string)
  default     = ["8.8.4.4"]
}

variable "nat_recovery_probe_port" {
  description = "NAT 복구 확인용 포트"
  type        = number
  default     = 53
}
