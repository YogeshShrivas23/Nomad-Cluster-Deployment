# General Variables
variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-west-2"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "prod"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "nomad-cluster"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "key_name" {
  description = "Name of the AWS key pair"
  type        = string
}

# Nomad Server Variables
variable "nomad_server_instance_type" {
  description = "Instance type for Nomad servers"
  type        = string
  default     = "t3.medium"
}

variable "nomad_server_count" {
  description = "Number of Nomad servers"
  type        = number
  default     = 3
}

# Nomad Client Variables
variable "nomad_client_instance_type" {
  description = "Instance type for Nomad clients"
  type        = string
  default     = "t3.large"
}

variable "nomad_client_min_size" {
  description = "Minimum number of Nomad clients"
  type        = number
  default     = 2
}

variable "nomad_client_max_size" {
  description = "Maximum number of Nomad clients"
  type        = number
  default     = 10
}

variable "nomad_client_desired_capacity" {
  description = "Desired number of Nomad clients"
  type        = number
  default     = 3
}

# Consul Server Variables
variable "consul_server_instance_type" {
  description = "Instance type for Consul servers"
  type        = string
  default     = "t3.small"
}

variable "consul_server_count" {
  description = "Number of Consul servers"
  type        = number
  default     = 3
}

# Vault Server Variables
variable "vault_server_instance_type" {
  description = "Instance type for Vault servers"
  type        = string
  default     = "t3.small"
}

variable "vault_server_count" {
  description = "Number of Vault servers"
  type        = number
  default     = 3
}

# Monitoring Variables
variable "monitoring_instance_type" {
  description = "Instance type for monitoring stack"
  type        = string
  default     = "t3.medium"
}

# Domain Variables
variable "domain_name" {
  description = "Domain name for the cluster"
  type        = string
  default     = ""
}

variable "certificate_arn" {
  description = "ARN of the SSL certificate"
  type        = string
  default     = ""
}

# Backup Variables
variable "backup_retention_days" {
  description = "Number of days to retain backups"
  type        = number
  default     = 30
}

# Security Variables
variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to access the cluster"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "enable_vault_auto_unseal" {
  description = "Enable Vault auto-unseal using AWS KMS"
  type        = bool
  default     = true
}

variable "vault_kms_key_id" {
  description = "KMS key ID for Vault auto-unseal"
  type        = string
  default     = ""
}
