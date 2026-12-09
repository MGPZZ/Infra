variable "cluster_name" {
  description = "EKS 클러스터 이름"
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes 버전"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "subnet_ids" {
  description = "EKS 워커 노드 및 Control Plane을 배치할 Private Subnet ID 목록"
  type        = list(string)
}

variable "node_security_group_tags" {
  description = "EKS 공유 노드 보안 그룹에 적용할 태그"
  type        = map(string)
  default     = {}
}

variable "node_group_defaults" {
  description = "관리형 노드 그룹 공통 기본 설정"
  type = object({
    ami_type               = string
    vpc_security_group_ids = list(string)
    node_repair_config = object({
      enabled = bool
    })
  })
}

variable "node_groups" {
  description = "EKS 관리형 노드 그룹 정의 맵"
  type = map(object({
    instance_types               = list(string)
    min_size                     = number
    max_size                     = number
    desired_size                 = number
    labels                       = map(string)
    iam_role_additional_policies = optional(map(string), {})
    taints = optional(map(object({
      key    = string
      value  = optional(string)
      effect = string
    })), {})
  }))

  validation {
    condition = alltrue([
      for group in values(var.node_groups) :
      length(group.instance_types) > 0 &&
      group.min_size >= 0 &&
      group.min_size <= group.desired_size &&
      group.desired_size <= group.max_size
    ])
    error_message = "Each node group must have an instance type and satisfy 0 <= min_size <= desired_size <= max_size."
  }
}

variable "ebs_csi_node_selector" {
  description = "EBS 마운트가 필요한 노드 선택자"
  type        = map(string)
}

variable "admin_users" {
  description = "클러스터 관리자 권한을 부여할 IAM ARN 목록"
  type        = list(string)
  default     = []
}
