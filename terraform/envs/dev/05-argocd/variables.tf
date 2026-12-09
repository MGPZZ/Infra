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

variable "eks_state_key" {
  description = "02-eks 상태 파일 키"
  type        = string
  default     = "dev/02-eks/terraform.tfstate"
}

variable "addons_state_key" {
  description = "04-cluster-addons 상태 파일 키"
  type        = string
  default     = "dev/04-cluster-addons/terraform.tfstate"
}

variable "environment" {
  description = "GitOps 환경 이름 (environments/<env>/cluster.yaml)"
  type        = string
  default     = "dev"
}

variable "gitops_repo_url" {
  description = "App of Apps Root Application이 추적할 GitOps 저장소 URL"
  type        = string
  default     = "https://github.com/MGPZZ/GitOps.git"
}

variable "gitops_target_revision" {
  description = "GitOps 저장소 타겟 브랜치 또는 태그"
  type        = string
  default     = "main"
}

variable "deploy_root_application" {
  description = "Root Application(side-project-root-<env>) 배포 여부"
  type        = bool
  default     = true
}
