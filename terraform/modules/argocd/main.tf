terraform {
  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
    kubectl = {
      source  = "alekc/kubectl"
      version = "~> 3.0.1"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.9"
    }
  }
}

# 1. Argo CD Helm 설치
resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "10.1.2"
  namespace        = "argocd"
  create_namespace = true

  values = [
    file("${path.module}/my-values.yaml"),
    yamlencode({
      global = {
        priorityClassName = var.priority_class_name
      }
    })
  ]

  lifecycle {
    ignore_changes = [set]
  }
}

# 2. Argo Rollouts Helm 설치 (Gateway API 트래픽 라우팅 플러그인 포함)
resource "helm_release" "argo_rollouts" {
  name             = "argo-rollouts"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-rollouts"
  version          = "2.38.0"
  namespace        = "argo-rollouts"
  create_namespace = true

  values = [
    yamlencode({
      controller = {
        priorityClassName = var.priority_class_name
        nodeSelector = {
          role = "management"
        }
        initContainers = [
          {
            name    = "copy-gateway-api-plugin"
            image   = "ghcr.io/argoproj-labs/rollouts-plugin-trafficrouter-gatewayapi:v0.5.0@sha256:cdaf973e2f390034e293af0d4ee08611b6b6c089f1627167b4014c3bcac12a7c"
            command = ["/bin/sh", "-c"]
            args    = ["cp /bin/rollouts-plugin-trafficrouter-gatewayapi /plugins/"]
            volumeMounts = [
              {
                name      = "gateway-api-plugin"
                mountPath = "/plugins"
              }
            ]
          }
        ]
        trafficRouterPlugins = [
          {
            name     = "argoproj-labs/gatewayAPI"
            location = "file:///plugins/rollouts-plugin-trafficrouter-gatewayapi"
          }
        ]
        volumes = [
          {
            name     = "gateway-api-plugin"
            emptyDir = {}
          }
        ]
        volumeMounts = [
          {
            name      = "gateway-api-plugin"
            mountPath = "/plugins"
          }
        ]
      }
      providerRBAC = {
        providers = {
          gatewayAPI = true
        }
        additionalRules = [
          {
            apiGroups = ["gateway.networking.k8s.io"]
            resources = ["httproutes"]
            verbs     = ["get", "list", "update", "patch"]
          }
        ]
      }
    })
  ]

  depends_on = [helm_release.argocd]
}

# 3. Argo CD CRD(Application / AppProject) API 등록 안정화 대기
resource "time_sleep" "wait_for_argocd_crds" {
  create_duration = "30s"
  depends_on      = [helm_release.argocd]
}

# 4. App of Apps 패턴 Root Application 단일 배포 (GitOps 저장소의 argocd/cluster-apps 참조)
resource "kubectl_manifest" "root_application" {
  count = var.deploy_root_application ? 1 : 0

  yaml_body = yamlencode({
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"
    metadata = {
      name      = "side-project-root-${var.environment}"
      namespace = "argocd"
      finalizers = [
        "resources-finalizer.argocd.argoproj.io"
      ]
    }
    spec = {
      project = "default"
      sources = [
        {
          repoURL        = var.gitops_repo_url
          targetRevision = var.gitops_target_revision
          path           = "argocd/cluster-apps"
          helm = merge(
            {
              valueFiles = concat(
                ["$values/environments/${var.environment}/cluster.yaml"],
                var.extra_value_files
              )
            },
            length(var.cluster_values_override) > 0 ? {
              valuesObject = var.cluster_values_override
            } : {}
          )
        },
        {
          repoURL        = var.gitops_repo_url
          targetRevision = var.gitops_target_revision
          ref            = "values"
        }
      ]
      destination = {
        server    = "https://kubernetes.default.svc"
        namespace = "argocd"
      }
      syncPolicy = {
        automated = {
          prune    = true
          selfHeal = true
        }
        syncOptions = [
          "CreateNamespace=true",
          "ServerSideApply=true"
        ]
      }
    }
  })

  depends_on = [
    time_sleep.wait_for_argocd_crds,
    helm_release.argo_rollouts,
  ]
}
