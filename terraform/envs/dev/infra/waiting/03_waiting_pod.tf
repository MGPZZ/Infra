resource "kubectl_manifest" "waiting_room" {
  depends_on = [module.waiting_node]
  wait       = true
  yaml_body  = <<YAML
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: waiting-room
  namespace: argocd
  finalizers:
  - resources-finalizer.argocd.argoproj.io
spec:
  project: default
  source:
    repoURL: https://github.com/MGPZZ/GitOps.git
    targetRevision: test_alb
    path: charts/waiting-room
    helm:
      values: |
        valkey:
          host: "${module.waiting_room_valkey.endpoint.host}"
          port: ${module.waiting_room_valkey.endpoint.port}
  destination:
    server: https://kubernetes.default.svc
    namespace: waiting-room
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
    - ServerSideApply=true
    - CreateNamespace=true
YAML
}
