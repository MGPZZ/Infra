terraform {
  required_version = ">= 1.10"

  # 최초 실행 시에는 tfstate S3 버킷이 아직 없으므로 기본 local backend를 사용합니다.
  # bootstrap 적용 후 S3로 상태를 옮기려면 아래 주석을 해제하고
  # `terraform init -migrate-state -backend-config=backend.hcl`을 실행하세요.
  #
  # backend "s3" {
  #   use_lockfile = true
  #   encrypt      = true
  # }
}
