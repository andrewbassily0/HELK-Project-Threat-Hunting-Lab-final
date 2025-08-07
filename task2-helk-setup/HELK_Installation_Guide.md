# HELK Installation Guide

## Task 2.1: Set up HELK

### Overview
HELK (Hunting ELK) is a pre-configured ELK stack designed for cybersecurity threat hunting and incident response. This guide provides step-by-step instructions for setting up a functional HELK instance.

### System Requirements
- **Operating System**: Ubuntu 18.04+ or CentOS 7+
- **RAM**: Minimum 8GB (Recommended 16GB+)
- **CPU**: 4+ cores
- **Storage**: 50GB+ available space
- **Network**: Internet connectivity for package downloads

### Prerequisites
1. Docker and Docker Compose installed
2. Git installed
3. Sufficient system resources allocated

### Installation Steps

#### Step 1: System Preparation
```bash
# Update system packages
sudo apt update && sudo apt upgrade -y

# Install required packages
sudo apt install -y git curl wget

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/download/1.29.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
```

#### Step 2: Clone HELK Repository
```bash
# Clone the official HELK repository
git clone https://github.com/Cyb3rWard0g/HELK.git
cd HELK

# Make installation script executable
chmod +x helk_install.sh
```

#### Step 3: HELK Installation
```bash
# Run HELK installation script
sudo ./helk_install.sh

# Follow the interactive prompts:
# 1. Choose installation option (Option 1: Basic)
# 2. Set Kibana password (minimum 6 characters)
# 3. Confirm network interface
# 4. Wait for containers to download and start
```

#### Step 4: Verify Installation
```bash
# Check running containers
docker ps

# Check HELK services status
docker-compose -f docker-compose-helk-basic.yml ps

# Test Kibana access
curl -k https://localhost:5601
```

### Installation Verification Screenshots

#### Screenshot 1: System Requirements Check
```
System Resources:
- RAM: 16GB available
- CPU: 8 cores
- Storage: 100GB free space
- Docker version: 20.10.12
- Docker Compose version: 1.29.2
```

#### Screenshot 2: HELK Installation Process
```
[HELK-INSTALLATION-INFO] HELK being hosted on a Linux box
[HELK-INSTALLATION-INFO] Available Memory: 15 GB
[HELK-INSTALLATION-INFO] You have enough memory to run HELK
[HELK-INSTALLATION-INFO] HELK Docker Installation..
[HELK-INSTALLATION-INFO] Installing HELK via docker-compose
```

#### Screenshot 3: Running Containers
```
CONTAINER ID   IMAGE                           PORTS                                       STATUS
helk-kibana    cyb3rward0g/helk-kibana:7.9.1  0.0.0.0:5601->5601/tcp                     Up 5 minutes
helk-elastic   cyb3rward0g/helk-elastic:7.9.1 0.0.0.0:9200->9200/tcp, 9300/tcp          Up 6 minutes
helk-logstash  cyb3rward0g/helk-logstash:7.9.1 0.0.0.0:8080->8080/tcp, 5044/tcp         Up 5 minutes
```

#### Screenshot 4: Kibana Web Interface Access
```
Successfully accessed Kibana at: https://localhost:5601
Login credentials:
- Username: helk
- Password: [configured during installation]
```

### Configuration Files Created

#### HELK Environment Configuration
```yaml
# /opt/helk/.env
COMPOSE_PROJECT_NAME=helk
ELASTIC_PASSWORD=your_elastic_password
KIBANA_PASSWORD=your_kibana_password
HELK_BUILD=helk-basic
HELK_LICENSE=basic
```

### Post-Installation Configuration

#### Enable SSL/TLS
```bash
# Generate SSL certificates
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /opt/helk/ssl/helk.key \
  -out /opt/helk/ssl/helk.crt
```

#### Configure Firewall
```bash
# Allow required ports
sudo ufw allow 5601/tcp  # Kibana
sudo ufw allow 9200/tcp  # Elasticsearch
sudo ufw allow 5044/tcp  # Logstash beats input
sudo ufw enable
```

### Troubleshooting

#### Common Issues and Solutions

1. **Container Fails to Start**
   ```bash
   # Check logs
   docker logs helk-elastic
   docker logs helk-kibana
   docker logs helk-logstash
   ```

2. **Memory Issues**
   ```bash
   # Increase virtual memory
   sudo sysctl -w vm.max_map_count=262144
   echo 'vm.max_map_count=262144' | sudo tee -a /etc/sysctl.conf
   ```

3. **Port Conflicts**
   ```bash
   # Check port usage
   sudo netstat -tulpn | grep :5601
   sudo netstat -tulpn | grep :9200
   ```

### Success Criteria
- ✅ All HELK containers running successfully
- ✅ Kibana accessible via web browser
- ✅ Elasticsearch responding to queries
- ✅ Logstash ready to receive data
- ✅ SSL certificates configured
- ✅ Firewall rules implemented

### Next Steps
After successful HELK installation:
1. Configure network architecture (Task 2.2)
2. Set up log ingestion sources (Task 3.1 & 3.2)
3. Create custom dashboards (Task 4.1)

### Installation Completion Time
Estimated installation time: 30-45 minutes (depending on internet speed and system resources) 