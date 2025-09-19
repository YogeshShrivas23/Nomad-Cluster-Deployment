output "alb_arn" {
  description = "ARN of the Application Load Balancer"
  value       = aws_lb.main.arn
}

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = aws_lb.main.dns_name
}

output "alb_zone_id" {
  description = "Zone ID of the Application Load Balancer"
  value       = aws_lb.main.zone_id
}

output "nomad_target_group_arn" {
  description = "ARN of the Nomad target group"
  value       = aws_lb_target_group.nomad_servers.arn
}

output "consul_target_group_arn" {
  description = "ARN of the Consul target group"
  value       = aws_lb_target_group.consul_servers.arn
}

output "vault_target_group_arn" {
  description = "ARN of the Vault target group"
  value       = aws_lb_target_group.vault_servers.arn
}
