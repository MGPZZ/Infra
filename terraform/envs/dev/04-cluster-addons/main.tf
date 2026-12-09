data "terraform_remote_state" "bootstrap" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.bootstrap_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

data "terraform_remote_state" "network" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.network_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

data "terraform_remote_state" "eks" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.eks_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

data "terraform_remote_state" "iam_irsa" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.iam_irsa_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

locals {
  effective_certificate_arn = var.certificate_arn != "" ? var.certificate_arn : data.terraform_remote_state.bootstrap.outputs.acm_certificate_arn
}

# 1. EBS gp3 StorageClass
resource "kubectl_manifest" "ebs_gp3_storage_class" {
  yaml_body = yamlencode({
    apiVersion = "storage.k8s.io/v1"
    kind       = "StorageClass"
    metadata = {
      name = "ebs-gp3"
    }
    provisioner = "ebs.csi.aws.com"
    parameters = {
      type = "gp3"
    }
    reclaimPolicy        = "Retain"
    allowVolumeExpansion = true
    volumeBindingMode    = "WaitForFirstConsumer"
  })
}

# 2. 워크로드 PriorityClass 3종
resource "kubernetes_priority_class_v1" "workload" {
  for_each = var.priority_classes

  metadata {
    name = each.key
  }

  value             = each.value
  global_default    = false
  preemption_policy = "PreemptLowerPriority"
}

# 3. Gateway API CRDs + AWS Load Balancer Controller + Gateway/ALB + Route53
module "gateway_alb" {
  source = "../../../modules/gateway-alb"

  cluster_name            = local.eks_cluster_name
  vpc_id                  = data.terraform_remote_state.network.outputs.vpc_id
  lbc_role_arn            = data.terraform_remote_state.iam_irsa.outputs.lbc_role_arn
  alb_name                = var.alb_name
  alb_security_group_name = data.terraform_remote_state.network.outputs.alb_sg_name
  certificate_arn         = local.effective_certificate_arn
  domain_name             = var.domain_name
  enable_route53          = var.enable_route53
}

# 4. Karpenter Controller Helm 설치
resource "helm_release" "karpenter" {
  namespace  = "kube-system"
  name       = "karpenter"
  repository = "oci://public.ecr.aws/karpenter"
  chart      = "karpenter"
  version    = "1.14.0"

  values = [
    yamlencode({
      replicas = 2
      nodeSelector = {
        role = "management"
      }
      serviceAccount = {
        name = "karpenter"
        annotations = {
          "eks.amazonaws.com/role-arn" = data.terraform_remote_state.iam_irsa.outputs.karpenter_role_arn
        }
      }
      settings = {
        clusterName       = local.eks_cluster_name
        interruptionQueue = data.terraform_remote_state.iam_irsa.outputs.karpenter_queue_name
        featureGates = {
          nodeRepair = true
        }
      }
    })
  ]

  depends_on = [module.gateway_alb]
}

# 5. CloudNativePG Operator Helm 설치
resource "helm_release" "cnpg_operator" {
  name             = "cnpg"
  repository       = "https://cloudnative-pg.github.io/charts"
  chart            = "cloudnative-pg"
  version          = "0.21.5"
  namespace        = "cnpg-system"
  create_namespace = true

  values = [
    yamlencode({
      priorityClassName = kubernetes_priority_class_v1.workload["service-critical"].metadata[0].name
      nodeSelector = {
        role = "management"
      }
    })
  ]

  depends_on = [
    module.gateway_alb,
    kubernetes_priority_class_v1.workload,
  ]
}

# 6. External Secrets Operator (ESO) Day-1 Helm 설치
resource "helm_release" "external_secrets" {
  name             = "external-secrets"
  repository       = "https://charts.external-secrets.io"
  chart            = "external-secrets"
  version          = "0.10.7"
  namespace        = "external-secrets"
  create_namespace = true

  values = [
    yamlencode({
      installCRDs = true
      nodeSelector = {
        role = "management"
      }
      serviceAccount = {
        create = true
        name   = "external-secrets"
        annotations = {
          "eks.amazonaws.com/role-arn" = data.terraform_remote_state.iam_irsa.outputs.eso_role_arn
        }
      }
      webhook = {
        nodeSelector = {
          role = "management"
        }
      }
      certController = {
        nodeSelector = {
          role = "management"
        }
      }
    })
  ]

  depends_on = [module.gateway_alb]
}

# 7. NAT Controller 런타임 상태 보존용 Namespace 및 ConfigMap (시크릿은 ESO가 동기화)
resource "kubectl_manifest" "manage_namespace" {
  server_side_apply = true
  apply_only        = true
  yaml_body = yamlencode({
    apiVersion = "v1"
    kind       = "Namespace"
    metadata = {
      name = "manage"
    }
  })
}

resource "kubernetes_config_map_v1" "nat_controller_state" {
  metadata {
    name      = "nat-controller-state"
    namespace = kubectl_manifest.manage_namespace.name
  }

  lifecycle {
    ignore_changes = [data]
  }
}
