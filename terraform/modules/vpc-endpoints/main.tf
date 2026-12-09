# AWS Provider에 설정된 리전 조회
data "aws_region" "current" {}

# 서비스별 Interface Endpoint 생성 (예: ec2, sts, ecr.api 등)
resource "aws_vpc_endpoint" "interface" {
  for_each = var.services

  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${data.aws_region.current.name}.${each.value}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.subnet_ids
  security_group_ids  = var.security_group_ids
  private_dns_enabled = true

  tags = {
    Name = "${var.name}-${each.value}-endpoint"
  }
}

# 선택 사항: S3 Gateway Endpoint (Private Route Table 경유 트래픽 비용 절감)
resource "aws_vpc_endpoint" "s3_gateway" {
  count = var.enable_s3_gateway && length(var.gateway_route_table_ids) > 0 ? 1 : 0

  vpc_id            = var.vpc_id
  service_name      = "com.amazonaws.${data.aws_region.current.name}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = var.gateway_route_table_ids

  tags = {
    Name = "${var.name}-s3-gateway-endpoint"
  }
}
