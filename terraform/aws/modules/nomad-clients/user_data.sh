#!/bin/bash

# Update system
yum update -y

# Install required packages
yum install -y curl wget unzip jq

# Install HashiCorp repository
curl -fsSL https://apt.releases.hashicorp.com/gpg | gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | tee /etc/apt/sources.list.d/hashicorp.list

# Install Nomad
cd /tmp
wget https://releases.hashicorp.com/nomad/1.7.0/nomad_1.7.0_linux_amd64.zip
unzip nomad_1.7.0_linux_amd64.zip
mv nomad /usr/local/bin/
chmod +x /usr/local/bin/nomad

# Install Consul
wget https://releases.hashicorp.com/consul/1.16.0/consul_1.16.0_linux_amd64.zip
unzip consul_1.16.0_linux_amd64.zip
mv consul /usr/local/bin/
chmod +x /usr/local/bin/consul

# Create nomad user
useradd --system --home /etc/nomad.d --shell /bin/false nomad

# Create directories
mkdir -p /etc/nomad.d
mkdir -p /opt/nomad/data
mkdir -p /var/log/nomad
chown -R nomad:nomad /etc/nomad.d
chown -R nomad:nomad /opt/nomad
chown -R nomad:nomad /var/log/nomad

# Get instance metadata
INSTANCE_ID=$(curl -s http://169.254.169.254/latest/meta-data/instance-id)
PRIVATE_IP=$(curl -s http://169.254.169.254/latest/meta-data/local-ipv4)
REGION=$(curl -s http://169.254.169.254/latest/meta-data/placement/region)

# Create Consul client configuration
cat > /etc/consul.d/consul.hcl << EOF
datacenter = "${var.environment}"
data_dir = "/opt/consul"
log_level = "INFO"
node_name = "$${INSTANCE_ID}"
server = false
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

# Create Nomad client configuration
cat > /etc/nomad.d/nomad.hcl << EOF
datacenter = "${var.environment}"
data_dir = "/opt/nomad/data"
log_level = "INFO"
name = "$${INSTANCE_ID}"
server {
  enabled = false
}
client {
  enabled = true
  servers = ["nomad-server.service.consul:4647"]
  node_class = "linux-amd64"
  meta {
    "instance-type" = "$$(curl -s http://169.254.169.254/latest/meta-data/instance-type)"
    "availability-zone" = "$$(curl -s http://169.254.169.254/latest/meta-data/placement/availability-zone)"
  }
}
consul {
  address = "127.0.0.1:8500"
  server_service_name = "nomad"
  client_service_name = "nomad-client"
  auto_advertise = true
  server_auto_join = true
  client_auto_join = true
}
vault {
  enabled = true
  address = "http://vault.service.consul:8200"
}
telemetry {
  prometheus_metrics = true
  disable_hostname = true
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

# Create systemd service for Nomad
cat > /etc/systemd/system/nomad.service << EOF
[Unit]
Description=Nomad
Documentation=https://www.nomadproject.io/
Requires=consul.service
After=consul.service

[Service]
Type=notify
User=nomad
Group=nomad
ExecStart=/usr/local/bin/nomad agent -config=/etc/nomad.d/
ExecReload=/bin/kill -HUP \$MAINPID
KillMode=process
Restart=on-failure
RestartSec=5
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
EOF

# Create consul user
useradd --system --home /etc/consul.d --shell /bin/false consul
mkdir -p /etc/consul.d
mkdir -p /opt/consul
chown -R consul:consul /etc/consul.d
chown -R consul:consul /opt/consul

# Enable and start services
systemctl daemon-reload
systemctl enable consul
systemctl enable nomad
systemctl start consul
systemctl start nomad

# Wait for services to start
sleep 30

# Configure log rotation
cat > /etc/logrotate.d/nomad << EOF
/var/log/nomad/*.log {
    daily
    missingok
    rotate 7
    compress
    delaycompress
    notifempty
    create 644 nomad nomad
    postrotate
        systemctl reload nomad > /dev/null 2>&1 || true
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
                        "file_path": "/var/log/nomad/*.log",
                        "log_group_name": "/aws/ec2/${var.project_name}-${var.environment}-nomad-client",
                        "log_stream_name": "nomad-client"
                    }
                ]
            }
        }
    },
    "metrics": {
        "namespace": "Nomad/Client",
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
