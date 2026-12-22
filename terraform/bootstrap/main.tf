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
