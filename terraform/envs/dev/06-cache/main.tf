data "terraform_remote_state" "network" {
  backend = "s3"

  config = {
    bucket  = var.state_bucket
    key     = var.network_state_key
    region  = var.state_region
    profile = var.aws_profile
  }
}

# 대기실 전용 온디맨드 AWS 인프라 (Valkey Serverless + SSM 엔드포인트 등록)
# 대기실 파드 및 노드는 GitOps(waiting-room Helm + Karpenter waiting NodePool)가 관리합니다.
module "valkey" {
  source = "../../../modules/valkey"

  name                       = var.cache_name
  vpc_id                     = data.terraform_remote_state.network.outputs.vpc_id
  subnet_ids                 = data.terraform_remote_state.network.outputs.private_subnet_ids
  allowed_security_group_ids = [data.terraform_remote_state.network.outputs.eks_node_sg_id]
  major_engine_version       = var.major_engine_version
  max_data_storage_gb        = var.max_data_storage_gb
  max_ecpu_per_second        = var.max_ecpu_per_second
  ssm_parameter_name         = var.ssm_parameter_name
}
