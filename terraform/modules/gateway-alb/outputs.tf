output "alb_arn" {
  description = "생성된 ALB ARN"
  value       = data.aws_lb.this.arn
}

output "alb_dns_name" {
  description = "생성된 ALB DNS 이름"
  value       = data.aws_lb.this.dns_name
}

output "alb_zone_id" {
  description = "생성된 ALB Route53 Hosted Zone ID"
  value       = data.aws_lb.this.zone_id
}
