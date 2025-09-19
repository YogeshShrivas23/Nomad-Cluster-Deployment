# Nomad Cluster Deployment Guide

## Prerequisites

### Required Tools
- **Terraform** >= 1.0
- **AWS CLI** (for AWS deployment)
- **jq** (JSON processor)
- **curl** (HTTP client)
- **SSH client** (for server access)

### AWS Prerequisites
- AWS Account with appropriate permissions
- AWS CLI configured with credentials
- Key pair created in the target region
- Domain name (optional, for SSL certificates)

### Permissions Required
- EC2 (instances, security groups, VPC)
- IAM (roles, policies, instance profiles)
- Auto Scaling (launch templates, ASGs)
- ELB (load balancers, target groups)
- CloudWatch (logs, metrics, alarms)
- SNS (notifications)
- KMS (encryption keys)

## Quick Start

### 1. Clone and Setup
```bash
git clone <repository-url>
cd nomad-cluster-deployment
```

### 2. Configure Variables
```bash
cd terraform/aws
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your configuration
```

### 3. Deploy Infrastructure
```bash
# From project root
./scripts/deploy.sh aws prod
```

### 4. Initialize Services
```bash
./scripts/init-nomad.sh
```

### 5. Access Services
- Nomad UI: `https://your-alb-dns/nomad`
- Consul UI: `https://your-alb-dns/consul`
- Vault UI: `https://your-alb-dns/vault`

## Detailed Deployment

### Step 1: Infrastructure Planning

#### Network Design
- **VPC CIDR**: 10.0.0.0/16
- **Public Subnets**: 10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24
- **Private Subnets**: 10.0.11.0/24, 10.0.12.0/24, 10.0.13.0/24
- **Database Subnets**: 10.0.21.0/24, 10.0.22.0/24, 10.0.23.0/24

#### Security Groups
- **Nomad Servers**: 4646, 4647, 4648, 22
- **Nomad Clients**: 4646, 20000-32000, 22
- **Consul Servers**: 8500, 8501, 8300-8302, 22
- **Vault Servers**: 8200, 8201, 22
- **Load Balancer**: 80, 443

### Step 2: Terraform Configuration

#### Variables Configuration
```hcl
# terraform.tfvars
aws_region = "us-west-2"
environment = "prod"
project_name = "nomad-cluster"
vpc_cidr = "10.0.0.0/16"
key_name = "your-key-pair"

# Server Configuration
nomad_server_instance_type = "t3.medium"
nomad_server_count = 3

# Client Configuration
nomad_client_instance_type = "t3.large"
nomad_client_min_size = 1
nomad_client_max_size = 10
nomad_client_desired_capacity = 2

# Security
allowed_cidr_blocks = ["0.0.0.0/0"]  # Restrict to your IPs
```

#### Provider Configuration
```hcl
# main.tf
provider "aws" {
  region = var.aws_region
  
  default_tags {
    tags = {
      Project     = "nomad-cluster"
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}
```

### Step 3: Infrastructure Deployment

#### Initialize Terraform
```bash
cd terraform/aws
terraform init
```

#### Plan Deployment
```bash
terraform plan -out=tfplan
```

#### Apply Configuration
```bash
terraform apply tfplan
```

### Step 4: Service Configuration

#### Consul Configuration
- **Datacenter**: Environment name
- **Server Mode**: Enabled for servers
- **Client Mode**: Enabled for clients
- **UI**: Enabled for all nodes
- **Connect**: Service mesh enabled

#### Nomad Configuration
- **Server Mode**: Enabled for servers
- **Client Mode**: Enabled for clients
- **Consul Integration**: Service discovery
- **Vault Integration**: Secrets management
- **Telemetry**: Prometheus metrics

#### Vault Configuration
- **Storage Backend**: Consul
- **UI**: Enabled
- **Auto-unseal**: AWS KMS (optional)
- **Policies**: Nomad-specific policies

### Step 5: Service Initialization

#### Vault Initialization
```bash
# Initialize Vault
curl -X PUT http://your-alb/vault/v1/sys/init \
  -d '{"secret_shares":5,"secret_threshold":3}'

# Unseal Vault (use 3 of 5 keys)
curl -X PUT http://your-alb/vault/v1/sys/unseal \
  -d '{"key":"your-unseal-key"}'
```

#### Nomad Bootstrap
```bash
# Check cluster status
curl http://your-alb/nomad/v1/status/leader

# Deploy sample job
nomad job run sample-job.nomad
```

### Step 6: Monitoring Setup

