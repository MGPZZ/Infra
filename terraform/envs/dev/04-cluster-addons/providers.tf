terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
    kubectl = {
      source  = "alekc/kubectl"
      version = "~> 3.0.1"
    }
    http = {
      source  = "hashicorp/http"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

locals {
  eks_cluster_name = data.terraform_remote_state.eks.outputs.cluster_name
  eks_endpoint     = data.terraform_remote_state.eks.outputs.cluster_endpoint
  eks_ca_data      = base64decode(data.terraform_remote_state.eks.outputs.cluster_certificate_authority_data)
  eks_exec_env     = var.aws_profile != null ? { AWS_PROFILE = var.aws_profile } : {}
}

provider "kubernetes" {
  host                   = local.eks_endpoint
  cluster_ca_certificate = local.eks_ca_data
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--region", var.aws_region, "--cluster-name", local.eks_cluster_name]
    env         = local.eks_exec_env
  }
}

provider "helm" {
  kubernetes = {
    host                   = local.eks_endpoint
    cluster_ca_certificate = local.eks_ca_data
    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--region", var.aws_region, "--cluster-name", local.eks_cluster_name]
      env         = local.eks_exec_env
    }
  }
}

provider "kubectl" {
  host                   = local.eks_endpoint
  cluster_ca_certificate = local.eks_ca_data
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--region", var.aws_region, "--cluster-name", local.eks_cluster_name]
    env         = local.eks_exec_env
  }
}
