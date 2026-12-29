variable "repository_name" {
  type = string
}

variable "image_tag_mutability" {
  type    = string
  default = "MUTABLE"
}

variable "force_delete" {
  type    = bool
  default = false
}

variable "untagged_expire_days" {
  description = "태그가 없는 dangling 이미지 자동 삭제 기간 (일)"
  type        = number
  default     = 1
}

variable "ci_tag_prefixes" {
  description = "최근 N개만 보존할 CI/커밋 해시 기반 태그 접두사 목록"
  type        = list(string)
  default     = ["sha-", "ci-", "test-"]
}

variable "ci_keep_count" {
  description = "CI/커밋 해시 기반 태그 최대 보존 개수"
  type        = number
  default     = 10
}

variable "dev_tag_prefixes" {
  description = "일정 기간 경과 후 자동 삭제할 임시 개발/PR 태그 접두사 목록"
  type        = list(string)
  default     = ["dev-", "pr-"]
}

variable "dev_expire_days" {
  description = "임시 개발/PR 태그 자동 삭제 기간 (일)"
  type        = number
  default     = 14
}
