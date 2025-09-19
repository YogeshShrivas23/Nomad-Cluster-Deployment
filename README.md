# HashiCorp Nomad Cluster Deployment

A production-ready, secure, and scalable HashiCorp Nomad cluster deployment with multi-cloud support.

## Architecture Overview

This deployment creates a highly available Nomad cluster with the following components:

- **Nomad Servers**: 3-node cluster for high availability
- **Nomad Clients**: Auto-scaling worker nodes
- **Consul**: Service discovery and health checks
- **Vault**: Secrets management and PKI
- **Monitoring**: Prometheus, Grafana, and AlertManager
- **Load Balancing**: HAProxy for external access

## Security Features

- TLS encryption for all communications
- ACLs for fine-grained access control
- Network segmentation with private subnets
- Vault integration for dynamic secrets
- RBAC with service accounts

## Supported Cloud Providers

- AWS (EC2, VPC, IAM, ELB)
- Google Cloud Platform (GCE, VPC, IAM, Load Balancer)
- Microsoft Azure (VM, VNet, RBAC, Load Balancer)

## Quick Start

### Prerequisites
- **Terraform** >= 1.0
- **AWS CLI** configured with appropriate permissions
- **jq** (JSON processor)
- **curl** (HTTP client)
- **SSH key pair** in your AWS region

### 1. Configure Your Environment
```bash
# Clone the repository
git clone <repository-url>
cd nomad-cluster-deployment

# Configure AWS variables
cd terraform/aws
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your configuration
```

### 2. Deploy Infrastructure
```bash
# Deploy the complete infrastructure
./scripts/deploy.sh aws prod

# This will:
# - Create VPC, subnets, security groups
# - Deploy Nomad servers (3 nodes)
# - Deploy auto-scaling Nomad clients
# - Deploy Consul cluster (3 nodes)
# - Deploy Vault cluster (3 nodes)
# - Deploy monitoring stack
# - Configure load balancer
```

### 3. Initialize Services
```bash
# Initialize and configure all services
./scripts/init-nomad.sh

# This will:
# - Initialize Vault with unseal keys
# - Configure Nomad with Vault integration
# - Deploy sample jobs (hello-world, api-service, batch-job)
```

### 4. Test Your Cluster
```bash
# Run comprehensive cluster tests
./scripts/test-cluster.sh

# This will:
# - Test service connectivity
# - Validate cluster health
# - Check deployed jobs
# - Generate test report
```

### 5. Access Your Cluster
- **Nomad UI**: `https://your-alb-dns/nomad`
- **Consul UI**: `https://your-alb-dns/consul`
- **Vault UI**: `https://your-alb-dns/vault`
- **Grafana**: `http://monitoring-instance:3000` (internal)
- **Prometheus**: `http://monitoring-instance:9090` (internal)

## Directory Structure

```
├── terraform/           # Infrastructure as Code
│   └── aws/            # AWS-specific configurations
│       ├── main.tf     # Main Terraform configuration
│       ├── variables.tf # Input variables
│       ├── outputs.tf  # Output values
│       └── modules/     # Reusable Terraform modules
├── sample-jobs/         # Sample Nomad job definitions
│   ├── hello-world.nomad
│   ├── api-service.nomad
│   └── batch-job.nomad
├── scripts/            # Deployment and management scripts
│   ├── deploy.sh       # Main deployment script
│   ├── init-nomad.sh   # Service initialization
│   ├── test-cluster.sh # Cluster testing
│   └── destroy.sh      # Infrastructure cleanup
└── docs/               # Documentation
    ├── ARCHITECTURE.md # Architecture overview
    └── DEPLOYMENT.md   # Deployment guide
```

## Sample Jobs

The deployment includes several sample jobs to demonstrate Nomad functionality:

### Hello World Service
- **Type**: Service
- **Instances**: 3
- **Image**: nginx:alpine
- **Purpose**: Web service demonstration

### API Service
- **Type**: Service  
- **Instances**: 2
- **Image**: hashicorp/http-echo
- **Purpose**: API service demonstration

### Batch Job
- **Type**: Batch
- **Instances**: 1
- **Image**: alpine:latest
- **Purpose**: Batch processing demonstration

## Cleanup

To destroy the infrastructure:

```bash
# Destroy all resources
./scripts/destroy.sh aws prod

# This will:
# - Terminate all instances
# - Delete load balancers and target groups
# - Remove security groups and IAM roles
# - Clean up VPC and subnets
# - Remove all associated resources
```

## Security Considerations

- All communications use TLS
- Private subnets for internal traffic
- Public subnets only for load balancers
- Network ACLs and security groups
- Regular security updates and patches
- Secrets rotation via Vault
