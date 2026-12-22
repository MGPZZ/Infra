variable "vpc_id" {
  description = "보안 그룹이 생성될 VPC ID"
  type        = string
}

variable "name" {
  description = "보안 그룹 명칭 접두사"
  type        = string
}

variable "karpenter_cluster_name" {
  description = "Karpenter 디스커버리 태그에 사용할 EKS 클러스터 이름"
  type        = string
  default     = "side-project-eks"
}

variable "eks_private_subnet_cidrs" {
  description = "EKS 프라이빗 서브넷의 CIDR 블록 목록 (NAT 접근 허용)"
  type        = list(string)
}

variable "enable_endpoint_sg" {
  description = "VPC Interface Endpoint용 보안 그룹 생성 여부"
  type        = bool
  default     = true
}
