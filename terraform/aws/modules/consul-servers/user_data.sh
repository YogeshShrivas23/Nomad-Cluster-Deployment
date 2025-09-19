#!/bin/bash

# Update system
yum update -y

# Install required packages
yum install -y curl wget unzip jq

# Install Consul
cd /tmp
wget https://releases.hashicorp.com/consul/1.16.0/consul_1.16.0_linux_amd64.zip
unzip consul_1.16.0_linux_amd64.zip
mv consul /usr/local/bin/
chmod +x /usr/local/bin/consul

# Create consul user
useradd --system --home /etc/consul.d --shell /bin/false consul

# Create directories
mkdir -p /etc/consul.d
mkdir -p /opt/consul
chown -R consul:consul /etc/consul.d
chown -R consul:consul /opt/consul

# Get instance metadata
INSTANCE_ID=$(curl -s http://169.254.169.254/latest/meta-data/instance-id)
PRIVATE_IP=$(curl -s http://169.254.169.254/latest/meta-data/local-ipv4)
REGION=$(curl -s http://169.254.169.254/latest/meta-data/placement/region)

# Create Consul server configuration
cat > /etc/consul.d/consul.hcl << EOF
datacenter = "${var.environment}"
data_dir = "/opt/consul"
log_level = "INFO"
node_name = "$${INSTANCE_ID}"
server = true
bootstrap_expect = ${var.consul_server_count}
retry_join = ["provider=aws tag_key=Role tag_value=consul-server"]
ui_config {
  enabled = true
}
connect {
  enabled = true
}
ports {
  grpc = 8502
}
EOF

# Create systemd service for Consul
cat > /etc/systemd/system/consul.service << EOF
[Unit]
Description=Consul
Documentation=https://www.consul.io/
Requires=network-online.target
After=network-online.target
ConditionFileNotEmpty=/etc/consul.d/consul.hcl

[Service]
Type=notify
User=consul
Group=consul
ExecStart=/usr/local/bin/consul agent -config-dir=/etc/consul.d/
ExecReload=/bin/kill -HUP \$MAINPID
KillMode=process
Restart=on-failure
RestartSec=5
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
EOF

# Enable and start service
systemctl daemon-reload
systemctl enable consul
systemctl start consul

# Wait for service to start
sleep 30

# Configure log rotation
cat > /etc/logrotate.d/consul << EOF
/var/log/consul/*.log {
    daily
    missingok
    rotate 7
    compress
    delaycompress
    notifempty
    create 644 consul consul
    postrotate
        systemctl reload consul > /dev/null 2>&1 || true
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
                        "file_path": "/var/log/consul/*.log",
                        "log_group_name": "/aws/ec2/${var.project_name}-${var.environment}-consul-server",
                        "log_stream_name": "consul-server"
                    }
                ]
            }
        }
    },
    "metrics": {
        "namespace": "Consul/Server",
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
