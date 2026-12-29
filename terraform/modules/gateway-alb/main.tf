terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
    kubectl = {
      source  = "alekc/kubectl"
      version = "~> 3.0.1"
    }
    http = {
      source  = "hashicorp/http"
      version = "~> 3.0"
    }
  }
}

# 공식 Kubernetes Gateway API CRD 설치
data "http" "gateway_api_crds_yaml" {
  url = "https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.5.0/standard-install.yaml"
}

data "kubectl_file_documents" "gateway_api_crds" {
  content = data.http.gateway_api_crds_yaml.response_body
}

resource "kubectl_manifest" "gateway_api_crds" {
  for_each          = data.kubectl_file_documents.gateway_api_crds.manifests
  yaml_body         = each.value
  server_side_apply = true
  force_conflicts   = true
}

# AWS LBC 전용 Gateway CRD 설치
data "http" "lbc_gateway_crds_yaml" {
  url = "https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v3.4.0/config/crd/gateway/gateway-crds.yaml"
}

data "kubectl_file_documents" "lbc_gateway_crds" {
  content = data.http.lbc_gateway_crds_yaml.response_body
}

resource "kubectl_manifest" "lbc_gateway_crds" {
  for_each          = data.kubectl_file_documents.lbc_gateway_crds.manifests
  yaml_body         = each.value
  server_side_apply = true
  force_conflicts   = true
  depends_on        = [kubectl_manifest.gateway_api_crds]
}

# AWS Load Balancer Controller Helm 설치
resource "helm_release" "aws_lb_controller" {
  name       = "aws-load-balancer-controller"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  namespace  = "kube-system"
  version    = "3.4.0"

  values = [
    yamlencode({
      clusterName = var.cluster_name
      nodeSelector = {
        role = "management"
      }
      serviceAccount = {
        create = true
        name   = "aws-load-balancer-controller"
        annotations = {
          "eks.amazonaws.com/role-arn" = var.lbc_role_arn
        }
      }
      controllerConfig = {
        featureGates = {
          ALBGatewayAPI = true
        }
      }
    })
  ]

  depends_on = [
    kubectl_manifest.gateway_api_crds,
    kubectl_manifest.lbc_gateway_crds,
  ]
}

resource "kubectl_manifest" "gatewayclass" {
  wait       = true
  yaml_body  = file("${path.module}/templates/gatewayclass.yaml")
  depends_on = [kubectl_manifest.gateway_api_crds, helm_release.aws_lb_controller]
}

resource "kubectl_manifest" "lb_config" {
  wait = true
  yaml_body = templatefile("${path.module}/templates/loadbalancerconfigure.yaml", {
    alb_name                = var.alb_name
    alb_security_group_name = var.alb_security_group_name
    certificate_arn         = var.certificate_arn
  })
  depends_on = [kubectl_manifest.lbc_gateway_crds, helm_release.aws_lb_controller]
}

resource "kubectl_manifest" "gateway" {
  yaml_body = file("${path.module}/templates/gateway.yaml")
  wait      = true

  wait_for {
    condition {
      type   = "Programmed"
      status = "True"
    }

    field {
      key        = "status.addresses[0].value"
      value      = ".+"
      value_type = "regex"
    }
  }

  timeouts {
    create = "15m"
    update = "15m"
    delete = "15m"
  }

  depends_on = [
    kubectl_manifest.gatewayclass,
    kubectl_manifest.lb_config,
  ]
}

data "aws_lb" "this" {
  name       = var.alb_name
  depends_on = [kubectl_manifest.gateway]

  lifecycle {
    postcondition {
      condition     = self.vpc_id == var.vpc_id
      error_message = "Target ALB exists in a different VPC. Remove stale ALB/target groups before provisioning this environment."
    }
  }
}

data "aws_route53_zone" "this" {
  count = var.enable_route53 ? 1 : 0

  name         = var.domain_name
  private_zone = false
}

resource "aws_route53_record" "alb_alias" {
  count = var.enable_route53 ? 1 : 0

  zone_id = data.aws_route53_zone.this[0].zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = data.aws_lb.this.dns_name
    zone_id                = data.aws_lb.this.zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "alb_wildcard_alias" {
  count = var.enable_route53 ? 1 : 0

  zone_id = data.aws_route53_zone.this[0].zone_id
  name    = "*.${var.domain_name}"
  type    = "A"

  alias {
    name                   = data.aws_lb.this.dns_name
    zone_id                = data.aws_lb.this.zone_id
    evaluate_target_health = true
  }
}
