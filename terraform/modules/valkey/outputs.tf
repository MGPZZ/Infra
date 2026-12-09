output "cache_name" {
  description = "ElastiCache Serverless Valkey 캐시 이름"
  value       = aws_elasticache_serverless_cache.this.name
}

output "endpoint_address" {
  description = "Valkey 엔드포인트 주소"
  value       = aws_elasticache_serverless_cache.this.endpoint[0].address
}

output "endpoint_port" {
  description = "Valkey 엔드포인트 포트"
  value       = aws_elasticache_serverless_cache.this.endpoint[0].port
}

output "security_group_id" {
  description = "Valkey 보안 그룹 ID"
  value       = aws_security_group.valkey.id
}

output "ssm_parameter_name" {
  description = "생성된 SSM Parameter 경로"
  value       = aws_ssm_parameter.valkey_endpoint.name
}
