variable "environment" {
  description = "Root Application이 참조할 GitOps 환경 이름 (dev 또는 dev-test)"
  type        = string
  default     = "dev"
}

variable "priority_class_name" {
  description = "Argo CD 및 Argo Rollouts 파드에 부여할 PriorityClass 이름"
  type        = string
  default     = "service-critical"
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
  description = "App of Apps Root Application 배포 여부"
  type        = bool
  default     = true
}

variable "extra_value_files" {
  description = "cluster.yaml 위에 추가로 덮어쓸 values 파일 목록"
  type        = list(string)
  default     = []
}

variable "cluster_values_override" {
  description = "Root Application의 valuesObject로 동적 주입할 계정/도메인/IRSA 설정 맵"
  type        = any
  default     = {}
}
