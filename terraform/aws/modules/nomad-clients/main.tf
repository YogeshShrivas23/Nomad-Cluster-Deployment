# Data source for latest Amazon Linux 2 AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# User data script for Nomad client
data "template_file" "nomad_client_user_data" {
  template = file("${path.module}/user_data.sh")
  
  vars = {
    environment  = var.environment
    project_name = var.project_name
  }
}

# Launch Template for Nomad Clients
resource "aws_launch_template" "nomad_client" {
  name_prefix   = "${var.project_name}-${var.environment}-nomad-client-"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = var.instance_type
  key_name      = var.key_name

  vpc_security_group_ids = var.security_group_ids

  iam_instance_profile {
    name = var.iam_instance_profile_name
  }

  user_data = base64encode(data.template_file.nomad_client_user_data.rendered)

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "${var.project_name}-${var.environment}-nomad-client"
      Role        = "nomad-client"
      Environment = var.environment
    }
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-nomad-client-lt"
  }
}

# Auto Scaling Group for Nomad Clients
resource "aws_autoscaling_group" "nomad_client" {
  name                = "${var.project_name}-${var.environment}-nomad-client-asg"
  vpc_zone_identifier = var.private_subnet_ids
  target_group_arns   = []
  health_check_type   = "EC2"
  health_check_grace_period = 300

  min_size         = var.min_size
  max_size         = var.max_size
  desired_capacity = var.desired_capacity

  launch_template {
    id      = aws_launch_template.nomad_client.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-${var.environment}-nomad-client"
    propagate_at_launch = false
  }

  tag {
    key                 = "Role"
    value               = "nomad-client"
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = var.environment
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}

# CloudWatch Log Group for Nomad Clients
resource "aws_cloudwatch_log_group" "nomad_client" {
  name              = "/aws/ec2/${var.project_name}-${var.environment}-nomad-client"
  retention_in_days = 30

  tags = {
    Name        = "${var.project_name}-${var.environment}-nomad-client-logs"
    Environment = var.environment
  }
}

# CloudWatch Log Stream
resource "aws_cloudwatch_log_stream" "nomad_client" {
  name           = "nomad-client"
  log_group_name = aws_cloudwatch_log_group.nomad_client.name
}

# Auto Scaling Policies
resource "aws_autoscaling_policy" "scale_up" {
  name                   = "${var.project_name}-${var.environment}-nomad-client-scale-up"
  scaling_adjustment     = 1
  adjustment_type        = "ChangeInCapacity"
  cooldown               = 300
  autoscaling_group_name = aws_autoscaling_group.nomad_client.name
}

resource "aws_autoscaling_policy" "scale_down" {
  name                   = "${var.project_name}-${var.environment}-nomad-client-scale-down"
  scaling_adjustment     = -1
  adjustment_type        = "ChangeInCapacity"
  cooldown               = 300
  autoscaling_group_name = aws_autoscaling_group.nomad_client.name
}

# CloudWatch Alarms for Auto Scaling
resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "${var.project_name}-${var.environment}-nomad-client-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "300"
  statistic           = "Average"
  threshold           = "70"
  alarm_description   = "This metric monitors nomad client cpu utilization"
  alarm_actions       = [aws_autoscaling_policy.scale_up.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.nomad_client.name
  }
}

resource "aws_cloudwatch_metric_alarm" "cpu_low" {
  alarm_name          = "${var.project_name}-${var.environment}-nomad-client-cpu-low"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "300"
  statistic           = "Average"
  threshold           = "20"
  alarm_description   = "This metric monitors nomad client cpu utilization"
  alarm_actions       = [aws_autoscaling_policy.scale_down.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.nomad_client.name
  }
}

# SNS Topic for Auto Scaling Notifications
resource "aws_sns_topic" "autoscaling" {
  name = "${var.project_name}-${var.environment}-nomad-client-autoscaling"

  tags = {
    Name        = "${var.project_name}-${var.environment}-nomad-client-autoscaling"
    Environment = var.environment
  }
}

# Auto Scaling Notification
resource "aws_autoscaling_notification" "nomad_client" {
  group_names = [aws_autoscaling_group.nomad_client.name]
  notifications = [
    "autoscaling:EC2_INSTANCE_LAUNCH",
    "autoscaling:EC2_INSTANCE_TERMINATE",
    "autoscaling:EC2_INSTANCE_LAUNCH_ERROR",
    "autoscaling:EC2_INSTANCE_TERMINATE_ERROR",
  ]
  topic_arn = aws_sns_topic.autoscaling.arn
}
