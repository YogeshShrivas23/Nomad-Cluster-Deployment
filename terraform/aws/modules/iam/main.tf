# IAM Roles and Policies for Nomad Cluster

# Nomad Server IAM Role
resource "aws_iam_role" "nomad_server" {
  name = "${var.project_name}-${var.environment}-nomad-server-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-nomad-server-role"
  }
}

# Nomad Server IAM Policy
resource "aws_iam_policy" "nomad_server" {
  name = "${var.project_name}-${var.environment}-nomad-server-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeTags",
          "ec2:DescribeVolumes",
          "ec2:CreateTags",
          "ec2:AttachVolume",
          "ec2:DetachVolume",
          "ec2:DescribeSnapshots",
          "ec2:CreateSnapshot",
          "ec2:DeleteSnapshot"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "autoscaling:DescribeAutoScalingGroups",
          "autoscaling:DescribeLaunchConfigurations",
          "autoscaling:DescribeScalingActivities"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "iam:PassRole"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-nomad-server-policy"
  }
}

# Attach policy to role
resource "aws_iam_role_policy_attachment" "nomad_server" {
  role       = aws_iam_role.nomad_server.name
  policy_arn = aws_iam_policy.nomad_server.arn
}

# Attach AWS managed policies
resource "aws_iam_role_policy_attachment" "nomad_server_ssm" {
  role       = aws_iam_role.nomad_server.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Nomad Server Instance Profile
resource "aws_iam_instance_profile" "nomad_server" {
  name = "${var.project_name}-${var.environment}-nomad-server-profile"
  role = aws_iam_role.nomad_server.name

  tags = {
    Name = "${var.project_name}-${var.environment}-nomad-server-profile"
  }
}

# Nomad Client IAM Role
resource "aws_iam_role" "nomad_client" {
  name = "${var.project_name}-${var.environment}-nomad-client-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-nomad-client-role"
  }
}

# Nomad Client IAM Policy
resource "aws_iam_policy" "nomad_client" {
  name = "${var.project_name}-${var.environment}-nomad-client-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeTags",
          "ec2:DescribeVolumes",
          "ec2:CreateTags",
          "ec2:AttachVolume",
          "ec2:DetachVolume",
          "ec2:DescribeSnapshots",
          "ec2:CreateSnapshot",
          "ec2:DeleteSnapshot"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "autoscaling:DescribeAutoScalingGroups",
          "autoscaling:DescribeLaunchConfigurations",
          "autoscaling:DescribeScalingActivities"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "iam:PassRole"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-nomad-client-policy"
  }
}

# Attach policy to role
resource "aws_iam_role_policy_attachment" "nomad_client" {
  role       = aws_iam_role.nomad_client.name
  policy_arn = aws_iam_policy.nomad_client.arn
}

# Attach AWS managed policies
resource "aws_iam_role_policy_attachment" "nomad_client_ssm" {
  role       = aws_iam_role.nomad_client.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Nomad Client Instance Profile
resource "aws_iam_instance_profile" "nomad_client" {
  name = "${var.project_name}-${var.environment}-nomad-client-profile"
  role = aws_iam_role.nomad_client.name

  tags = {
    Name = "${var.project_name}-${var.environment}-nomad-client-profile"
  }
}

# Consul Server IAM Role
resource "aws_iam_role" "consul_server" {
  name = "${var.project_name}-${var.environment}-consul-server-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-consul-server-role"
  }
}

# Consul Server IAM Policy
resource "aws_iam_policy" "consul_server" {
  name = "${var.project_name}-${var.environment}-consul-server-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeTags",
          "ec2:DescribeVolumes"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-consul-server-policy"
  }
}

# Attach policy to role
resource "aws_iam_role_policy_attachment" "consul_server" {
  role       = aws_iam_role.consul_server.name
  policy_arn = aws_iam_policy.consul_server.arn
}

# Attach AWS managed policies
resource "aws_iam_role_policy_attachment" "consul_server_ssm" {
  role       = aws_iam_role.consul_server.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Consul Server Instance Profile
resource "aws_iam_instance_profile" "consul_server" {
  name = "${var.project_name}-${var.environment}-consul-server-profile"
  role = aws_iam_role.consul_server.name

  tags = {
    Name = "${var.project_name}-${var.environment}-consul-server-profile"
  }
}

# Vault Server IAM Role
resource "aws_iam_role" "vault_server" {
  name = "${var.project_name}-${var.environment}-vault-server-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-vault-server-role"
  }
}

# Vault Server IAM Policy
resource "aws_iam_policy" "vault_server" {
  name = "${var.project_name}-${var.environment}-vault-server-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeTags",
          "ec2:DescribeVolumes"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-vault-server-policy"
  }
}

# Attach policy to role
resource "aws_iam_role_policy_attachment" "vault_server" {
  role       = aws_iam_role.vault_server.name
  policy_arn = aws_iam_policy.vault_server.arn
}

# Attach AWS managed policies
resource "aws_iam_role_policy_attachment" "vault_server_ssm" {
  role       = aws_iam_role.vault_server.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Vault Server Instance Profile
resource "aws_iam_instance_profile" "vault_server" {
  name = "${var.project_name}-${var.environment}-vault-server-profile"
  role = aws_iam_role.vault_server.name

  tags = {
    Name = "${var.project_name}-${var.environment}-vault-server-profile"
  }
}

# Monitoring IAM Role
resource "aws_iam_role" "monitoring" {
  name = "${var.project_name}-${var.environment}-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-monitoring-role"
  }
}

# Monitoring IAM Policy
resource "aws_iam_policy" "monitoring" {
  name = "${var.project_name}-${var.environment}-monitoring-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeTags",
          "ec2:DescribeVolumes"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "cloudwatch:PutMetricData",
          "cloudwatch:GetMetricStatistics",
          "cloudwatch:ListMetrics"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-monitoring-policy"
  }
}

# Attach policy to role
resource "aws_iam_role_policy_attachment" "monitoring" {
  role       = aws_iam_role.monitoring.name
  policy_arn = aws_iam_policy.monitoring.arn
}

# Attach AWS managed policies
resource "aws_iam_role_policy_attachment" "monitoring_ssm" {
  role       = aws_iam_role.monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Monitoring Instance Profile
resource "aws_iam_instance_profile" "monitoring" {
  name = "${var.project_name}-${var.environment}-monitoring-profile"
  role = aws_iam_role.monitoring.name

  tags = {
    Name = "${var.project_name}-${var.environment}-monitoring-profile"
  }
}
