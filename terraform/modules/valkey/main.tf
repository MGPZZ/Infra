resource "aws_security_group" "valkey" {
  name        = "${var.name}-sg"
  description = "Allow Valkey 6379 from authorized EKS nodes"
  vpc_id      = var.vpc_id

  ingress {
    description     = "Valkey TLS/TCP from EKS nodes"
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = var.allowed_security_group_ids
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.name}-sg"
  }
}

resource "aws_elasticache_serverless_cache" "this" {
  engine               = "valkey"
  name                 = var.name
  major_engine_version = var.major_engine_version
  subnet_ids           = var.subnet_ids
  security_group_ids   = [aws_security_group.valkey.id]

  cache_usage_limits {
    data_storage {
      maximum = var.max_data_storage_gb
      unit    = "GB"
    }
    ecpu_per_second {
      maximum = var.max_ecpu_per_second
    }
  }
}

resource "aws_ssm_parameter" "valkey_endpoint" {
  name        = var.ssm_parameter_name
  description = "Valkey Serverless endpoint JSON for waiting-room ESO sync"
  type        = "String"
  value = jsonencode({
    host = aws_elasticache_serverless_cache.this.endpoint[0].address
    port = tostring(aws_elasticache_serverless_cache.this.endpoint[0].port)
  })
  overwrite = true
}
