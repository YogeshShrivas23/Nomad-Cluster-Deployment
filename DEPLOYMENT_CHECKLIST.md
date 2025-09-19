# Nomad Cluster Deployment Checklist

## Pre-Deployment Checklist

### ✅ Prerequisites
- [ ] AWS CLI configured with appropriate permissions
- [ ] Terraform >= 1.0 installed
- [ ] jq installed
- [ ] SSH key pair exists in target AWS region
- [ ] AWS account has sufficient permissions for:
  - EC2 (instances, security groups, VPC)
  - IAM (roles, policies, instance profiles)
  - Auto Scaling (launch templates, ASGs)
  - ELB (load balancers, target groups)
  - CloudWatch (logs, metrics, alarms)
  - SNS (notifications)
  - KMS (encryption keys)

### ✅ Configuration
- [ ] `terraform.tfvars` configured with your settings
- [ ] Key pair name specified in variables
- [ ] Region and availability zones configured
- [ ] Instance types appropriate for your workload
- [ ] Security groups allow your IP access

## Deployment Checklist

### ✅ Infrastructure Deployment
- [ ] Run `./scripts/deploy.sh aws prod`
- [ ] Verify all Terraform resources created successfully
- [ ] Check VPC and subnets are created
- [ ] Verify security groups are configured
- [ ] Confirm IAM roles and policies are created
- [ ] Validate Auto Scaling Groups are running
- [ ] Check Application Load Balancer is healthy

### ✅ Service Initialization
- [ ] Run `./scripts/init-nomad.sh`
- [ ] Verify Vault is initialized and unsealed
- [ ] Check Nomad cluster has a leader
- [ ] Confirm Consul cluster is healthy
- [ ] Validate all services are registered in Consul
- [ ] Check sample jobs are deployed successfully

### ✅ Service Access
- [ ] Nomad UI accessible via load balancer
- [ ] Consul UI accessible via load balancer
- [ ] Vault UI accessible via load balancer
- [ ] All services respond to health checks
- [ ] SSL/TLS working (if certificate provided)

### ✅ Monitoring Setup
- [ ] Prometheus is collecting metrics
- [ ] Grafana dashboards are accessible
- [ ] AlertManager is configured
- [ ] CloudWatch logs are being collected
- [ ] Service discovery is working

## Post-Deployment Validation

### ✅ Cluster Health
- [ ] Run `./scripts/test-cluster.sh`
- [ ] All services are healthy
- [ ] Cluster has proper leader election
- [ ] Client nodes are registered
- [ ] Jobs are running successfully

### ✅ Security Validation
- [ ] All communications use TLS
- [ ] Network segmentation is working
- [ ] Security groups are restrictive
- [ ] IAM roles follow least privilege
- [ ] Vault secrets are properly managed

### ✅ Scalability Testing
- [ ] Auto-scaling triggers work correctly
- [ ] New client nodes join cluster
- [ ] Load balancer distributes traffic
- [ ] Health checks remove unhealthy instances

## Troubleshooting

### Common Issues

#### Services Not Starting
```bash
# Check service status
systemctl status nomad consul vault

# Check logs
journalctl -u nomad -f
journalctl -u consul -f
journalctl -u vault -f
```

#### Load Balancer Issues
```bash
# Check target group health
aws elbv2 describe-target-health --target-group-arn <target-group-arn>

# Check security group rules
aws ec2 describe-security-groups --group-ids <security-group-id>
```

#### Service Discovery Issues
```bash
# Check Consul services
curl http://your-alb/consul/v1/catalog/services

# Check Nomad jobs
curl http://your-alb/nomad/v1/jobs
```

## Cleanup Checklist

### ✅ Resource Cleanup
- [ ] Run `./scripts/destroy.sh aws prod`
- [ ] Verify all instances are terminated
- [ ] Check load balancers are deleted
- [ ] Confirm security groups are removed
- [ ] Validate IAM roles are cleaned up
- [ ] Check VPC and subnets are deleted

### ✅ Cost Verification
- [ ] No running EC2 instances
- [ ] No active load balancers
- [ ] No unused EBS volumes
- [ ] No orphaned security groups
- [ ] No unused IAM resources

## Production Readiness

### ✅ Security Hardening
- [ ] Enable VPC Flow Logs
- [ ] Configure WAF rules
- [ ] Implement network ACLs
- [ ] Enable GuardDuty
- [ ] Set up CloudTrail

### ✅ Monitoring & Alerting
- [ ] Configure SNS notifications
- [ ] Set up PagerDuty integration
- [ ] Create custom dashboards
- [ ] Configure log retention
- [ ] Set up backup monitoring

### ✅ Backup & Recovery
- [ ] Configure automated backups
- [ ] Test restore procedures
- [ ] Document recovery runbooks
- [ ] Set up cross-region replication
- [ ] Schedule regular DR tests

## Support & Maintenance

### ✅ Documentation
- [ ] Architecture diagrams updated
- [ ] Runbooks documented
- [ ] Troubleshooting guides created
- [ ] Contact information updated
- [ ] Escalation procedures defined

### ✅ Team Training
- [ ] Nomad training completed
- [ ] Consul training completed
- [ ] Vault training completed
- [ ] Monitoring tools training
- [ ] Emergency procedures training

## Success Criteria

### ✅ Functional Requirements
- [ ] All services are accessible via load balancer
- [ ] Sample jobs are running successfully
- [ ] Auto-scaling is working correctly
- [ ] Monitoring is collecting metrics
- [ ] Service discovery is functional

### ✅ Non-Functional Requirements
- [ ] High availability (99.9% uptime)
- [ ] Scalability (auto-scaling working)
- [ ] Security (TLS, network isolation)
- [ ] Observability (monitoring, logging)
- [ ] Maintainability (documentation, automation)

## Final Validation

### ✅ End-to-End Testing
- [ ] Deploy new job via Nomad UI
- [ ] Scale job up and down
- [ ] Test service discovery
- [ ] Verify monitoring alerts
- [ ] Test backup and restore

### ✅ Performance Testing
- [ ] Load test the cluster
- [ ] Verify auto-scaling performance
- [ ] Test failover scenarios
- [ ] Validate monitoring accuracy
- [ ] Check resource utilization

## Sign-off

- [ ] **Infrastructure Team**: All infrastructure components deployed and configured
- [ ] **Security Team**: Security controls implemented and validated
- [ ] **Operations Team**: Monitoring and alerting configured
- [ ] **Development Team**: Sample applications deployed and tested
- [ ] **Management**: Cost and resource requirements approved

**Deployment Date**: ___________
**Deployed By**: ___________
**Approved By**: ___________
