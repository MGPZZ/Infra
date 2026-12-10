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

variable "prefix" {
  description = "S3 버킷 및 기반 리소스 이름 접두사"
  type        = string
  default     = "side-project"
}

variable "force_destroy" {
  description = "S3 버킷 삭제 시 내부 객체 강제 삭제 허용 여부"
  type        = bool
  default     = false
}

variable "thanos_retention_days" {
  description = "Thanos 메트릭 S3 객체 보존 기간 (일)"
  type        = number
  default     = 30
}

variable "create_acm" {
  description = "Route53 기반 ACM 와일드카드 인증서 생성 여부"
  type        = bool
  default     = true
}

variable "domain_name" {
  description = "ACM 인증서 발급 및 Route53 조회에 사용할 도메인 이름 (create_acm = true일 때 지정)"
  type        = string
  default     = ""
}

variable "ecr_repositories" {
  description = "생성할 ECR 저장소 맵"
  type = map(object({
    image_tag_mutability = optional(string, "MUTABLE")
    force_delete         = optional(bool, false)
  }))
  default = {
    # Bank of Anthos & Core Apps
    "frontend_ecr"           = { image_tag_mutability = "MUTABLE" }
    "userservice_ecr"        = { image_tag_mutability = "MUTABLE" }
    "contacts_ecr"           = { image_tag_mutability = "MUTABLE" }
    "balancereader_ecr"      = { image_tag_mutability = "MUTABLE" }
    "ledgerwriter_ecr"       = { image_tag_mutability = "MUTABLE" }
    "transactionhistory_ecr" = { image_tag_mutability = "MUTABLE" }
    "loadgen_ecr"            = { image_tag_mutability = "IMMUTABLE" }
    "sample-fastapi"         = { image_tag_mutability = "IMMUTABLE" }

    # Platform / FinOps / Ops
    "krr-analyzer"   = { image_tag_mutability = "MUTABLE" }
    "krr-demo-seed"  = { image_tag_mutability = "MUTABLE" }
    "tg-gateway"     = { image_tag_mutability = "IMMUTABLE" }
    "nat-controller" = { image_tag_mutability = "MUTABLE" }

    # Waiting Room (On-Demand)
    "waiting-room-frontend"          = { image_tag_mutability = "MUTABLE" }
    "waiting-room-admission-gateway" = { image_tag_mutability = "MUTABLE" }
    "waiting-room-socket"            = { image_tag_mutability = "MUTABLE" }
    "waiting-room-ticket-api"        = { image_tag_mutability = "MUTABLE" }
    "waiting-room-admission-worker"  = { image_tag_mutability = "MUTABLE" }
    "backend-queue"                  = { image_tag_mutability = "MUTABLE" }
  }
}
