output "argocd_namespace" {
  description = "Argo CD가 배포된 네임스페이스"
  value       = helm_release.argocd.namespace
}

output "root_application_name" {
  description = "생성된 App of Apps Root Application 이름"
  value       = var.deploy_root_application ? "side-project-root-${var.environment}" : null
}
