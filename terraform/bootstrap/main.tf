module "foundation" {
  source = "../modules/bootstrap-foundation"

  prefix                = var.prefix
  force_destroy         = var.force_destroy
  thanos_retention_days = var.thanos_retention_days
  create_acm            = var.create_acm
  domain_name           = var.domain_name
}

module "ecr" {
  for_each = var.ecr_repositories
  source   = "../modules/ecr"

  repository_name      = each.key
  image_tag_mutability = each.value.image_tag_mutability
  force_delete         = each.value.force_delete
}

# 개발 클러스터(envs/dev)와 별개로 계정 단위로 영구 유지되어야 하는 GitHub Actions ECR 푸시용 OIDC 리소스
# enable_github_oidc 변수로 모듈 전체를 켜고 끌 수 있음
module "github_oidc" {
  count  = var.enable_github_oidc ? 1 : 0
  source = "../modules/github-oidc"

  create_oidc_provider = var.create_github_oidc_provider
  role_name            = var.github_oidc_role_name
  allowed_subjects     = var.github_oidc_allowed_subs
}
