variable "name" {
  description = "Name prefix for the NAT instance resources"
  type        = string
}

variable "subnet_id" {
  description = "Public subnet ID where the NAT instance will be placed"
  type        = string
}

variable "security_group_ids" {
  description = "List of security group IDs for the NAT instance"
  type        = list(string)
}

variable "vpc_cidr" {
  description = "VPC CIDR block for iptables NAT masquerading"
  type        = string
  default     = "10.0.0.0/16"
}

variable "instance_type" {
  description = "Instance type for the NAT instance"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "EC2 key pair name (optional)"
  type        = string
  default     = null
}

variable "enable_private_routes" {
  description = "Whether to create default 0.0.0.0/0 and recovery probe routes in private_route_table_id"
  type        = bool
  default     = true
}

variable "private_route_table_id" {
  description = "Private Route Table ID to bind default 0.0.0.0/0 and recovery probe routes"
  type        = string
  default     = null
}

variable "recovery_probe_ips" {
  description = "External probe IPs pinned directly to this NAT ENI for failback health checks"
  type        = list(string)
  default     = ["8.8.4.4"]
}
