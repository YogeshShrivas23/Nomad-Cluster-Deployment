output "nomad_server_sg_id" {
  description = "ID of the Nomad server security group"
  value       = aws_security_group.nomad_server.id
}

output "nomad_client_sg_id" {
  description = "ID of the Nomad client security group"
  value       = aws_security_group.nomad_client.id
}

output "consul_server_sg_id" {
  description = "ID of the Consul server security group"
  value       = aws_security_group.consul_server.id
}

output "vault_server_sg_id" {
  description = "ID of the Vault server security group"
  value       = aws_security_group.vault_server.id
}

output "monitoring_sg_id" {
  description = "ID of the monitoring security group"
  value       = aws_security_group.monitoring.id
}

output "load_balancer_sg_id" {
  description = "ID of the load balancer security group"
  value       = aws_security_group.load_balancer.id
}
