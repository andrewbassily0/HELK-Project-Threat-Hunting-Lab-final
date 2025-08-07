# Network Configuration Guide

## Task 2.2: Network Configuration

### Overview
This document outlines the network architecture, connectivity requirements, firewall configurations, and security group settings for the HELK cybersecurity monitoring environment.

### Network Architecture

#### Core Components
1. **HELK Server** - Central monitoring platform
2. **Windows Endpoints** - Data sources with Winlogbeat and Sysmon
3. **Linux Endpoints** - Data sources with various beats
4. **Network Infrastructure** - Switches, routers, firewalls
5. **Internet Gateway** - External connectivity for updates and threat intelligence

#### Network Segments

##### Management Network (192.168.1.0/24)
- **Purpose**: Administrative access and management
- **HELK Server**: 192.168.1.10
- **Administrative Workstations**: 192.168.1.100-192.168.1.110
- **VLAN ID**: 10

##### Production Network (192.168.2.0/24)
- **Purpose**: Production endpoints being monitored
- **Windows Workstations**: 192.168.2.50-192.168.2.100
- **Windows Servers**: 192.168.2.10-192.168.2.20
- **VLAN ID**: 20

##### DMZ Network (192.168.3.0/24)
- **Purpose**: External-facing services
- **Web Servers**: 192.168.3.10-192.168.3.20
- **Mail Servers**: 192.168.3.30-192.168.3.40
- **VLAN ID**: 30

### Port Configuration

#### HELK Server Ports
```
Inbound Ports:
- 5601/tcp  - Kibana Web Interface
- 9200/tcp  - Elasticsearch API
- 5044/tcp  - Logstash Beats Input
- 8080/tcp  - Logstash API
- 22/tcp    - SSH Management

Outbound Ports:
- 80/tcp    - HTTP (Updates)
- 443/tcp   - HTTPS (Updates, Threat Intel)
- 53/tcp    - DNS Resolution
```

#### Endpoint Ports
```
Windows Endpoints:
- 5985/tcp  - WinRM (Management)
- 3389/tcp  - RDP (Management)
- 135/tcp   - RPC Endpoint Mapper
- 445/tcp   - SMB/CIFS

Linux Endpoints:
- 22/tcp    - SSH (Management)
- Various application-specific ports
```

### Firewall Configuration

#### Main Firewall Rules (pfSense/iptables)

##### Inbound Rules
```bash
# Allow Kibana access from management network
iptables -A INPUT -s 192.168.1.0/24 -p tcp --dport 5601 -j ACCEPT

# Allow beats data from all monitored networks
iptables -A INPUT -s 192.168.2.0/24 -p tcp --dport 5044 -j ACCEPT
iptables -A INPUT -s 192.168.3.0/24 -p tcp --dport 5044 -j ACCEPT

# Allow SSH from management network only
iptables -A INPUT -s 192.168.1.0/24 -p tcp --dport 22 -j ACCEPT

# Allow established and related connections
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# Allow loopback traffic
iptables -A INPUT -i lo -j ACCEPT

# Drop all other inbound traffic
iptables -A INPUT -j DROP
```

##### Outbound Rules
```bash
# Allow all outbound traffic (can be restricted as needed)
iptables -A OUTPUT -j ACCEPT

# Or specific outbound rules:
# Allow DNS
iptables -A OUTPUT -p tcp --dport 53 -j ACCEPT
iptables -A OUTPUT -p udp --dport 53 -j ACCEPT

# Allow HTTP/HTTPS for updates
iptables -A OUTPUT -p tcp --dport 80 -j ACCEPT
iptables -A OUTPUT -p tcp --dport 443 -j ACCEPT
```

#### UFW Configuration (Ubuntu)
```bash
# Reset UFW to defaults
sudo ufw --force reset

# Set default policies
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Allow SSH from management network
sudo ufw allow from 192.168.1.0/24 to any port 22

# Allow Kibana from management network
sudo ufw allow from 192.168.1.0/24 to any port 5601

# Allow Beats input from monitored networks
sudo ufw allow from 192.168.2.0/24 to any port 5044
sudo ufw allow from 192.168.3.0/24 to any port 5044

# Allow Elasticsearch API (internal only)
sudo ufw allow from 192.168.1.10 to any port 9200

# Enable firewall
sudo ufw enable
```

### Security Group Configuration (Cloud Deployments)

#### HELK Security Group
```json
{
  "GroupName": "HELK-SecurityGroup",
  "Description": "Security group for HELK server",
  "InboundRules": [
    {
      "Protocol": "TCP",
      "Port": 5601,
      "Source": "192.168.1.0/24",
      "Description": "Kibana Web Interface"
    },
    {
      "Protocol": "TCP",
      "Port": 5044,
      "Source": "192.168.2.0/24",
      "Description": "Logstash Beats Input - Production"
    },
    {
      "Protocol": "TCP",
      "Port": 5044,
      "Source": "192.168.3.0/24",
      "Description": "Logstash Beats Input - DMZ"
    },
    {
      "Protocol": "TCP",
      "Port": 22,
      "Source": "192.168.1.0/24",
      "Description": "SSH Management"
    }
  ],
  "OutboundRules": [
    {
      "Protocol": "All",
      "Port": "All",
      "Destination": "0.0.0.0/0",
      "Description": "All outbound traffic"
    }
  ]
}
```

