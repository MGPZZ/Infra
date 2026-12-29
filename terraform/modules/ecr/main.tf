resource "aws_ecr_repository" "this" {
  name                 = var.repository_name
  image_tag_mutability = var.image_tag_mutability
  force_delete         = var.force_delete

  lifecycle {
    prevent_destroy = true
  }

  image_scanning_configuration {
    scan_on_push = true
  }
}

# 태그별 생명주기 정책
# - 릴리즈/운영 태그(release-*, v*, latest)는 만료 규칙에서 제외해 영구 보존합니다.
#   (tagStatus = "any" 만료 규칙을 넣지 않는 것이 핵심)
# - ECR 규칙 하나에는 개수 기준과 기간 기준 중 하나만 쓸 수 있어 접두사별로 규칙을 분리합니다.
resource "aws_ecr_lifecycle_policy" "this" {
  repository = aws_ecr_repository.this.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Delete untagged dangling images after ${var.untagged_expire_days} day(s)"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = var.untagged_expire_days
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Keep only last ${var.ci_keep_count} CI/commit-hash images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = var.ci_tag_prefixes
          countType     = "imageCountMoreThan"
          countNumber   = var.ci_keep_count
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 3
        description  = "Expire temporary dev/PR images after ${var.dev_expire_days} day(s)"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = var.dev_tag_prefixes
          countType     = "sinceImagePushed"
          countUnit     = "days"
          countNumber   = var.dev_expire_days
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}