#### Prometheus Configuration
- **Scrape Targets**: Nomad, Consul, Vault
- **Alert Rules**: Service health, resource usage
- **Retention**: 30 days

#### Grafana Configuration
- **Dashboards**: Nomad, Consul, Vault, AWS
- **Data Sources**: Prometheus, CloudWatch
- **Alerts**: Notification channels

#### AlertManager Configuration
- **Routes**: Alert routing rules
- **Receivers**: SNS, email, Slack
- **Inhibition**: Alert suppression rules

## Post-Deployment

### Security Hardening

#### Network Security
- Restrict security group rules
- Enable VPC Flow Logs
- Configure WAF rules
- Implement network ACLs

#### Application Security
- Enable TLS for all services
- Configure ACLs
- Implement RBAC
- Regular security updates

#### Data Security
- Enable encryption at rest
- Configure backup encryption
- Implement key rotation
- Regular security audits

### Monitoring and Alerting

#### Key Metrics
- **Nomad**: Job success rate, resource usage
- **Consul**: Service health, leader election
- **Vault**: Unseal status, token usage
- **Infrastructure**: CPU, memory, disk, network

#### Alerting Rules
- Service down alerts
- High resource usage
- Security events
- Backup failures

### Backup and Recovery

#### Backup Strategy
- **Daily Backups**: Automated EBS snapshots
- **Cross-Region**: Multi-region backup
- **Retention**: 30 days
- **Testing**: Monthly restore tests

#### Recovery Procedures
- **RTO**: 4 hours
- **RPO**: 1 hour
- **Runbooks**: Detailed procedures
- **Testing**: Quarterly DR tests

## Troubleshooting

### Common Issues

#### Service Startup Issues
```bash
# Check service status
systemctl status nomad
systemctl status consul
systemctl status vault

# Check logs
journalctl -u nomad -f
journalctl -u consul -f
journalctl -u vault -f
```

#### Network Connectivity
```bash
# Test internal connectivity
curl http://nomad-server.service.consul:4646/v1/status/leader
curl http://consul-server.service.consul:8500/v1/status/leader
curl http://vault-server.service.consul:8200/v1/sys/health
```

#### Load Balancer Issues
```bash
# Check target group health
aws elbv2 describe-target-health --target-group-arn <target-group-arn>

# Check security group rules
aws ec2 describe-security-groups --group-ids <security-group-id>
```

### Log Analysis

#### Nomad Logs
```bash
# Server logs
journalctl -u nomad -f | grep ERROR

# Client logs
journalctl -u nomad -f | grep WARN
```

#### Consul Logs
```bash
# Server logs
journalctl -u consul -f | grep ERROR

# Client logs
journalctl -u consul -f | grep WARN
```

#### Vault Logs
```bash
# Server logs
journalctl -u vault -f | grep ERROR

# Unseal logs
journalctl -u vault -f | grep unseal
```

## Maintenance

### Regular Tasks

#### Weekly
- Review monitoring dashboards
- Check backup status
- Update security patches
- Review access logs

#### Monthly
- Test disaster recovery
- Review cost optimization
- Update documentation
- Security audit

#### Quarterly
- Full disaster recovery test
- Performance testing
- Security penetration testing
- Architecture review

### Updates and Upgrades

#### Nomad Updates
```bash
# Update Nomad binary
wget https://releases.hashicorp.com/nomad/1.7.1/nomad_1.7.1_linux_amd64.zip
unzip nomad_1.7.1_linux_amd64.zip
mv nomad /usr/local/bin/
systemctl restart nomad
```

#### Consul Updates
```bash
# Update Consul binary
wget https://releases.hashicorp.com/consul/1.16.1/consul_1.16.1_linux_amd64.zip
unzip consul_1.16.1_linux_amd64.zip
mv consul /usr/local/bin/
systemctl restart consul
```

#### Vault Updates
```bash
# Update Vault binary
wget https://releases.hashicorp.com/vault/1.15.1/vault_1.15.1_linux_amd64.zip
unzip vault_1.15.1_linux_amd64.zip
mv vault /usr/local/bin/
systemctl restart vault
```

## Cost Optimization

### Resource Optimization
- Use appropriate instance types
- Implement auto-scaling
- Use spot instances for non-critical workloads
- Regular right-sizing reviews

### Storage Optimization
- Use appropriate EBS volume types
- Implement lifecycle policies
- Regular cleanup of old data
- Compression and deduplication

### Network Optimization
- Use NAT Gateway efficiently
- Optimize data transfer costs
- Implement caching strategies
- Regular network usage review
