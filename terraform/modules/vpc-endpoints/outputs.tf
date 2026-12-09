output "interface_endpoint_ids" {
  description = "AWS 서비스 이름별 Interface Endpoint ID"
  value = {
    for service, endpoint in aws_vpc_endpoint.interface : service => endpoint.id
  }
}

output "s3_gateway_endpoint_id" {
  description = "S3 Gateway Endpoint ID (미생성 시 null)"
  value       = try(aws_vpc_endpoint.s3_gateway[0].id, null)
}
