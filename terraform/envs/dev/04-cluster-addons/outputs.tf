output "alb_arn" {
  description = "생성된 ALB ARN"
  value       = module.gateway_alb.alb_arn
}

output "alb_dns_name" {
  description = "생성된 ALB DNS 이름"
  value       = module.gateway_alb.alb_dns_name
}

output "alb_zone_id" {
  description = "생성된 ALB Route53 Hosted Zone ID"
  value       = module.gateway_alb.alb_zone_id
}

output "priority_class_names" {
  description = "생성된 PriorityClass 이름 맵"
  value = {
    for name, priority_class in kubernetes_priority_class_v1.workload : name => priority_class.metadata[0].name
  }
}
