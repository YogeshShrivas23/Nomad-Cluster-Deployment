# AWS Provider Configuration
terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
  
  default_tags {
    tags = {
      Project     = "nomad-cluster"
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

# Data sources
data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_caller_identity" "current" {}

# VPC Module
module "vpc" {
  source = "./modules/vpc"
  
  vpc_cidr             = var.vpc_cidr
  availability_zones   = data.aws_availability_zones.available.names
  environment          = var.environment
  project_name         = var.project_name
}

# Security Groups Module
module "security_groups" {
  source = "./modules/security-groups"
  
  vpc_id     = module.vpc.vpc_id
  vpc_cidr   = module.vpc.vpc_cidr_block
  environment = var.environment
  project_name = var.project_name
  allowed_cidr_blocks = var.allowed_cidr_blocks
}

# IAM Module
module "iam" {
  source = "./modules/iam"
  
  environment = var.environment
  project_name = var.project_name
}

# Nomad Servers
module "nomad_servers" {
  source = "./modules/nomad-servers"
  
  vpc_id                    = module.vpc.vpc_id
  private_subnet_ids        = module.vpc.private_subnet_ids
  security_group_ids        = [module.security_groups.nomad_server_sg_id]
  iam_instance_profile_name = module.iam.nomad_server_instance_profile_name
  
  instance_type     = var.nomad_server_instance_type
  instance_count    = var.nomad_server_count
  key_name          = var.key_name
  environment       = var.environment
  project_name      = var.project_name
  
  depends_on = [module.vpc, module.security_groups, module.iam]
}

# Nomad Clients
module "nomad_clients" {
  source = "./modules/nomad-clients"
  
  vpc_id                    = module.vpc.vpc_id
  private_subnet_ids        = module.vpc.private_subnet_ids
  security_group_ids        = [module.security_groups.nomad_client_sg_id]
  iam_instance_profile_name = module.iam.nomad_client_instance_profile_name
  
  instance_type     = var.nomad_client_instance_type
  min_size          = var.nomad_client_min_size
  max_size          = var.nomad_client_max_size
  desired_capacity  = var.nomad_client_desired_capacity
  key_name          = var.key_name
  environment       = var.environment
  project_name      = var.project_name
  
  depends_on = [module.vpc, module.security_groups, module.iam]
}

# Consul Servers
module "consul_servers" {
  source = "./modules/consul-servers"
  
  vpc_id                    = module.vpc.vpc_id
  private_subnet_ids        = module.vpc.private_subnet_ids
  security_group_ids        = [module.security_groups.consul_server_sg_id]
  iam_instance_profile_name = module.iam.consul_server_instance_profile_name
  
  instance_type     = var.consul_server_instance_type
  instance_count   = var.consul_server_count
  key_name          = var.key_name
  environment       = var.environment
  project_name      = var.project_name
  
  depends_on = [module.vpc, module.security_groups, module.iam]
}

# Vault Servers
module "vault_servers" {
  source = "./modules/vault-servers"
  
  vpc_id                    = module.vpc.vpc_id
  private_subnet_ids        = module.vpc.private_subnet_ids
  security_group_ids        = [module.security_groups.vault_server_sg_id]
  iam_instance_profile_name = module.iam.vault_server_instance_profile_name
  
  instance_type     = var.vault_server_instance_type
  instance_count    = var.vault_server_count
  key_name          = var.key_name
  environment       = var.environment
  project_name      = var.project_name
  
  depends_on = [module.vpc, module.security_groups, module.iam]
}

# Load Balancer
module "load_balancer" {
  source = "./modules/load-balancer"
  
  vpc_id              = module.vpc.vpc_id
  public_subnet_ids   = module.vpc.public_subnet_ids
  private_subnet_ids  = module.vpc.private_subnet_ids
  
  nomad_server_private_ips = module.nomad_servers.private_ips
  consul_server_private_ips = module.consul_servers.private_ips
  vault_server_private_ips = module.vault_servers.private_ips
  
  environment = var.environment
  project_name = var.project_name
  certificate_arn = var.certificate_arn
  
  depends_on = [module.nomad_servers, module.consul_servers, module.vault_servers]
}

# Monitoring Stack
module "monitoring" {
  source = "./modules/monitoring"
  
  vpc_id                    = module.vpc.vpc_id
  private_subnet_ids        = module.vpc.private_subnet_ids
  security_group_ids        = [module.security_groups.monitoring_sg_id]
  iam_instance_profile_name = module.iam.monitoring_instance_profile_name
  
  instance_type     = var.monitoring_instance_type
  key_name          = var.key_name
  environment       = var.environment
  project_name      = var.project_name
  
  depends_on = [module.vpc, module.security_groups, module.iam]
}
