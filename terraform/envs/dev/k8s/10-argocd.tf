# # ############################################
# # # 10. ArgoCD 설치 및 Application 배포 (모니터링 스택 포함)
# # ############################################
# # # 주의: argocd_deploy 모듈은 자체 provider 설정을 갖고 있어 depends_on을 못 씀
# # #      (module.argocd가 ArgoCD 서버를 먼저 설치해야 argocd_deploy의 data source가 정상 동작함)
# # #      실제 apply 시 argocd 모듈부터 먼저 적용하고, 그 다음 argocd_deploy를 적용해야 함
# # #      (예: terraform apply -target=module.argocd 로 먼저 적용 후 전체 apply)
module "argocd" {
  source      = "../../../modules/15-argocd"
  aws_profile = var.aws_profile

  priority_classes = {
    "node-observability" = 30 # 3순위
    "service-critical"   = 20 # 4순위
    "support-workload"   = 10 # 5순위
  }

  # Argo CD creates Services, so the AWS LBC admission webhook must be ready.
  depends_on = [helm_release.aws_lb_controller]
}



data "aws_ecr_repository" "krr_analyzer" {
  name = "krr-analyzer"
}

data "aws_ecr_repository" "nat_controller" {
  name = "nat-controller"
}

# enable_krr_demo_seed가 false면 이 ECR repo가 아직 없어도(init 레이어 미적용) apply가
# 막히지 않도록 count로 조건부 조회합니다.
data "aws_ecr_repository" "krr_demo_seed" {
  count = var.enable_krr_demo_seed ? 1 : 0
  name  = "krr-demo-seed"
}

data "aws_iam_role" "thanos" {
  name = "side-project-thanos-s3-role"
}

data "aws_iam_role" "cnpg" {
  name = "side-project-cnpg-s3-role"
}

# Infra and Kubernetes use separate Terraform states.
data "terraform_remote_state" "infra" {
  backend = "s3"

  config = {
    bucket  = "tfstate-bucket-229a9274"
    key     = "dev/terraform.tfstate"
    region  = "ap-northeast-2"
    profile = var.aws_profile
  }
}

# Application CRD가 준비된 뒤에 모든 Argo CD Application을 배포합니다.
data "kubectl_manifest" "argocd_application_crd" {
  depends_on = [module.argocd]

  api_version = "apiextensions.k8s.io/v1"
  kind        = "CustomResourceDefinition"
  name        = "applications.argoproj.io"

  wait_for {
    condition {
      type   = "Established"
      status = "True"
    }
  }

  timeouts {
    read = "5m"
  }
}

module "argocd_deploy" {
  source = "../../../modules/16-argocd-deploy"

  aws_profile                       = var.aws_profile
  grafana_admin_password            = var.grafana_admin_password
  domain_name                       = var.domain_name
  thanos_role_arn                   = data.aws_iam_role.thanos.arn
  cnpg_role_arn                     = data.aws_iam_role.cnpg.arn
  observability_priority_class_name = module.argocd.priority_class_names["node-observability"]
  service_priority_class_name       = module.argocd.priority_class_names["service-critical"]
  support_priority_class_name       = module.argocd.priority_class_names["support-workload"]

  krr_analyzer_image_repository = data.aws_ecr_repository.krr_analyzer.repository_url

  route_via_backend_queue = var.route_via_backend_queue

  bank_jwt_secret_name = var.enable_bank_jwt_rotation ? var.bank_jwt_kubernetes_secret_name : var.bank_jwt_current_kubernetes_secret_name

  enable_krr_demo_seed = var.enable_krr_demo_seed
  krr_demo_seed_image  = var.enable_krr_demo_seed ? "${data.aws_ecr_repository.krr_demo_seed[0].repository_url}:latest" : ""

  nat_controller = {
    image_repository    = data.aws_ecr_repository.nat_controller.repository_url
    role_arn            = data.terraform_remote_state.infra.outputs.nat_controller_role_arn
    config              = data.terraform_remote_state.infra.outputs.nat_controller_config
    webhook_secret_name = kubernetes_secret_v1.nat_controller_webhook["manage"].metadata[0].name
    token_version       = data.aws_secretsmanager_secret_version.nat_controller_webhook.version_id
  }

  depends_on = [
    module.argocd,
    data.kubectl_manifest.argocd_application_crd,
    kubectl_manifest.ebs_gp3_storage_class,
    kubernetes_secret_v1.bank_jwt,
    kubernetes_secret_v1.nat_controller_webhook,
    kubernetes_config_map_v1.nat_controller_state
  ]
}
