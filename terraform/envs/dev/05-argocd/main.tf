data "terraform_remote_state" "eks" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.eks_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

data "terraform_remote_state" "addons" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.addons_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

module "argocd" {
  source = "../../../modules/argocd"

  environment             = var.environment
  priority_class_name     = data.terraform_remote_state.addons.outputs.priority_class_names["service-critical"]
  gitops_repo_url         = var.gitops_repo_url
  gitops_target_revision  = var.gitops_target_revision
  deploy_root_application = var.deploy_root_application
}
