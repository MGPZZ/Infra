variable "cluster_name" {
  description = "EKS 클러스터 이름"
  type        = string
}

variable "oidc_provider_arn" {
  description = "EKS 클러스터의 OIDC Provider ARN"
  type        = string
}

variable "node_iam_role_name" {
  description = "Karpenter 노드가 사용할 IAM Role 이름 (미지정 시 karpenter-node-role-<cluster_name>)"
  type        = string
  default     = ""
}