#### Endpoint Security Group
```json
{
  "GroupName": "Endpoint-SecurityGroup",
  "Description": "Security group for monitored endpoints",
  "InboundRules": [
    {
      "Protocol": "TCP",
      "Port": 22,
      "Source": "192.168.1.0/24",
      "Description": "SSH Management"
    },
    {
      "Protocol": "TCP",
      "Port": 3389,
      "Source": "192.168.1.0/24",
      "Description": "RDP Management (Windows)"
    }
  ],
  "OutboundRules": [
    {
      "Protocol": "TCP",
      "Port": 5044,
      "Destination": "192.168.1.10/32",
      "Description": "Send logs to HELK"
    },
    {
      "Protocol": "TCP",
      "Port": 80,
      "Destination": "0.0.0.0/0",
      "Description": "HTTP Updates"
    },
    {
      "Protocol": "TCP",
      "Port": 443,
      "Destination": "0.0.0.0/0",
      "Description": "HTTPS Updates"
    }
  ]
}
```

### Network Monitoring Configuration

#### SPAN/Mirror Port Configuration
```
# Configure switch to mirror traffic to HELK server
interface GigabitEthernet0/1
 description "Mirror Port to HELK"
 monitor session 1 destination

monitor session 1 source interface GigabitEthernet0/2-24 both
monitor session 1 destination interface GigabitEthernet0/1
```

#### Network Segmentation
```
VLAN Configuration:
- VLAN 10: Management (192.168.1.0/24)
- VLAN 20: Production (192.168.2.0/24)  
- VLAN 30: DMZ (192.168.3.0/24)
- VLAN 99: Isolated/Quarantine (192.168.99.0/24)

Inter-VLAN Routing:
- Allow Management -> All VLANs (monitoring)
- Allow Production -> DMZ (business traffic)
- Block DMZ -> Production (security)
- Allow all -> Internet (via NAT)
```

### SSL/TLS Configuration

#### Certificate Management
```bash
# Generate self-signed certificate for Kibana
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /opt/helk/ssl/helk.key \
  -out /opt/helk/ssl/helk.crt \
  -subj "/C=US/ST=State/L=City/O=Organization/CN=helk.local"

# Set proper permissions
chmod 600 /opt/helk/ssl/helk.key
chmod 644 /opt/helk/ssl/helk.crt
```

#### Kibana SSL Configuration
```yaml
# kibana.yml
server.ssl.enabled: true
server.ssl.key: /opt/helk/ssl/helk.key
server.ssl.certificate: /opt/helk/ssl/helk.crt
elasticsearch.ssl.verificationMode: none
```

### Network Troubleshooting

#### Connectivity Tests
```bash
# Test Kibana connectivity
curl -k https://192.168.1.10:5601

# Test Elasticsearch
curl http://192.168.1.10:9200

# Test Logstash beats input
telnet 192.168.1.10 5044

# Test network path from endpoint
traceroute 192.168.1.10
```

#### Common Network Issues
1. **Firewall blocking connections**
   - Check iptables/ufw rules
   - Verify security group configurations
   - Test with nmap

2. **DNS resolution problems**
   - Verify /etc/hosts entries
   - Check DNS server configuration
   - Test with nslookup/dig

3. **SSL certificate issues**
   - Verify certificate validity
   - Check certificate permissions
   - Test with openssl s_client

### Monitoring Network Performance

#### Key Metrics to Monitor
- Network latency between endpoints and HELK
- Bandwidth utilization
- Packet loss rates
- Connection counts
- SSL handshake times

#### Network Performance Baseline
```
Expected Performance:
- Latency: < 10ms (LAN)
- Throughput: 100Mbps minimum
- Packet Loss: < 0.1%
- Concurrent Connections: 100+
```

### Security Considerations

#### Network Security Best Practices
1. **Principle of Least Privilege**
   - Minimal required ports open
   - Network segmentation enforced
   - Regular access reviews

2. **Defense in Depth**
   - Multiple firewall layers
   - IDS/IPS monitoring
   - Network access control

3. **Encryption in Transit**
   - SSL/TLS for all communications
   - VPN for remote access
   - Certificate management

### Backup and Disaster Recovery

#### Network Configuration Backup
```bash
# Backup firewall rules
iptables-save > /backup/iptables-rules.bak

# Backup UFW configuration
cp -r /etc/ufw /backup/ufw-config/

# Backup network configuration
cp /etc/netplan/*.yaml /backup/netplan/
```

#### Recovery Procedures
1. Restore firewall configurations
2. Reconfigure network interfaces
3. Verify connectivity to all endpoints
4. Test HELK functionality
5. Resume monitoring operations

### Documentation and Compliance

#### Network Documentation Requirements
- Network topology diagrams
- IP address assignments
- Firewall rule documentation
- Change management procedures
- Incident response procedures

This network configuration ensures secure, monitored, and properly segmented communication between all HELK components and monitored endpoints. 