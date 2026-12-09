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

variable "name_prefix" {
  description = "테스트 EKS 클러스터용 IAM/리소스 이름 접두사"
  type        = string
  default     = "side-project-dev-test"
}

variable "cluster_name" {
  description = "테스트 전용 EKS 클러스터 이름"
  type        = string
  default     = "side-project-dev-test-eks"
}

variable "cluster_version" {
  description = "Kubernetes 버전"
  type        = string
  default     = "1.36"
}

variable "secrets_manager_prefix" {
  description = "ESO가 조회할 Secrets Manager 시크릿 접두사"
  type        = string
  default     = "side-project"
}

variable "ssm_prefix" {
  description = "테스트 환경용 SSM Parameter Store 경로 접두사"
  type        = string
  default     = "/dev-test"
}

variable "eks_admin_users" {
  description = "검증 EKS 클러스터 관리자 권한을 부여할 IAM ARN 목록"
  type        = list(string)
  default     = []
}

variable "node_groups" {
  description = "KRR 검증 클러스터용 경량 관리형 노드 그룹 구성 맵"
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
      max_size       = 3
      desired_size   = 2
      labels = {
        role                      = "management"
        "karpenter.sh/controller" = "true"
      }
    }
    eks-monitoring-node = {
      instance_types = ["t3.small"]
      min_size       = 1
      max_size       = 3
      desired_size   = 1
      labels = {
        role              = "monitoring"
        "ebs-csi-enabled" = "true"
      }
    }
    eks-db-node = {
      instance_types = ["t3.small"]
      min_size       = 2
      max_size       = 3
      desired_size   = 2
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
      min_size       = 1
      max_size       = 4
      desired_size   = 1
      labels = {
        role = "worker"
      }
    }
  }
}
