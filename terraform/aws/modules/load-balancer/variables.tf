variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs"
  type        = list(string)
}

variable "nomad_server_private_ips" {
  description = "List of Nomad server private IPs"
  type        = list(string)
}

variable "consul_server_private_ips" {
  description = "List of Consul server private IPs"
  type        = list(string)
}

variable "vault_server_private_ips" {
  description = "List of Vault server private IPs"
  type        = list(string)
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "project_name" {
  description = "Project name"
  type        = string
}

variable "certificate_arn" {
  description = "ARN of the SSL certificate"
  type        = string
  default     = ""
}
