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

# User data script for Nomad server
data "template_file" "nomad_server_user_data" {
  template = file("${path.module}/user_data.sh")
  
  vars = {
    nomad_server_count = var.instance_count
    environment        = var.environment
    project_name       = var.project_name
  }
}

# Launch Template for Nomad Servers
resource "aws_launch_template" "nomad_server" {
  name_prefix   = "${var.project_name}-${var.environment}-nomad-server-"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = var.instance_type
  key_name      = var.key_name

  vpc_security_group_ids = var.security_group_ids

  iam_instance_profile {
    name = var.iam_instance_profile_name
  }

  user_data = base64encode(data.template_file.nomad_server_user_data.rendered)

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "${var.project_name}-${var.environment}-nomad-server"
      Role        = "nomad-server"
      Environment = var.environment
    }
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-nomad-server-lt"
  }
}

# Auto Scaling Group for Nomad Servers
resource "aws_autoscaling_group" "nomad_server" {
  name                = "${var.project_name}-${var.environment}-nomad-server-asg"
  vpc_zone_identifier = var.private_subnet_ids
  target_group_arns   = []
  health_check_type   = "EC2"
  health_check_grace_period = 300

  min_size         = var.instance_count
  max_size         = var.instance_count
  desired_capacity = var.instance_count

  launch_template {
    id      = aws_launch_template.nomad_server.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-${var.environment}-nomad-server"
    propagate_at_launch = false
  }

  tag {
    key                 = "Role"
    value               = "nomad-server"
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

# CloudWatch Log Group for Nomad
resource "aws_cloudwatch_log_group" "nomad_server" {
  name              = "/aws/ec2/${var.project_name}-${var.environment}-nomad-server"
  retention_in_days = 30

  tags = {
    Name        = "${var.project_name}-${var.environment}-nomad-server-logs"
    Environment = var.environment
  }
}

# CloudWatch Log Stream
resource "aws_cloudwatch_log_stream" "nomad_server" {
  name           = "nomad-server"
  log_group_name = aws_cloudwatch_log_group.nomad_server.name
}

# Data source to get Nomad server instances
data "aws_instances" "nomad_servers" {
  filter {
    name   = "tag:Role"
    values = ["nomad-server"]
  }
  
  filter {
    name   = "tag:Environment"
    values = [var.environment]
  }
  
  filter {
    name   = "instance-state-name"
    values = ["running"]
  }
  
  depends_on = [aws_autoscaling_group.nomad_server]
}
