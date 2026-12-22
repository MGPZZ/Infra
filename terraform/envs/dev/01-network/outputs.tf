output "vpc_id" {
  description = "생성된 VPC ID"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "VPC CIDR 블록"
  value       = module.vpc.vpc_cidr
}

output "public_subnet_ids" {
  description = "Public Subnet ID 목록"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private Subnet ID 목록"
  value       = module.vpc.private_subnet_ids
}

output "private_subnet_cidrs" {
  description = "Private Subnet CIDR 목록"
  value       = module.vpc.private_subnet_cidrs
}

output "private_route_table_ids_by_az_key" {
  description = "AZ 키별 Private Route Table ID 맵"
  value       = module.vpc.private_route_table_ids_by_az_key
}

output "private_route_table_arns_by_az_key" {
  description = "AZ 키별 Private Route Table ARN 맵"
  value       = module.vpc.private_route_table_arns_by_az_key
}

output "alb_sg_id" {
  description = "ALB 보안 그룹 ID"
  value       = module.security_groups.alb_sg_id
}

output "alb_sg_name" {
  description = "ALB 보안 그룹 이름"
  value       = module.security_groups.alb_sg_name
}

output "nat_sg_id" {
  description = "NAT 인스턴스 보안 그룹 ID"
  value       = module.security_groups.nat_sg_id
}

output "eks_node_sg_id" {
  description = "EKS 워커 노드 보안 그룹 ID"
  value       = module.security_groups.eks_node_sg_id
}

output "nat_controller_targets" {
  description = "AZ별 NAT 인스턴스 및 라우팅 테이블 대상 정보"
  value       = local.nat_controller_targets
}

output "nat_controller_config_ssm_name" {
  description = "NAT Controller 설정이 저장된 SSM Parameter 이름"
  value       = aws_ssm_parameter.nat_controller_config.name
}
