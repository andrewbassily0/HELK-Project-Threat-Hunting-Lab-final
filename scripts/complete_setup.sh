#!/bin/bash

#################################################################
# HELK Complete Setup Script
# Automated deployment for entire cybersecurity project
# Author: Cybersecurity Team
# Date: 2024
#################################################################

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Project directories
PROJECT_ROOT="/home/andrew/khamsat/project0"
CONFIGS_DIR="$PROJECT_ROOT/configs"
SCRIPTS_DIR="$PROJECT_ROOT/scripts"

# Configuration
HELK_IP="192.168.1.10"
DOMAIN_NAME="helk.local"

log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

error() {
    echo -e "${RED}[ERROR $(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

warning() {
    echo -e "${YELLOW}[WARNING $(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

info() {
    echo -e "${BLUE}[INFO $(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

# Check if running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        error "This script should not be run as root"
        exit 1
    fi
}

# Create project structure
create_project_structure() {
    log "Creating project directory structure..."
    
    mkdir -p "$PROJECT_ROOT"/{task2-helk-setup,task3-log-ingestion,task4-dashboards,task5-attack-simulation,task6-incident-analysis,task7-final-report,bonus-scenarios,configs,scripts,documentation,reports}
    
    log "Project structure created successfully"
}

# Install Docker and Docker Compose
install_docker() {
    log "Installing Docker and Docker Compose..."
    
    if command -v docker &> /dev/null; then
        log "Docker already installed: $(docker --version)"
    else
        curl -fsSL https://get.docker.com -o get-docker.sh
        sudo sh get-docker.sh
        sudo usermod -aG docker $USER
        rm get-docker.sh
        log "Docker installed successfully"
    fi
    
    if command -v docker-compose &> /dev/null; then
        log "Docker Compose already installed: $(docker-compose --version)"
    else
        sudo curl -L "https://github.com/docker/compose/releases/download/1.29.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
        sudo chmod +x /usr/local/bin/docker-compose
        log "Docker Compose installed successfully"
    fi
}

# Configure system settings
configure_system() {
    log "Configuring system settings..."
    
    # Virtual memory for Elasticsearch
    sudo sysctl -w vm.max_map_count=262144
    echo 'vm.max_map_count=262144' | sudo tee -a /etc/sysctl.conf > /dev/null
    
    # Firewall configuration
    sudo ufw allow 5601/tcp  # Kibana
    sudo ufw allow 9200/tcp  # Elasticsearch
    sudo ufw allow 5044/tcp  # Logstash beats input
    sudo ufw allow 8080/tcp  # Logstash API
    
    log "System configuration completed"
}

# Clone and setup HELK
setup_helk() {
    log "Setting up HELK..."
    
    if [ ! -d "/opt/HELK" ]; then
        cd /opt
        sudo git clone https://github.com/Cyb3rWard0g/HELK.git
        sudo chown -R $USER:$USER /opt/HELK
    fi
    
    cd /opt/HELK
    chmod +x helk_install.sh
    
    log "HELK repository cloned and configured"
}

# Deploy configuration files
deploy_configs() {
    log "Deploying configuration files..."
    
    # Copy Sysmon configuration
    if [ -f "$CONFIGS_DIR/sysmon-config.xml" ]; then
        sudo cp "$CONFIGS_DIR/sysmon-config.xml" /opt/HELK/
        log "Sysmon configuration deployed"
    fi
    
    # Copy beat configurations
    if [ -f "$CONFIGS_DIR/winlogbeat.yml" ]; then
        sudo mkdir -p /opt/helk/beats-configs/
        sudo cp "$CONFIGS_DIR/winlogbeat.yml" /opt/helk/beats-configs/
        log "Winlogbeat configuration deployed"
    fi
    
    if [ -f "$CONFIGS_DIR/packetbeat.yml" ]; then
        sudo cp "$CONFIGS_DIR/packetbeat.yml" /opt/helk/beats-configs/
        log "Packetbeat configuration deployed"
    fi
    
    log "Configuration files deployed successfully"
}

# Create SSL certificates
create_ssl_certificates() {
    log "Creating SSL certificates..."
    
    sudo mkdir -p /opt/helk/ssl
    
    sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout /opt/helk/ssl/helk.key \
        -out /opt/helk/ssl/helk.crt \
        -subj "/C=US/ST=Cyber/L=Security/O=HELK-Project/CN=$DOMAIN_NAME" \
        2>/dev/null
    
    sudo chmod 600 /opt/helk/ssl/helk.key
    sudo chmod 644 /opt/helk/ssl/helk.crt
    
    log "SSL certificates created successfully"
}

# Install monitoring tools
install_monitoring_tools() {
    log "Installing additional monitoring tools..."
    
    # Install htop for system monitoring
    sudo apt update
    sudo apt install -y htop curl wget jq net-tools
    
    # Install Hydra for penetration testing
    sudo apt install -y hydra
    
    log "Monitoring tools installed successfully"
}

# Create dashboard configurations
create_dashboards() {
    log "Creating dashboard configurations..."
    
    # Create dashboard export directory
    mkdir -p "$PROJECT_ROOT/task4-dashboards/exports"
    
    # Dashboard templates would be created here
    cat > "$PROJECT_ROOT/task4-dashboards/exports/security-overview.json" << 'EOF'
{
  "objects": [
    {
      "attributes": {
        "title": "HELK Security Overview Dashboard",
        "type": "dashboard",
        "description": "Main security monitoring dashboard for HELK implementation"
      }
    }
  ]
}
EOF
    
    log "Dashboard configurations created"
}

# Setup attack simulation tools
setup_attack_simulation() {
    log "Setting up attack simulation tools..."
    
    # Make attack scripts executable
    if [ -d "$PROJECT_ROOT/task5-attack-simulation" ]; then
        find "$PROJECT_ROOT/task5-attack-simulation" -name "*.sh" -exec chmod +x {} \;
        log "Attack simulation scripts made executable"
    fi
    
    # Create simulation logs directory
    mkdir -p "$PROJECT_ROOT/logs/simulations"
    
    log "Attack simulation tools configured"
}

# Generate documentation
generate_documentation() {
    log "Generating project documentation..."
    
    # Create installation report
    cat > "$PROJECT_ROOT/INSTALLATION_REPORT.txt" << EOF
HELK Installation Report
========================
Date: $(date)
User: $USER
Hostname: $(hostname)

System Information:
- OS: $(lsb_release -d 2>/dev/null | cut -f2 || echo "Unknown")
- Kernel: $(uname -r)
- RAM: $(free -h | awk 'NR==2{print $2}')
- CPU Cores: $(nproc)
- Disk Space: $(df -h . | awk 'NR==2 {print $4}') available

Docker Information:
- Docker Version: $(docker --version 2>/dev/null || echo "Not installed")
- Docker Compose Version: $(docker-compose --version 2>/dev/null || echo "Not installed")

HELK Configuration:
- HELK IP: $HELK_IP
- Domain Name: $DOMAIN_NAME
- SSL Certificates: Generated
- Configuration Files: Deployed

Access Information:
- Kibana: https://$HELK_IP:5601
- Elasticsearch: http://$HELK_IP:9200
- Default Username: helk
- Default Password: [Set during installation]

Project Structure:
$(tree "$PROJECT_ROOT" 2>/dev/null || find "$PROJECT_ROOT" -type d | head -20)

Installation completed successfully!
EOF
    
    log "Documentation generated successfully"
}

# Verify installation
verify_installation() {
    log "Verifying installation..."
    
    # Check if Docker is running
    if systemctl is-active --quiet docker; then
        log "✅ Docker service is running"
    else
        warning "⚠️ Docker service is not running"
    fi
    
    # Check if project structure exists
    if [ -d "$PROJECT_ROOT" ]; then
        log "✅ Project structure created"
    else
        error "❌ Project structure missing"
    fi
    
    # Check configuration files
    if [ -f "$CONFIGS_DIR/sysmon-config.xml" ] && [ -f "$CONFIGS_DIR/winlogbeat.yml" ] && [ -f "$CONFIGS_DIR/packetbeat.yml" ]; then
        log "✅ Configuration files present"
    else
        warning "⚠️ Some configuration files missing"
    fi
    
    # Check SSL certificates
    if [ -f "/opt/helk/ssl/helk.crt" ] && [ -f "/opt/helk/ssl/helk.key" ]; then
        log "✅ SSL certificates created"
    else
        warning "⚠️ SSL certificates missing"
    fi
    
    log "Installation verification completed"
}

# Print next steps
print_next_steps() {
    info "==================================================================="
    info "HELK Cybersecurity Project Setup Complete!"
    info "==================================================================="
    echo ""
    info "Next Steps:"
    echo "1. Start HELK services:"
    echo "   cd /opt/HELK"
    echo "   sudo ./helk_install.sh"
    echo ""
    echo "2. Access Kibana:"
    echo "   https://$HELK_IP:5601"
    echo ""
    echo "3. Configure Windows endpoints:"
    echo "   - Install Sysmon with: $CONFIGS_DIR/sysmon-config.xml"
    echo "   - Install Winlogbeat with: $CONFIGS_DIR/winlogbeat.yml"
    echo ""
    echo "4. Configure network monitoring:"
    echo "   - Deploy Packetbeat with: $CONFIGS_DIR/packetbeat.yml"
    echo ""
    echo "5. Import dashboards:"
    echo "   - Use files in: $PROJECT_ROOT/task4-dashboards/"
    echo ""
    echo "6. Run attack simulations:"
    echo "   - Scripts available in: $PROJECT_ROOT/task5-attack-simulation/"
    echo ""
    echo "7. View documentation:"
    echo "   - Main report: $PROJECT_ROOT/task7-final-report/"
    echo "   - Installation report: $PROJECT_ROOT/INSTALLATION_REPORT.txt"
    echo ""
    info "==================================================================="
}

# Main execution
main() {
    log "Starting HELK Cybersecurity Project Setup..."
    
    check_root
    create_project_structure
    install_docker
    configure_system
    setup_helk
    deploy_configs
    create_ssl_certificates
    install_monitoring_tools
    create_dashboards
    setup_attack_simulation
    generate_documentation
    verify_installation
    print_next_steps
    
    log "HELK setup completed successfully!"
}

# Execute main function
main "$@" 