output "nomad_server_instance_profile_name" {
  description = "Name of the Nomad server instance profile"
  value       = aws_iam_instance_profile.nomad_server.name
}

output "nomad_client_instance_profile_name" {
  description = "Name of the Nomad client instance profile"
  value       = aws_iam_instance_profile.nomad_client.name
}

output "consul_server_instance_profile_name" {
  description = "Name of the Consul server instance profile"
  value       = aws_iam_instance_profile.consul_server.name
}

output "vault_server_instance_profile_name" {
  description = "Name of the Vault server instance profile"
  value       = aws_iam_instance_profile.vault_server.name
}

output "monitoring_instance_profile_name" {
  description = "Name of the monitoring instance profile"
  value       = aws_iam_instance_profile.monitoring.name
}
