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

variable "state_bucket" {
  description = "원격 상태 S3 버킷 이름"
  type        = string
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

variable "eks_state_key" {
  description = "02-eks 상태 파일 키"
  type        = string
  default     = "dev/02-eks/terraform.tfstate"
}

variable "iam_irsa_state_key" {
  description = "03-iam-irsa 상태 파일 키"
  type        = string
  default     = "dev/03-iam-irsa/terraform.tfstate"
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

variable "domain_name" {
  description = "GitOps 애플리케이션 및 Route53에 연결할 루트 도메인 (예: mgpzz.tuby.shop)"
  type        = string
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

variable "extra_value_files" {
  description = "Root Application의 cluster.yaml 위에 추가로 덮어쓸 GitOps values 파일 목록"
  type        = list(string)
  default     = []
}

variable "enable_cloudflare_tunnel" {
  description = "Cloudflare Tunnel + Access로 운영 도구(Argo CD, Grafana, Prometheus, Alertmanager) 접근 분리 여부"
  type        = bool
  default     = false
}
