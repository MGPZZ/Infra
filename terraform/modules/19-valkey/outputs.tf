output "endpoint" {
  value = {
    host = aws_elasticache_serverless_cache.this.endpoint[0].address
    port = aws_elasticache_serverless_cache.this.endpoint[0].port
  }
}
