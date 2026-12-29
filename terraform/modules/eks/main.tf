module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  vpc_id                         = var.vpc_id
  subnet_ids                     = var.subnet_ids
  cluster_endpoint_public_access = true
  node_security_group_tags       = var.node_security_group_tags

  authentication_mode                      = "API_AND_CONFIG_MAP"
  enable_cluster_creator_admin_permissions = true
  enable_irsa                              = true

  # CloudWatch 자동 로그 전송 및 빈 로그 그룹 생성 비활성화 (비용 절감)
  cluster_enabled_log_types   = []
  create_cloudwatch_log_group = false
  cluster_addons = {
    coredns = {
      resolve_conflicts_on_create = "OVERWRITE"
      resolve_conflicts_on_update = "OVERWRITE"
      configuration_values = jsonencode({
        replicaCount = 2
        autoScaling = {
          enabled = false
        }
        affinity = {
          nodeAffinity = {
            requiredDuringSchedulingIgnoredDuringExecution = {
              nodeSelectorTerms = [
                {
                  matchExpressions = [
                    {
                      key      = "role"
                      operator = "In"
                      values   = ["management"]
                    }
                  ]
                }
              ]
            }
          }
        }
        podAnnotations = {
          "karpenter.sh/do-not-disrupt" = "true"
        }
        topologySpreadConstraints = [
          {
            maxSkew           = 1
            minDomains        = 2
            topologyKey       = "topology.kubernetes.io/zone"
            whenUnsatisfiable = "DoNotSchedule"
            labelSelector = {
              matchLabels = {
                "k8s-app" = "kube-dns"
              }
            }
          },
          {
            maxSkew           = 1
            topologyKey       = "kubernetes.io/hostname"
            whenUnsatisfiable = "DoNotSchedule"
            labelSelector = {
              matchLabels = {
                "k8s-app" = "kube-dns"
              }
            }
          }
        ]
      })
    }
    kube-proxy = {
      resolve_conflicts_on_create = "OVERWRITE"
    }
    vpc-cni = {
      before_compute              = true
      resolve_conflicts_on_create = "OVERWRITE"
      resolve_conflicts_on_update = "OVERWRITE"
      configuration_values = jsonencode({
        env = {
          ENABLE_PREFIX_DELEGATION = "true"
          WARM_PREFIX_TARGET       = "0"
          WARM_IP_TARGET           = "2"
        }
      })
    }
    eks-node-monitoring-agent = {
      resolve_conflicts_on_create = "OVERWRITE"
      resolve_conflicts_on_update = "OVERWRITE"
    }
    aws-ebs-csi-driver = {
      resolve_conflicts_on_create = "OVERWRITE"
      resolve_conflicts_on_update = "OVERWRITE"
      configuration_values = jsonencode({
        controller = {
          nodeSelector = {
            role = "management"
          }
        }
        node = {
          nodeSelector = var.ebs_csi_node_selector
        }
      })
    }
  }

  # 관리형 노드 그룹 기본값: 유료 EC2 세부 모니터링(1분 단위) 비활성화
  eks_managed_node_group_defaults = merge(
    {
      enable_monitoring = false
    },
    var.node_group_defaults
  )
  eks_managed_node_groups = var.node_groups

  access_entries = {
    for arn in var.admin_users : arn => {
      kubernetes_groups = []
      principal_arn     = arn

      policy_associations = {
        cluster_admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }
}
