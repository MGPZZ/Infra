output "alb_sg_id" {
  description = "ALB 보안 그룹 ID"
  value       = aws_security_group.alb.id
}

output "alb_sg_name" {
  description = "ALB 보안 그룹 이름"
  value       = aws_security_group.alb.name
}

output "nat_sg_id" {
  description = "NAT 인스턴스 보안 그룹 ID"
  value       = aws_security_group.nat.id
}

output "eks_node_sg_id" {
  description = "EKS 워커 노드 보안 그룹 ID"
  value       = aws_security_group.eks_nodes.id
}

output "nat_controller_endpoint_sg_id" {
  description = "EC2·STS VPC Endpoint용 보안 그룹 ID"
  value       = try(aws_security_group.nat_controller_endpoint[0].id, null)
}
