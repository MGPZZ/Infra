module "vpc" {
  source = "../../../modules/vpc"

  name                   = "${var.name_prefix}-vpc"
  vpc_cidr               = var.vpc_cidr
  karpenter_cluster_name = var.cluster_name

  public_subnets = {
    a = {
      az         = var.azs[0]
      cidr_block = var.public_subnet_cidrs[0]
    }
    c = {
      az         = var.azs[1]
      cidr_block = var.public_subnet_cidrs[1]
    }
  }

  private_subnets = {
    a = {
      az         = var.azs[0]
      cidr_block = var.private_subnet_cidrs[0]
    }
    c = {
      az         = var.azs[1]
      cidr_block = var.private_subnet_cidrs[1]
    }
  }
}

module "security_groups" {
  source = "../../../modules/security-groups"

  name                     = var.name_prefix
  vpc_id                   = module.vpc.vpc_id
  karpenter_cluster_name   = var.cluster_name
  eks_private_subnet_cidrs = module.vpc.private_subnet_cidrs
  enable_endpoint_sg       = true
}

module "nat_a" {
  source = "../../../modules/nat-instance"

  name                   = "${var.name_prefix}-nat-instance-a"
  subnet_id              = module.vpc.public_subnet_ids_by_az_key["a"]
  security_group_ids     = [module.security_groups.nat_sg_id]
  vpc_cidr               = module.vpc.vpc_cidr
  instance_type          = var.nat_instance_type
  private_route_table_id = module.vpc.private_route_table_ids_by_az_key["a"]
  recovery_probe_ips     = var.nat_recovery_probe_ips
}

module "nat_c" {
  source = "../../../modules/nat-instance"

  name                   = "${var.name_prefix}-nat-instance-c"
  subnet_id              = module.vpc.public_subnet_ids_by_az_key["c"]
  security_group_ids     = [module.security_groups.nat_sg_id]
  vpc_cidr               = module.vpc.vpc_cidr
  instance_type          = var.nat_instance_type
  private_route_table_id = module.vpc.private_route_table_ids_by_az_key["c"]
  recovery_probe_ips     = var.nat_recovery_probe_ips
}

# NAT 장애 시에도 Controller가 EC2·STS API를 호출하고 S3 트래픽을 사설 경유하도록 Endpoint 구성
module "vpc_endpoints" {
  source = "../../../modules/vpc-endpoints"

  depends_on = [module.vpc]

  name                    = "${var.name_prefix}-nat-controller"
  vpc_id                  = module.vpc.vpc_id
  subnet_ids              = module.vpc.private_subnet_ids
  security_group_ids      = [module.security_groups.nat_controller_endpoint_sg_id]
  services                = toset(["ec2", "sts"])
  enable_s3_gateway       = true
  gateway_route_table_ids = values(module.vpc.private_route_table_ids_by_az_key)
}

locals {
  nat_controller_targets = {
    (var.azs[0]) = {
      instance_id          = module.nat_a.nat_instance_id
      network_interface_id = module.nat_a.primary_network_interface_id
      route_table_id       = module.vpc.private_route_table_ids_by_az_key["a"]
      failover_az          = var.azs[1]
    }
    (var.azs[1]) = {
      instance_id          = module.nat_c.nat_instance_id
      network_interface_id = module.nat_c.primary_network_interface_id
      route_table_id       = module.vpc.private_route_table_ids_by_az_key["c"]
      failover_az          = var.azs[0]
    }
  }

  nat_controller_config = {
    region                 = var.aws_region
    vpc_id                 = module.vpc.vpc_id
    alert_name             = "NATEgressFailure"
    targets                = local.nat_controller_targets
    probe_targets          = var.nat_service_probe_targets
    recovery_probe_targets = [for ip in var.nat_recovery_probe_ips : "${ip}:${var.nat_recovery_probe_port}"]
  }
}

# NAT Controller가 ESO(External Secrets Operator)로 읽어 갈 동적 설정 저장
resource "aws_ssm_parameter" "nat_controller_config" {
  name        = "${var.ssm_prefix}/network/nat-controller-config"
  description = "NAT Controller routing and failover target configuration"
  type        = "String"
  value       = jsonencode(local.nat_controller_config)
  overwrite   = true
}
