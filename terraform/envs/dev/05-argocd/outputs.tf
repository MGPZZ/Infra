output "argocd_namespace" {
  description = "Argo CD가 배포된 네임스페이스"
  value       = module.argocd.argocd_namespace
}

output "root_application_name" {
  description = "생성된 App of Apps Root Application 이름"
  value       = module.argocd.root_application_name
}
