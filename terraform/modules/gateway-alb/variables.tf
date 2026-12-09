variable "cluster_name" {
  description = "EKS 클러스터 이름"
  type        = string
}

variable "vpc_id" {
  description = "ALB 정합성 검증을 위한 VPC ID"
  type        = string
}

variable "lbc_role_arn" {
  description = "AWS Load Balancer Controller용 IRSA Role ARN"
  type        = string
}

variable "alb_name" {
  description = "Gateway API가 생성할 ALB 이름"
  type        = string
  default     = "side-project-alb"
}

variable "alb_security_group_name" {
  description = "LoadBalancerConfiguration에 연결할 보안 그룹 이름"
  type        = string
}

variable "certificate_arn" {
  description = "HTTPS 443 리스너용 ACM 인증서 ARN"
  type        = string
}

variable "domain_name" {
  description = "Route53 Alias 레코드를 연결할 도메인"
  type        = string
  default     = "vche.cloud"
}

variable "enable_route53" {
  description = "Route53 A / *.domain Alias 레코드 생성 여부"
  type        = bool
  default     = true
}
