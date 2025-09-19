#!/bin/bash

# Nomad Cluster Testing Script
# This script validates the deployed Nomad cluster functionality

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

# Test service connectivity
test_service_connectivity() {
    log_info "Testing service connectivity..."
    
    # Test Nomad
    if curl -s -f http://$ALB_DNS/nomad/v1/status/leader > /dev/null; then
        log_success "Nomad is accessible"
    else
        log_error "Nomad is not accessible"
        return 1
    fi
    
    # Test Consul
    if curl -s -f http://$ALB_DNS/consul/v1/status/leader > /dev/null; then
        log_success "Consul is accessible"
    else
        log_error "Consul is not accessible"
        return 1
    fi
    
    # Test Vault
    if curl -s -f http://$ALB_DNS/vault/v1/sys/health > /dev/null; then
        log_success "Vault is accessible"
    else
        log_error "Vault is not accessible"
        return 1
    fi
}

# Test Nomad cluster health
test_nomad_cluster() {
    log_info "Testing Nomad cluster health..."
    
    # Check cluster status
    NOMAD_LEADER=$(curl -s http://$ALB_DNS/nomad/v1/status/leader | tr -d '"')
    if [[ -n "$NOMAD_LEADER" ]]; then
        log_success "Nomad cluster has a leader: $NOMAD_LEADER"
    else
        log_error "Nomad cluster has no leader"
        return 1
    fi
    
    # Check cluster members
    NOMAD_MEMBERS=$(curl -s http://$ALB_DNS/nomad/v1/agent/members | jq -r '.Members | length')
    log_info "Nomad cluster has $NOMAD_MEMBERS members"
    
    # Check client nodes
    NOMAD_CLIENTS=$(curl -s http://$ALB_DNS/nomad/v1/nodes | jq -r '. | length')
    log_info "Nomad has $NOMAD_CLIENTS client nodes"
    
    if [[ $NOMAD_CLIENTS -gt 0 ]]; then
        log_success "Nomad clients are registered"
    else
        log_warning "No Nomad clients registered"
    fi
}

# Test Consul cluster health
test_consul_cluster() {
    log_info "Testing Consul cluster health..."
    
    # Check cluster status
    CONSUL_LEADER=$(curl -s http://$ALB_DNS/consul/v1/status/leader | tr -d '"')
    if [[ -n "$CONSUL_LEADER" ]]; then
        log_success "Consul cluster has a leader: $CONSUL_LEADER"
    else
        log_error "Consul cluster has no leader"
        return 1
    fi
    
    # Check cluster members
    CONSUL_MEMBERS=$(curl -s http://$ALB_DNS/consul/v1/status/peers | jq -r '. | length')
    log_info "Consul cluster has $CONSUL_MEMBERS members"
    
    # Check services
    CONSUL_SERVICES=$(curl -s http://$ALB_DNS/consul/v1/catalog/services | jq -r 'keys | length')
    log_info "Consul has $CONSUL_SERVICES registered services"
}

# Test Vault cluster health
test_vault_cluster() {
    log_info "Testing Vault cluster health..."
    
    # Check Vault status
    VAULT_STATUS=$(curl -s http://$ALB_DNS/vault/v1/sys/health | jq -r '.initialized')
    if [[ "$VAULT_STATUS" == "true" ]]; then
        log_success "Vault is initialized"
    else
        log_error "Vault is not initialized"
        return 1
    fi
    
    # Check Vault seal status
    VAULT_SEALED=$(curl -s http://$ALB_DNS/vault/v1/sys/health | jq -r '.sealed')
    if [[ "$VAULT_SEALED" == "false" ]]; then
        log_success "Vault is unsealed"
    else
        log_warning "Vault is sealed"
    fi
}

# Test deployed jobs
test_deployed_jobs() {
    log_info "Testing deployed jobs..."
    
    # Get job list
    JOBS=$(curl -s http://$ALB_DNS/nomad/v1/jobs | jq -r '.[].ID')
    
    if [[ -n "$JOBS" ]]; then
        log_success "Found deployed jobs:"
        echo "$JOBS" | while read job; do
            log_info "  - $job"
            
            # Get job status
            JOB_STATUS=$(curl -s http://$ALB_DNS/nomad/v1/job/$job | jq -r '.Status')
            log_info "    Status: $JOB_STATUS"
            
            # Get job allocations
            ALLOCATIONS=$(curl -s http://$ALB_DNS/nomad/v1/job/$job/allocations | jq -r '. | length')
            log_info "    Allocations: $ALLOCATIONS"
        done
    else
        log_warning "No jobs found"
    fi
}

# Test service discovery
test_service_discovery() {
    log_info "Testing service discovery..."
    
    # Check if services are registered in Consul
    SERVICES=$(curl -s http://$ALB_DNS/consul/v1/catalog/services | jq -r 'keys[]')
    
    if echo "$SERVICES" | grep -q "nomad"; then
        log_success "Nomad service is registered in Consul"
    else
        log_warning "Nomad service not found in Consul"
    fi
    
    if echo "$SERVICES" | grep -q "consul"; then
        log_success "Consul service is registered"
    else
        log_warning "Consul service not found"
    fi
    
    if echo "$SERVICES" | grep -q "vault"; then
        log_success "Vault service is registered in Consul"
    else
        log_warning "Vault service not found in Consul"
    fi
}

# Test monitoring stack
test_monitoring_stack() {
    log_info "Testing monitoring stack..."
    
    # Check if monitoring instance is running
    MONITORING_INSTANCE=$(aws ec2 describe-instances \
        --filters "Name=tag:Role,Values=monitoring" \
        "Name=instance-state-name,Values=running" \
        --query 'Reservations[0].Instances[0].PrivateIpAddress' \
        --output text 2>/dev/null || echo "none")
    
    if [[ "$MONITORING_INSTANCE" != "none" && "$MONITORING_INSTANCE" != "None" ]]; then
        log_success "Monitoring instance is running: $MONITORING_INSTANCE"
        
        # Test Prometheus (internal access only)
        log_info "Prometheus should be accessible at: http://$MONITORING_INSTANCE:9090"
        log_info "Grafana should be accessible at: http://$MONITORING_INSTANCE:3000"
    else
        log_warning "Monitoring instance not found or not running"
    fi
}

# Generate test report
generate_test_report() {
    log_info "Generating test report..."
    
    cat > "$PROJECT_ROOT/test-report.txt" << EOF
Nomad Cluster Test Report
========================
Generated: $(date)

Access URLs:
- Nomad UI: $NOMAD_UI_URL
- Consul UI: $CONSUL_UI_URL
- Vault UI: $VAULT_UI_URL

Cluster Status:
- Nomad Leader: $(curl -s http://$ALB_DNS/nomad/v1/status/leader | tr -d '"')
- Consul Leader: $(curl -s http://$ALB_DNS/consul/v1/status/leader | tr -d '"')
- Vault Status: $(curl -s http://$ALB_DNS/vault/v1/sys/health | jq -r '.initialized')

Services:
$(curl -s http://$ALB_DNS/consul/v1/catalog/services | jq -r 'keys[]' | sed 's/^/- /')

Jobs:
$(curl -s http://$ALB_DNS/nomad/v1/jobs | jq -r '.[].ID' | sed 's/^/- /')

EOF
    
    log_success "Test report generated: test-report.txt"
}

# Main execution
main() {
    log_info "Starting Nomad cluster testing..."
    
    get_terraform_outputs
    test_service_connectivity
    test_nomad_cluster
    test_consul_cluster
    test_vault_cluster
    test_deployed_jobs
    test_service_discovery
    test_monitoring_stack
    generate_test_report
    
    log_success "Nomad cluster testing completed!"
    echo ""
    log_info "Access URLs:"
    echo "  Nomad UI: $NOMAD_UI_URL"
    echo "  Consul UI: $CONSUL_UI_URL"
    echo "  Vault UI: $VAULT_UI_URL"
    echo ""
    log_info "Test report saved to: test-report.txt"
}

# Run main function
main "$@"
