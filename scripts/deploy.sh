#!/bin/bash

# Nomad Cluster Deployment Script
# Usage: ./deploy.sh <provider> [environment]

set -e

PROVIDER=${1:-aws}
ENVIRONMENT=${2:-prod}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if provider is supported
if [[ ! "$PROVIDER" =~ ^(aws|gcp|azure)$ ]]; then
    log_error "Unsupported provider: $PROVIDER"
    log_info "Supported providers: aws, gcp, azure"
    exit 1
fi

log_info "Deploying Nomad cluster on $PROVIDER for environment: $ENVIRONMENT"

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if terraform is installed
    if ! command -v terraform &> /dev/null; then
        log_error "Terraform is not installed. Please install Terraform >= 1.0"
        exit 1
    fi
    
    # Check terraform version
    TF_VERSION=$(terraform version -json | jq -r '.terraform_version')
    if [[ $(echo "$TF_VERSION" | cut -d. -f1) -lt 1 ]]; then
        log_error "Terraform version $TF_VERSION is not supported. Please upgrade to >= 1.0"
        exit 1
    fi
    
    # Check if jq is installed
    if ! command -v jq &> /dev/null; then
        log_error "jq is not installed. Please install jq"
        exit 1
    fi
    
    # Check provider-specific prerequisites
    case $PROVIDER in
        aws)
            if ! command -v aws &> /dev/null; then
                log_error "AWS CLI is not installed. Please install AWS CLI"
                exit 1
            fi
            ;;
        gcp)
            if ! command -v gcloud &> /dev/null; then
                log_error "Google Cloud CLI is not installed. Please install gcloud"
                exit 1
            fi
            ;;
        azure)
            if ! command -v az &> /dev/null; then
                log_error "Azure CLI is not installed. Please install Azure CLI"
                exit 1
            fi
            ;;
    esac
    
    log_success "Prerequisites check passed"
}

# Initialize Terraform
init_terraform() {
    log_info "Initializing Terraform..."
    
    cd "$PROJECT_ROOT/terraform/$PROVIDER"
    
    # Check if terraform.tfvars exists
    if [[ ! -f "terraform.tfvars" ]]; then
        log_warning "terraform.tfvars not found. Creating from example..."
        if [[ -f "terraform.tfvars.example" ]]; then
            cp terraform.tfvars.example terraform.tfvars
            log_warning "Please edit terraform.tfvars with your configuration before continuing"
            read -p "Press Enter to continue after editing terraform.tfvars..."
        else
            log_error "terraform.tfvars.example not found. Please create terraform.tfvars manually"
            exit 1
        fi
    fi
    
    terraform init
    log_success "Terraform initialized"
}

# Plan Terraform
plan_terraform() {
    log_info "Planning Terraform deployment..."
    
    terraform plan -out=tfplan
    log_success "Terraform plan completed"
}

# Apply Terraform
apply_terraform() {
    log_info "Applying Terraform configuration..."
    
    terraform apply tfplan
    log_success "Terraform apply completed"
}

# Post-deployment setup
post_deployment() {
    log_info "Running post-deployment setup..."
    
    # Get outputs
    ALB_DNS=$(terraform output -raw alb_dns_name)
    NOMAD_UI_URL=$(terraform output -raw nomad_ui_url)
    CONSUL_UI_URL=$(terraform output -raw consul_ui_url)
    VAULT_UI_URL=$(terraform output -raw vault_ui_url)
    
    log_success "Deployment completed successfully!"
    echo ""
    log_info "Access URLs:"
    echo "  Nomad UI: $NOMAD_UI_URL"
    echo "  Consul UI: $CONSUL_UI_URL"
    echo "  Vault UI: $VAULT_UI_URL"
    echo ""
    log_info "Next steps:"
    echo "  1. Initialize Vault: ./scripts/init-vault.sh"
    echo "  2. Initialize Nomad: ./scripts/init-nomad.sh"
    echo "  3. Deploy sample job: ./scripts/deploy-sample-job.sh"
}

# Main execution
main() {
    log_info "Starting Nomad cluster deployment..."
    
    check_prerequisites
    init_terraform
    plan_terraform
    
    # Ask for confirmation
    echo ""
    log_warning "This will create infrastructure that may incur costs."
    read -p "Do you want to continue? (y/N): " -n 1 -r
    echo ""
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        apply_terraform
        post_deployment
    else
        log_info "Deployment cancelled"
        exit 0
    fi
}

# Run main function
main "$@"
