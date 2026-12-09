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

variable "network_state_key" {
  description = "01-network 상태 파일 키"
  type        = string
  default     = "dev/01-network/terraform.tfstate"
}

variable "cluster_name" {
  description = "EKS 클러스터 이름"
  type        = string
  default     = "side-project-eks"
}

variable "cluster_version" {
  description = "Kubernetes 버전"
  type        = string
  default     = "1.36"
}

variable "eks_admin_users" {
  description = "EKS 클러스터 관리자 권한을 부여할 IAM ARN 목록"
  type        = list(string)
  default     = []
}

variable "node_groups" {
  description = "관리형 노드 그룹 구성 맵"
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
  default = {
    eks-management-node = {
      iam_role_additional_policies = {
        AmazonEBSCSIDriverPolicy = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
      }
      instance_types = ["t3.small"]
      min_size       = 2
      max_size       = 5
      desired_size   = 2
      labels = {
        role                      = "management"
        "karpenter.sh/controller" = "true"
      }
    }
    eks-monitoring-node = {
      instance_types = ["t3.small"]
      min_size       = 2
      max_size       = 5
      desired_size   = 2
      labels = {
        role              = "monitoring"
        "ebs-csi-enabled" = "true"
      }
    }
    eks-db-node = {
      instance_types = ["t3.small"]
      min_size       = 3
      max_size       = 5
      desired_size   = 3
      labels = {
        role              = "db"
        "ebs-csi-enabled" = "true"
      }
      taints = {
        dedicated = {
          key    = "dedicated"
          value  = "db"
          effect = "NO_SCHEDULE"
        }
      }
    }
    eks-worker-node = {
      instance_types = ["t3.small"]
      min_size       = 2
      max_size       = 5
      desired_size   = 2
      labels = {
        role = "worker"
      }
    }
  }
}
