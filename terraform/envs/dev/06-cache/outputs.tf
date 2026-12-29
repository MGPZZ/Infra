output "valkey_cache_name" {
  description = "생성된 Valkey Serverless 캐시 이름"
  value       = module.valkey.cache_name
}

output "valkey_endpoint_address" {
  description = "Valkey Serverless 엔드포인트 주소"
  value       = module.valkey.endpoint_address
}

output "valkey_endpoint_port" {
  description = "Valkey Serverless 엔드포인트 포트"
  value       = module.valkey.endpoint_port
}

output "valkey_ssm_parameter_name" {
  description = "Valkey 엔드포인트가 저장된 SSM Parameter 경로"
  value       = module.valkey.ssm_parameter_name
}
