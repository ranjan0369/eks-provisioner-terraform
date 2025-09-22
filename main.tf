terraform {
  backend "s3" {
    bucket  = "terraform-staging-state-file369"
    key     = "eks/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
  }
  required_version = ">= 1.3.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = ">= 2.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

provider "helm" {
  kubernetes = {
    config_path            = "~/.kube/ranjan-devops-kubeconfig"
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
    # token                  = module.eks.cluster_token
  }
}

# provider "kubernetes" {
#   config_path            = "~/.kube/ranjan-devops-kubeconfig"
#   host                   = module.eks.cluster_endpoint
#   cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
#   # token                  = module.eks.cluster_token
# }

module "vpc" {
  source = "./modules/vpc"
}

module "iam" {
  source = "./modules/iam"
}

module "security" {
  source = "./modules/security"
  vpc_id = module.vpc.eks_vpc_id
}

module "eks" {
  source           = "./modules/eks"
  cluster_role_arn = module.iam.eks_cluster_role_arn
  node_role_arn    = module.iam.eks_node_role_arn
  subnet_ids       = module.vpc.eks_subnet_ids
  cluster_sg_id    = module.security.eks_cluster_sg_id
}