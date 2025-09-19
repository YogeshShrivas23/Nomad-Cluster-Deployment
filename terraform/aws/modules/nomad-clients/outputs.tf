output "asg_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.nomad_client.name
}

output "asg_arn" {
  description = "ARN of the Auto Scaling Group"
  value       = aws_autoscaling_group.nomad_client.arn
}

output "launch_template_id" {
  description = "ID of the Launch Template"
  value       = aws_launch_template.nomad_client.id
}

output "launch_template_arn" {
  description = "ARN of the Launch Template"
  value       = aws_launch_template.nomad_client.arn
}

output "log_group_name" {
  description = "Name of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.nomad_client.name
}

output "log_group_arn" {
  description = "ARN of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.nomad_client.arn
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic for auto scaling notifications"
  value       = aws_sns_topic.autoscaling.arn
}

output "scale_up_policy_arn" {
  description = "ARN of the scale up policy"
  value       = aws_autoscaling_policy.scale_up.arn
}

output "scale_down_policy_arn" {
  description = "ARN of the scale down policy"
  value       = aws_autoscaling_policy.scale_down.arn
}
