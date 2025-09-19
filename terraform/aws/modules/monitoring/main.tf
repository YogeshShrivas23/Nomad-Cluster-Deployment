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

# User data script for monitoring
data "template_file" "monitoring_user_data" {
  template = file("${path.module}/user_data.sh")
  
  vars = {
    environment  = var.environment
    project_name = var.project_name
  }
}

# Launch Template for Monitoring
resource "aws_launch_template" "monitoring" {
  name_prefix   = "${var.project_name}-${var.environment}-monitoring-"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = var.instance_type
  key_name      = var.key_name

  vpc_security_group_ids = var.security_group_ids

  iam_instance_profile {
    name = var.iam_instance_profile_name
  }

  user_data = base64encode(data.template_file.monitoring_user_data.rendered)

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "${var.project_name}-${var.environment}-monitoring"
      Role        = "monitoring"
      Environment = var.environment
    }
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-monitoring-lt"
  }
}

# Auto Scaling Group for Monitoring
resource "aws_autoscaling_group" "monitoring" {
  name                = "${var.project_name}-${var.environment}-monitoring-asg"
  vpc_zone_identifier = var.private_subnet_ids
  target_group_arns   = []
  health_check_type   = "EC2"
  health_check_grace_period = 300

  min_size         = 1
  max_size         = 1
  desired_capacity = 1

  launch_template {
    id      = aws_launch_template.monitoring.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-${var.environment}-monitoring"
    propagate_at_launch = false
  }

  tag {
    key                 = "Role"
    value               = "monitoring"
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

# CloudWatch Log Group for Monitoring
resource "aws_cloudwatch_log_group" "monitoring" {
  name              = "/aws/ec2/${var.project_name}-${var.environment}-monitoring"
  retention_in_days = 30

  tags = {
    Name        = "${var.project_name}-${var.environment}-monitoring-logs"
    Environment = var.environment
  }
}
