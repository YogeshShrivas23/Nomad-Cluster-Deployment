output "asg_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.vault_server.name
}

output "asg_arn" {
  description = "ARN of the Auto Scaling Group"
  value       = aws_autoscaling_group.vault_server.arn
}

output "launch_template_id" {
  description = "ID of the Launch Template"
  value       = aws_launch_template.vault_server.id
}

output "launch_template_arn" {
  description = "ARN of the Launch Template"
  value       = aws_launch_template.vault_server.arn
}

output "log_group_name" {
  description = "Name of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.vault_server.name
}

output "log_group_arn" {
  description = "ARN of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.vault_server.arn
}

output "private_ips" {
  description = "Private IP addresses of Vault servers"
  value       = data.aws_instances.vault_servers.private_ips
}
