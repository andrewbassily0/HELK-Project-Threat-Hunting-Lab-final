#!/bin/bash

#########################################
# HELK Automated Installation Script
# Task 2.1: Set up HELK
# Author: Cybersecurity Team
# Date: $(date)
#########################################

set -e  # Exit on any error

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging function
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

error() {
    echo -e "${RED}[ERROR $(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

warning() {
    echo -e "${YELLOW}[WARNING $(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

# Check if running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        error "This script should not be run as root"
        exit 1
    fi
}

# Check system requirements
check_requirements() {
    log "Checking system requirements..."
    
    # Check RAM
    total_ram=$(free -g | awk 'NR==2{printf "%.0f", $2}')
    if [ "$total_ram" -lt 8 ]; then
        error "Insufficient RAM. Required: 8GB, Available: ${total_ram}GB"
        exit 1
    fi
    log "RAM check passed: ${total_ram}GB available"
    
    # Check available disk space
    available_space=$(df -BG . | awk 'NR==2 {print $4}' | sed 's/G//')
    if [ "$available_space" -lt 50 ]; then
        error "Insufficient disk space. Required: 50GB, Available: ${available_space}GB"
        exit 1
    fi
    log "Disk space check passed: ${available_space}GB available"
    
    # Check CPU cores
    cpu_cores=$(nproc)
    if [ "$cpu_cores" -lt 4 ]; then
        warning "Recommended CPU cores: 4+, Available: ${cpu_cores}"
    fi
    log "CPU cores: ${cpu_cores}"
}

# Install Docker
install_docker() {
    log "Installing Docker..."
    
    if command -v docker &> /dev/null; then
        log "Docker already installed: $(docker --version)"
        return
    fi
    
    # Update package index
    sudo apt update
    
    # Install prerequisites
    sudo apt install -y \
        apt-transport-https \
        ca-certificates \
        curl \
        gnupg \
        lsb-release
    
    # Add Docker GPG key
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
    
    # Add Docker repository
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu \
      $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    
    # Install Docker Engine
    sudo apt update
    sudo apt install -y docker-ce docker-ce-cli containerd.io
    
    # Add user to docker group
    sudo usermod -aG docker $USER
    
    log "Docker installed successfully"
}

# Install Docker Compose
install_docker_compose() {
    log "Installing Docker Compose..."
    
    if command -v docker-compose &> /dev/null; then
        log "Docker Compose already installed: $(docker-compose --version)"
        return
    fi
    
    # Download and install Docker Compose
    sudo curl -L "https://github.com/docker/compose/releases/download/1.29.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
    
    log "Docker Compose installed successfully"
}

# Configure system settings
configure_system() {
    log "Configuring system settings..."
    
    # Increase virtual memory for Elasticsearch
    sudo sysctl -w vm.max_map_count=262144
    echo 'vm.max_map_count=262144' | sudo tee -a /etc/sysctl.conf > /dev/null
    
    # Configure firewall
    sudo ufw allow 5601/tcp  # Kibana
    sudo ufw allow 9200/tcp  # Elasticsearch
    sudo ufw allow 5044/tcp  # Logstash beats input
    sudo ufw allow 8080/tcp  # Logstash API
    
    log "System configuration completed"
}

# Clone and install HELK
install_helk() {
    log "Cloning HELK repository..."
    
    cd /opt
    sudo git clone https://github.com/Cyb3rWard0g/HELK.git
    sudo chown -R $USER:$USER /opt/HELK
    cd HELK
    
    # Make installation script executable
    chmod +x helk_install.sh
    
    log "Starting HELK installation..."
    
    # Run HELK installation with basic configuration
    echo -e "1\nhelk123\ny\n" | sudo ./helk_install.sh
    
    log "HELK installation completed"
}

# Verify installation
verify_installation() {
    log "Verifying HELK installation..."
    
    # Wait for services to start
    sleep 30
    
    # Check if containers are running
    if ! docker ps | grep -q "helk"; then
        error "HELK containers are not running"
        exit 1
    fi
    
    # Check Kibana accessibility
    if curl -k -s https://localhost:5601 | grep -q "Kibana"; then
        log "Kibana is accessible at https://localhost:5601"
    else
        warning "Kibana may not be fully ready yet. Please wait a few more minutes."
    fi
    
    # Check Elasticsearch
    if curl -s http://localhost:9200 | grep -q "elasticsearch"; then
        log "Elasticsearch is running at http://localhost:9200"
    else
        warning "Elasticsearch may not be fully ready yet."
    fi
    
    log "Installation verification completed"
}

# Create installation report
create_report() {
    log "Creating installation report..."
    
    report_file="/opt/HELK/installation_report.txt"
    
    cat > "$report_file" << EOF
HELK Installation Report
========================
Date: $(date)
User: $USER
Hostname: $(hostname)

System Information:
- OS: $(lsb_release -d | cut -f2)
- Kernel: $(uname -r)
- RAM: $(free -h | awk 'NR==2{print $2}')
- CPU Cores: $(nproc)
- Disk Space: $(df -h . | awk 'NR==2 {print $4}') available

Docker Information:
- Docker Version: $(docker --version)
- Docker Compose Version: $(docker-compose --version)

HELK Services:
$(docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}")

Access Information:
- Kibana: https://localhost:5601
- Elasticsearch: http://localhost:9200
- Default Username: helk
- Default Password: helk123

Next Steps:
1. Access Kibana at https://localhost:5601
2. Configure log ingestion sources
3. Create custom dashboards
4. Set up attack simulations

Installation completed successfully!
EOF

    log "Installation report created: $report_file"
}

# Main execution
main() {
    log "Starting HELK installation process..."
    
    check_root
    check_requirements
    install_docker
    install_docker_compose
    configure_system
    install_helk
    verify_installation
    create_report
    
    log "HELK installation completed successfully!"
    log "Access Kibana at: https://localhost:5601"
    log "Username: helk, Password: helk123"
}

# Execute main function
main "$@" 