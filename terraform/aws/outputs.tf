# VPC Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = module.vpc.vpc_cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

# Load Balancer Outputs
output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.load_balancer.alb_dns_name
}

output "alb_zone_id" {
  description = "Zone ID of the Application Load Balancer"
  value       = module.load_balancer.alb_zone_id
}

# Nomad Server Outputs
output "nomad_server_asg_name" {
  description = "Name of the Nomad server Auto Scaling Group"
  value       = module.nomad_servers.asg_name
}

output "nomad_server_log_group" {
  description = "Name of the Nomad server CloudWatch log group"
  value       = module.nomad_servers.log_group_name
}

# Nomad Client Outputs
output "nomad_client_asg_name" {
  description = "Name of the Nomad client Auto Scaling Group"
  value       = module.nomad_clients.asg_name
}

output "nomad_client_log_group" {
  description = "Name of the Nomad client CloudWatch log group"
  value       = module.nomad_clients.log_group_name
}

# Consul Server Outputs
output "consul_server_asg_name" {
  description = "Name of the Consul server Auto Scaling Group"
  value       = module.consul_servers.asg_name
}

output "consul_server_log_group" {
  description = "Name of the Consul server CloudWatch log group"
  value       = module.consul_servers.log_group_name
}

# Vault Server Outputs
output "vault_server_asg_name" {
  description = "Name of the Vault server Auto Scaling Group"
  value       = module.vault_servers.asg_name
}

output "vault_server_log_group" {
  description = "Name of the Vault server CloudWatch log group"
  value       = module.vault_servers.log_group_name
}

# Monitoring Outputs
output "monitoring_asg_name" {
  description = "Name of the monitoring Auto Scaling Group"
  value       = module.monitoring.asg_name
}

output "monitoring_log_group" {
  description = "Name of the monitoring CloudWatch log group"
  value       = module.monitoring.log_group_name
}

# Access URLs
output "nomad_ui_url" {
  description = "URL to access Nomad UI"
  value       = "https://${module.load_balancer.alb_dns_name}/nomad"
}

output "consul_ui_url" {
  description = "URL to access Consul UI"
  value       = "https://${module.load_balancer.alb_dns_name}/consul"
}

output "vault_ui_url" {
  description = "URL to access Vault UI"
  value       = "https://${module.load_balancer.alb_dns_name}/vault"
}

output "grafana_url" {
  description = "URL to access Grafana (internal)"
  value       = "http://monitoring.${var.environment}.local:3000"
}

output "prometheus_url" {
  description = "URL to access Prometheus (internal)"
  value       = "http://monitoring.${var.environment}.local:9090"
}
