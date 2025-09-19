#!/bin/bash

# Nomad Cluster Destruction Script
# Usage: ./destroy.sh <provider> [environment]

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

log_info "Destroying Nomad cluster on $PROVIDER for environment: $ENVIRONMENT"

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if terraform is installed
    if ! command -v terraform &> /dev/null; then
        log_error "Terraform is not installed. Please install Terraform >= 1.0"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Destroy Terraform
destroy_terraform() {
    log_info "Destroying Terraform infrastructure..."
    
    cd "$PROJECT_ROOT/terraform/$PROVIDER"
    
    # Check if terraform.tfvars exists
    if [[ ! -f "terraform.tfvars" ]]; then
        log_error "terraform.tfvars not found. Cannot destroy without configuration."
        exit 1
    fi
    
    # Plan destruction
    terraform plan -destroy -out=tfdestroy
    
    # Ask for confirmation
    echo ""
    log_warning "This will DESTROY all infrastructure and data!"
    log_warning "This action cannot be undone!"
    read -p "Are you sure you want to continue? (yes/no): " -r
    
    if [[ $REPLY == "yes" ]]; then
        terraform apply tfdestroy
        log_success "Infrastructure destroyed"
    else
        log_info "Destruction cancelled"
        exit 0
    fi
}

# Cleanup local files
cleanup_local() {
    log_info "Cleaning up local files..."
    
    # Remove credential files
    if [[ -f "$PROJECT_ROOT/vault-credentials.txt" ]]; then
        rm -f "$PROJECT_ROOT/vault-credentials.txt"
        log_info "Removed vault-credentials.txt"
    fi
    
    # Remove sample job file
    if [[ -f "$PROJECT_ROOT/sample-job.nomad" ]]; then
        rm -f "$PROJECT_ROOT/sample-job.nomad"
        log_info "Removed sample-job.nomad"
    fi
    
    # Remove terraform plan files
    cd "$PROJECT_ROOT/terraform/$PROVIDER"
    rm -f tfplan tfdestroy
    
    log_success "Local cleanup completed"
}

# Main execution
main() {
    log_info "Starting Nomad cluster destruction..."
    
    check_prerequisites
    destroy_terraform
    cleanup_local
    
    log_success "Nomad cluster destruction completed!"
    echo ""
    log_info "All infrastructure and data have been destroyed."
    log_info "Remember to clean up any remaining resources manually if needed."
}

# Run main function
main "$@"
