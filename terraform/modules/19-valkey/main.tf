resource "aws_elasticache_serverless_cache" "this" {
  engine               = "valkey"
  name                 = var.name
  description          = "Bank admission and backend queue state"
  major_engine_version = var.major_engine_version
  subnet_ids           = var.subnet_ids
  security_group_ids   = [var.security_group_id]
}
