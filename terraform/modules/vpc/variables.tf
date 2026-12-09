variable "name" {
  description = "Resource naming prefix"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC IPv4 CIDR block"
  type        = string
  default     = "10.0.0.0/16"
}

variable "karpenter_cluster_name" {
  description = "Cluster name tag value for karpenter.sh/discovery on private subnets"
  type        = string
  default     = "side-project-eks"
}

variable "public_subnets" {
  description = "Map of public subnets keyed by AZ short label (e.g., a, c)"
  type = map(object({
    az         = string
    cidr_block = string
  }))
}

variable "private_subnets" {
  description = "Map of private subnets keyed by AZ short label (e.g., a, c)"
  type = map(object({
    az         = string
    cidr_block = string
  }))

  validation {
    condition = alltrue([
      for s in values(var.private_subnets) :
      can(cidrnetmask(s.cidr_block)) && can(regex("/24$", s.cidr_block))
    ])
    error_message = "Private subnet CIDR reservations require IPv4 /24 subnets."
  }
}

variable "enable_cidr_reservations" {
  type    = bool
  default = true
}

variable "reservation_type" {
  type    = string
  default = "prefix"
}

variable "pod_prefix_ranges" {
  type = map(object({
    newbits = number
    netnum  = number
  }))

  default = {
    "32_63"   = { newbits = 3, netnum = 1 }
    "64_127"  = { newbits = 2, netnum = 1 }
    "128_191" = { newbits = 2, netnum = 2 }
    "192_223" = { newbits = 3, netnum = 6 }
    "224_239" = { newbits = 4, netnum = 14 }
  }
}
