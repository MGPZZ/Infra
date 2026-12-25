# AWS 계정당 token.actions.githubusercontent.com 공급자는 1개만 존재할 수 있으므로
# 이미 등록된 계정에서는 false로 두고 기존 공급자만 참조
variable "create_oidc_provider" {
  description = "GitHub Actions OIDC 공급자 신규 생성 여부 (계정에 이미 존재하면 false)"
  type        = bool
  default     = true
}

variable "role_name" {
  description = "GitHub Actions ECR 푸시용 IAM Role 이름"
  type        = string
  default     = "github-actions-ecr-push-role"
}

# 단독 "*"를 허용하면 모든 외부 GitHub 저장소가 Role을 수임할 수 있어 validation으로 차단
variable "allowed_subjects" {
  description = "신뢰 정책에서 허용할 GitHub OIDC sub 클레임 목록"
  type        = list(string)

  validation {
    condition     = length(var.allowed_subjects) > 0 && !contains(var.allowed_subjects, "*")
    error_message = "allowed_subjects에는 최소 1개 이상의 구체적인 sub 패턴을 지정해야 하며 단독 '*'는 허용되지 않습니다."
  }
}

# GitHub OIDC 서버 인증서를 검증하기 위한 루트 CA 지문 목록
variable "thumbprint_list" {
  description = "GitHub Actions OIDC 루트 CA 지문(thumbprint) 목록"
  type        = list(string)
  default = [
    "6938fd4d98bab03faadb97b34396831e3780aea1",
    "1c58a3a8518e8759bf075b76b750d4f2df264fcd",
  ]
}
