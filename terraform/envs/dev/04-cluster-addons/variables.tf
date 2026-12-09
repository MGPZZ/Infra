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

variable "iam_irsa_state_key" {
  description = "03-iam-irsa 상태 파일 키"
  type        = string
  default     = "dev/03-iam-irsa/terraform.tfstate"
}

variable "alb_name" {
  description = "Gateway API가 생성할 ALB 이름"
  type        = string
  default     = "side-project-alb"
}

variable "domain_name" {
  description = "Route53 Alias 레코드에 사용할 도메인 이름"
  type        = string
  default     = "vche.cloud"
}

variable "enable_route53" {
  description = "Route53 Alias 레코드 생성 여부 (도메인 준비 전에는 false)"
  type        = bool
  default     = true
}

variable "certificate_arn" {
  description = "HTTPS 443용 ACM 인증서 ARN (비워 두면 bootstrap 출력값 사용)"
  type        = string
  default     = ""
}

variable "priority_classes" {
  description = "워크로드 우선순위 클래스 맵"
  type        = map(number)
  default = {
    "node-observability" = 30
    "service-critical"   = 20
    "support-workload"   = 10
  }
}
