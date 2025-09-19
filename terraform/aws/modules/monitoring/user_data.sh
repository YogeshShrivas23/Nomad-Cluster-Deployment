#!/bin/bash

# Update system
yum update -y

# Install required packages
yum install -y curl wget unzip jq docker

# Start Docker
systemctl start docker
systemctl enable docker

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/download/1.29.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Create monitoring directory
mkdir -p /opt/monitoring
cd /opt/monitoring

# Create Prometheus configuration
cat > prometheus.yml << EOF
global:
  scrape_interval: 15s
  evaluation_interval: 15s

rule_files:
  - "alert_rules.yml"

alerting:
  alertmanagers:
    - static_configs:
        - targets:
          - alertmanager:9093

scrape_configs:
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']

  - job_name: 'nomad'
    consul_sd_configs:
      - server: 'consul-server.service.consul:8500'
        services: ['nomad']
    metrics_path: '/v1/metrics'
    params:
      format: ['prometheus']

  - job_name: 'consul'
    consul_sd_configs:
      - server: 'consul-server.service.consul:8500'
        services: ['consul']
    metrics_path: '/v1/agent/metrics'
    params:
      format: ['prometheus']

  - job_name: 'vault'
    consul_sd_configs:
      - server: 'consul-server.service.consul:8500'
        services: ['vault']
    metrics_path: '/v1/sys/metrics'
    params:
      format: ['prometheus']

  - job_name: 'nomad-clients'
    consul_sd_configs:
      - server: 'consul-server.service.consul:8500'
        services: ['nomad-client']
    metrics_path: '/v1/metrics'
    params:
      format: ['prometheus']
EOF

# Create alert rules
cat > alert_rules.yml << EOF
groups:
  - name: nomad.rules
    rules:
      - alert: NomadServerDown
        expr: up{job="nomad"} == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Nomad server is down"
          description: "Nomad server has been down for more than 1 minute."

      - alert: NomadHighCPU
        expr: nomad_nomad_runtime_sys_bytes > 1000000000
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Nomad high CPU usage"
          description: "Nomad server CPU usage is high."

  - name: consul.rules
    rules:
      - alert: ConsulServerDown
        expr: up{job="consul"} == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Consul server is down"
          description: "Consul server has been down for more than 1 minute."

  - name: vault.rules
    rules:
      - alert: VaultServerDown
        expr: up{job="vault"} == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Vault server is down"
          description: "Vault server has been down for more than 1 minute."
EOF

# Create Docker Compose file
cat > docker-compose.yml << EOF
version: '3.8'

services:
  prometheus:
    image: prom/prometheus:latest
    container_name: prometheus
    ports:
      - "9090:9090"
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml
      - ./alert_rules.yml:/etc/prometheus/alert_rules.yml
    command:
      - '--config.file=/etc/prometheus/prometheus.yml'
      - '--storage.tsdb.path=/prometheus'
      - '--web.console.libraries=/etc/prometheus/console_libraries'
      - '--web.console.templates=/etc/prometheus/consoles'
      - '--web.enable-lifecycle'
    restart: unless-stopped

  grafana:
    image: grafana/grafana:latest
    container_name: grafana
    ports:
      - "3000:3000"
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=admin
    volumes:
      - grafana-storage:/var/lib/grafana
    restart: unless-stopped

  alertmanager:
    image: prom/alertmanager:latest
    container_name: alertmanager
    ports:
      - "9093:9093"
    volumes:
      - ./alertmanager.yml:/etc/alertmanager/alertmanager.yml
    command:
      - '--config.file=/etc/alertmanager/alertmanager.yml'
      - '--storage.path=/alertmanager'
    restart: unless-stopped

volumes:
  grafana-storage:
EOF

# Create AlertManager configuration
cat > alertmanager.yml << EOF
global:
  smtp_smarthost: 'localhost:587'
  smtp_from: 'alertmanager@${var.project_name}.local'

route:
  group_by: ['alertname']
  group_wait: 10s
  group_interval: 10s
  repeat_interval: 1h
  receiver: 'web.hook'

receivers:
  - name: 'web.hook'
    webhook_configs:
      - url: 'http://127.0.0.1:5001/'
EOF

# Start monitoring stack
docker-compose up -d

# Configure log rotation
cat > /etc/logrotate.d/monitoring << EOF
/var/log/monitoring/*.log {
    daily
    missingok
    rotate 7
    compress
    delaycompress
    notifempty
    create 644 root root
    postrotate
        docker-compose restart > /dev/null 2>&1 || true
    endscript
}
EOF

# Install CloudWatch agent
wget https://s3.amazonaws.com/amazoncloudwatch-agent/amazon_linux/amd64/latest/amazon-cloudwatch-agent.rpm
rpm -U ./amazon-cloudwatch-agent.rpm

# Configure CloudWatch agent
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json << EOF
{
    "logs": {
        "logs_collected": {
            "files": {
                "collect_list": [
                    {
                        "file_path": "/var/log/monitoring/*.log",
                        "log_group_name": "/aws/ec2/${var.project_name}-${var.environment}-monitoring",
                        "log_stream_name": "monitoring"
                    }
                ]
            }
        }
    },
    "metrics": {
        "namespace": "Monitoring",
        "metrics_collected": {
            "cpu": {
                "measurement": [
                    "cpu_usage_idle",
                    "cpu_usage_iowait",
                    "cpu_usage_user",
                    "cpu_usage_system"
                ],
                "metrics_collection_interval": 60
            },
            "disk": {
                "measurement": [
                    "used_percent"
                ],
                "metrics_collection_interval": 60,
                "resources": [
                    "*"
                ]
            },
            "diskio": {
                "measurement": [
                    "io_time"
                ],
                "metrics_collection_interval": 60,
                "resources": [
                    "*"
                ]
            },
            "mem": {
                "measurement": [
                    "mem_used_percent"
                ],
                "metrics_collection_interval": 60
            }
        }
    }
}
EOF

# Start CloudWatch agent
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
    -a fetch-config \
    -m ec2 \
    -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \
    -s
