variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs"
  type        = list(string)
}

variable "security_group_ids" {
  description = "List of security group IDs"
  type        = list(string)
}

variable "iam_instance_profile_name" {
  description = "Name of the IAM instance profile"
  type        = string
}

variable "instance_type" {
  description = "Instance type for Nomad clients"
  type        = string
  default     = "t3.large"
}

variable "min_size" {
  description = "Minimum number of Nomad clients"
  type        = number
  default     = 1
}

variable "max_size" {
  description = "Maximum number of Nomad clients"
  type        = number
  default     = 10
}

variable "desired_capacity" {
  description = "Desired number of Nomad clients"
  type        = number
  default     = 2
}

variable "key_name" {
  description = "Name of the AWS key pair"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "project_name" {
  description = "Project name"
  type        = string
}
