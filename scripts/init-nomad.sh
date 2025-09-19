#!/bin/bash

# Nomad Cluster Initialization Script
# This script initializes the Nomad cluster after infrastructure deployment

set -e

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

# Get Terraform outputs
get_terraform_outputs() {
    log_info "Getting Terraform outputs..."
    
    cd "$PROJECT_ROOT/terraform/aws"
    
    ALB_DNS=$(terraform output -raw alb_dns_name)
    NOMAD_UI_URL=$(terraform output -raw nomad_ui_url)
    CONSUL_UI_URL=$(terraform output -raw consul_ui_url)
    VAULT_UI_URL=$(terraform output -raw vault_ui_url)
    
    log_success "Terraform outputs retrieved"
}

# Wait for services to be ready
wait_for_services() {
    log_info "Waiting for services to be ready..."
    
    # Wait for Consul
    log_info "Waiting for Consul to be ready..."
    timeout 300 bash -c 'until curl -s http://'$ALB_DNS'/consul/v1/status/leader | grep -q "."; do sleep 10; done'
    log_success "Consul is ready"
    
    # Wait for Nomad
    log_info "Waiting for Nomad to be ready..."
    timeout 300 bash -c 'until curl -s http://'$ALB_DNS'/nomad/v1/status/leader | grep -q "."; do sleep 10; done'
    log_success "Nomad is ready"
    
    # Wait for Vault
    log_info "Waiting for Vault to be ready..."
    timeout 300 bash -c 'until curl -s http://'$ALB_DNS'/vault/v1/sys/health | grep -q "initialized"; do sleep 10; done'
    log_success "Vault is ready"
}

# Initialize Vault
init_vault() {
    log_info "Initializing Vault..."
    
    # Check if Vault is already initialized
    VAULT_STATUS=$(curl -s http://$ALB_DNS/vault/v1/sys/init | jq -r '.initialized' 2>/dev/null || echo "false")
    
    if [[ "$VAULT_STATUS" == "true" ]]; then
        log_warning "Vault is already initialized"
        return
    fi
    
    # Initialize Vault
    VAULT_INIT=$(curl -s -X PUT http://$ALB_DNS/vault/v1/sys/init \
        -d '{"secret_shares":5,"secret_threshold":3}')
    
    UNSEAL_KEYS=$(echo $VAULT_INIT | jq -r '.keys[]')
    ROOT_TOKEN=$(echo $VAULT_INIT | jq -r '.root_token')
    
    log_success "Vault initialized"
    log_warning "IMPORTANT: Save these credentials securely!"
    echo "Unseal Keys:"
    echo "$UNSEAL_KEYS" | nl
    echo "Root Token: $ROOT_TOKEN"
    echo ""
    
    # Save credentials to file
    cat > "$PROJECT_ROOT/vault-credentials.txt" << EOF
Vault Credentials
================

Unseal Keys:
$(echo "$UNSEAL_KEYS" | nl)

Root Token: $ROOT_TOKEN

Save this file securely and delete it after copying the credentials!
EOF
    
    log_info "Credentials saved to vault-credentials.txt"
}

# Unseal Vault
unseal_vault() {
    log_info "Unsealing Vault..."
    
    # Read unseal keys from file
    if [[ -f "$PROJECT_ROOT/vault-credentials.txt" ]]; then
        UNSEAL_KEYS=$(grep -A 10 "Unseal Keys:" "$PROJECT_ROOT/vault-credentials.txt" | grep -v "Unseal Keys:" | grep -v "=" | grep -v "^$" | awk '{print $2}')
    else
        log_error "vault-credentials.txt not found. Please run init-vault.sh first"
        exit 1
    fi
    
    # Unseal Vault with first 3 keys
    KEY_COUNT=0
    for key in $UNSEAL_KEYS; do
        if [[ $KEY_COUNT -lt 3 ]]; then
            curl -s -X PUT http://$ALB_DNS/vault/v1/sys/unseal \
                -d "{\"key\":\"$key\"}" > /dev/null
            KEY_COUNT=$((KEY_COUNT + 1))
        fi
    done
    
    log_success "Vault unsealed"
}

# Configure Nomad with Vault
configure_nomad_vault() {
    log_info "Configuring Nomad with Vault..."
    
    # Get Vault token
    if [[ -f "$PROJECT_ROOT/vault-credentials.txt" ]]; then
        VAULT_TOKEN=$(grep "Root Token:" "$PROJECT_ROOT/vault-credentials.txt" | awk '{print $3}')
    else
        log_error "vault-credentials.txt not found"
        exit 1
    fi
    
    # Create Vault policy for Nomad
    curl -s -X PUT http://$ALB_DNS/vault/v1/sys/policies/acl/nomad-server \
        -H "X-Vault-Token: $VAULT_TOKEN" \
        -d '{
            "policy": "path \"secret/data/nomad/*\" { capabilities = [\"read\"] }"
        }' > /dev/null
    
    # Create Vault token for Nomad
    NOMAD_TOKEN=$(curl -s -X POST http://$ALB_DNS/vault/v1/auth/token/create \
        -H "X-Vault-Token: $VAULT_TOKEN" \
        -d '{
            "policies": ["nomad-server"],
            "ttl": "24h"
        }' | jq -r '.auth.client_token')
    
    log_success "Nomad configured with Vault"
    log_info "Nomad Vault token: $NOMAD_TOKEN"
}

# Deploy sample jobs
deploy_sample_jobs() {
    log_info "Deploying sample jobs..."
    
    # Deploy hello-world job
    if [[ -f "$PROJECT_ROOT/sample-jobs/hello-world.nomad" ]]; then
        curl -s -X POST http://$ALB_DNS/nomad/v1/jobs \
            -H "Content-Type: application/json" \
            -d @"$PROJECT_ROOT/sample-jobs/hello-world.nomad" > /dev/null
        log_success "Hello World job deployed"
    fi
    
    # Deploy API service job
    if [[ -f "$PROJECT_ROOT/sample-jobs/api-service.nomad" ]]; then
        curl -s -X POST http://$ALB_DNS/nomad/v1/jobs \
            -H "Content-Type: application/json" \
            -d @"$PROJECT_ROOT/sample-jobs/api-service.nomad" > /dev/null
        log_success "API service job deployed"
    fi
    
    # Deploy batch job
    if [[ -f "$PROJECT_ROOT/sample-jobs/batch-job.nomad" ]]; then
        curl -s -X POST http://$ALB_DNS/nomad/v1/jobs \
            -H "Content-Type: application/json" \
            -d @"$PROJECT_ROOT/sample-jobs/batch-job.nomad" > /dev/null
        log_success "Batch job deployed"
    fi
    
    log_success "All sample jobs deployed"
}

# Main execution
main() {
    log_info "Initializing Nomad cluster..."
    
    get_terraform_outputs
    wait_for_services
    init_vault
    unseal_vault
    configure_nomad_vault
    deploy_sample_jobs
    
    log_success "Nomad cluster initialization completed!"
    echo ""
    log_info "Access URLs:"
    echo "  Nomad UI: $NOMAD_UI_URL"
    echo "  Consul UI: $CONSUL_UI_URL"
    echo "  Vault UI: $VAULT_UI_URL"
    echo ""
    log_warning "Remember to save your Vault credentials securely!"
}

# Run main function
main "$@"
