output "asg_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.monitoring.name
}

output "asg_arn" {
  description = "ARN of the Auto Scaling Group"
  value       = aws_autoscaling_group.monitoring.arn
}

output "launch_template_id" {
  description = "ID of the Launch Template"
  value       = aws_launch_template.monitoring.id
}

output "launch_template_arn" {
  description = "ARN of the Launch Template"
  value       = aws_launch_template.monitoring.arn
}

output "log_group_name" {
  description = "Name of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.monitoring.name
}

output "log_group_arn" {
  description = "ARN of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.monitoring.arn
}
