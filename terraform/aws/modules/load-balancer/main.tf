# Application Load Balancer
resource "aws_lb" "main" {
  name               = "${var.project_name}-${var.environment}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.public_subnet_ids

  enable_deletion_protection = false

  tags = {
    Name        = "${var.project_name}-${var.environment}-alb"
    Environment = var.environment
  }
}

# Security Group for ALB
resource "aws_security_group" "alb" {
  name_prefix = "${var.project_name}-${var.environment}-alb-"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTP"
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTPS"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-alb-sg"
  }
}

# Target Group for Nomad Servers
resource "aws_lb_target_group" "nomad_servers" {
  name     = "${var.project_name}-${var.environment}-nomad-servers"
  port     = 4646
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = "/v1/status/leader"
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-nomad-servers-tg"
    Environment = var.environment
  }
}

# Target Group Attachment for Nomad Servers
resource "aws_lb_target_group_attachment" "nomad_servers" {
  count            = length(var.nomad_server_private_ips)
  target_group_arn = aws_lb_target_group.nomad_servers.arn
  target_id        = var.nomad_server_private_ips[count.index]
  port             = 4646
}

# Target Group for Consul Servers
resource "aws_lb_target_group" "consul_servers" {
  name     = "${var.project_name}-${var.environment}-consul-servers"
  port     = 8500
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = "/v1/status/leader"
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-consul-servers-tg"
    Environment = var.environment
  }
}

# Target Group Attachment for Consul Servers
resource "aws_lb_target_group_attachment" "consul_servers" {
  count            = length(var.consul_server_private_ips)
  target_group_arn = aws_lb_target_group.consul_servers.arn
  target_id        = var.consul_server_private_ips[count.index]
  port             = 8500
}

# Target Group for Vault Servers
resource "aws_lb_target_group" "vault_servers" {
  name     = "${var.project_name}-${var.environment}-vault-servers"
  port     = 8200
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = "/v1/sys/health"
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-vault-servers-tg"
    Environment = var.environment
  }
}

# Target Group Attachment for Vault Servers
resource "aws_lb_target_group_attachment" "vault_servers" {
  count            = length(var.vault_server_private_ips)
  target_group_arn = aws_lb_target_group.vault_servers.arn
  target_id        = var.vault_server_private_ips[count.index]
  port             = 8200
}

# ALB Listener for HTTP
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = "redirect"
    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}

# ALB Listener for HTTPS
resource "aws_lb_listener" "https" {
  count             = var.certificate_arn != "" ? 1 : 0
  load_balancer_arn = aws_lb.main.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS-1-2-2017-01"
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.nomad_servers.arn
  }
}

# ALB Listener Rules
resource "aws_lb_listener_rule" "nomad" {
  count        = var.certificate_arn != "" ? 1 : 0
  listener_arn = aws_lb_listener.https[0].arn
  priority     = 100

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.nomad_servers.arn
  }

  condition {
    path_pattern {
      values = ["/nomad*", "/nomad/*"]
    }
  }
}

resource "aws_lb_listener_rule" "consul" {
  count        = var.certificate_arn != "" ? 1 : 0
  listener_arn = aws_lb_listener.https[0].arn
  priority     = 200

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.consul_servers.arn
  }

  condition {
    path_pattern {
      values = ["/consul*", "/consul/*"]
    }
  }
}

resource "aws_lb_listener_rule" "vault" {
  count        = var.certificate_arn != "" ? 1 : 0
  listener_arn = aws_lb_listener.https[0].arn
  priority     = 300

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.vault_servers.arn
  }

  condition {
    path_pattern {
      values = ["/vault*", "/vault/*"]
    }
  }
}
