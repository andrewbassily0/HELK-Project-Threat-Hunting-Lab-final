# Task 3.2: Ingesting Network Traffic Data with Packetbeat

## Overview
This task focuses on deploying Packetbeat to capture and analyze network traffic data, providing real-time network monitoring capabilities to complement the Windows endpoint monitoring from Task 3.1.

## Objectives
- Install and configure Packetbeat on network monitoring points
- Capture HTTP, DNS, and other protocol traffic
- Forward network data to HELK for analysis
- Create real-time network activity dashboards
- Implement network-based threat detection

## Prerequisites
- Linux systems for Packetbeat deployment (Ubuntu 18.04+)
- Network access to monitor (mirrored ports or direct deployment)
- Sufficient privileges to capture network packets
- Network connectivity to HELK server (port 5044)

## Step 1: Packetbeat Installation

### Method 1: APT Repository Installation (Ubuntu/Debian)

```bash
# Add Elastic repository
wget -qO - https://artifacts.elastic.co/GPG-KEY-elasticsearch | sudo apt-key add -
echo "deb https://artifacts.elastic.co/packages/7.x/apt stable main" | sudo tee /etc/apt/sources.list.d/elastic-7.x.list

# Update package list
sudo apt update

# Install Packetbeat
sudo apt install packetbeat

# Enable and start service
sudo systemctl enable packetbeat
sudo systemctl start packetbeat
```

### Method 2: Manual Installation

```bash
# Download Packetbeat
cd /tmp
wget https://artifacts.elastic.co/downloads/beats/packetbeat/packetbeat-7.9.1-linux-x86_64.tar.gz

# Extract and install
tar xvf packetbeat-7.9.1-linux-x86_64.tar.gz
sudo mv packetbeat-7.9.1-linux-x86_64 /opt/packetbeat

# Create systemd service
sudo cp /opt/packetbeat/packetbeat.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable packetbeat
```

## Step 2: Packetbeat Configuration

### Main Configuration File

Create comprehensive Packetbeat configuration:

```yaml
# /etc/packetbeat/packetbeat.yml
# Packetbeat Configuration for Network Traffic Monitoring

#============================== Network Device ==============================

# Select the network interface to capture traffic from
packetbeat.interfaces.device: any

# Configure the maximum capture packet size
packetbeat.interfaces.snaplen: 1514

# Set the buffer size for packet capture
packetbeat.interfaces.buffer_size_mb: 100

# Configure promiscuous mode
packetbeat.interfaces.type: af_packet
packetbeat.interfaces.with_vlans: true

#================================== Flows ==================================

# Configure network flows
packetbeat.flows:
  timeout: 30s
  period: 10s

#========================== Transaction protocols ==========================

packetbeat.protocols:

# HTTP Configuration
- type: http
  ports: [80, 8080, 8000, 5000, 8002]
  hide_keywords: ["pass", "password", "passwd"]
  send_headers: ["User-Agent", "Cookie", "Set-Cookie"]
  send_all_headers: false
  split_cookie: true
  real_ip_header: "X-Forwarded-For"

# HTTPS Configuration  
- type: http
  ports: [443, 8443]
  hide_keywords: ["pass", "password", "passwd"]
  send_headers: ["User-Agent", "Cookie", "Set-Cookie"]

# DNS Configuration
- type: dns
  ports: [53]
  include_authorities: true
  include_additionals: true

# MySQL Configuration
- type: mysql
  ports: [3306]

# PostgreSQL Configuration
- type: pgsql
  ports: [5432]

# Redis Configuration
- type: redis
  ports: [6379]

# ICMP Configuration
- type: icmp
  enabled: true

# DHCP Configuration
- type: dhcp
  ports: [67, 68]

# TLS Configuration
- type: tls
  ports: [443, 993, 995, 5223, 8443, 8883, 9243]

# Cassandra Configuration
- type: cassandra
  ports: [9042]

#==================== Elasticsearch template setting ====================

setup.template.settings:
  index.number_of_shards: 1
  index.codec: best_compression

#================================ General =====================================

# Name of the shipper
name: "packetbeat-${HOSTNAME}"

# Tags to include in events
tags: ["packetbeat", "network", "traffic"]

# Additional fields
fields:
  logstash_codec: json
  env: production
  role: network_monitor

fields_under_root: false

#============================== Dashboards =====================================

# Disable dashboard loading (managed by HELK)
setup.dashboards.enabled: false

#============================== Kibana =====================================

# Kibana configuration (for template loading)
setup.kibana:
  host: "192.168.1.10:5601"

#================================ Outputs =====================================

# Logstash output configuration
output.logstash:
  hosts: ["192.168.1.10:5044"]
  
  # Load balancing
  loadbalance: true
  
  # Bulk settings
  bulk_max_size: 2048
  
  # SSL configuration (if needed)
  #ssl.enabled: true
  #ssl.certificate_authorities: ["/etc/packetbeat/ca.crt"]
  #ssl.verification_mode: certificate

#================================ Processors =====================================

processors:
- add_host_metadata:
    when.not.contains.tags: forwarded

- add_cloud_metadata: ~

- add_docker_metadata: ~

- add_kubernetes_metadata: ~

# Add network metadata
- add_fields:
    target: ''
    fields:
      agent.type: packetbeat
      network.direction: unknown

# GeoIP processor for external IPs
- add_locale:
    format: offset

# DNS name resolution
- dns:
    type: reverse
    action: append
    fields:
      source.ip: source.hostname
      destination.ip: destination.hostname

#================================ Logging =====================================

logging.level: info
logging.to_files: true
logging.files:
  path: /var/log/packetbeat
  name: packetbeat
  keepfiles: 7
  permissions: 0644

#================================ HTTP endpoint ==============================

http.enabled: true
http.host: localhost
http.port: 5067

#=============================== Monitoring ===============================

monitoring.enabled: true
monitoring.elasticsearch:
  hosts: ["http://192.168.1.10:9200"]
```

### Advanced Protocol Configuration

Create specific protocol configurations:

```yaml
# /etc/packetbeat/protocols.yml
# Advanced Protocol Configurations

# HTTP detailed configuration
packetbeat.protocols.http:
  ports: [80, 8080, 8000, 5000, 8002, 9200]
  
  # Decode HTTP body for POST requests
  send_request: true
  send_response: true
  
  # Include HTTP headers
  send_headers: ["User-Agent", "Referer", "X-Forwarded-For", "Authorization"]
  
  # Hide sensitive information
  hide_keywords: ["pass", "password", "passwd", "secret", "token"]
  
  # Redact authorization headers
  redact_authorization: true
  
  # Real IP detection
  real_ip_header: "X-Forwarded-For"

# DNS detailed configuration  
packetbeat.protocols.dns:
  ports: [53]
  
  # Include additional DNS sections
  include_authorities: true
  include_additionals: true
  
  # Send request and response
  send_request: true
  send_response: true

# TLS detailed configuration
packetbeat.protocols.tls:
  ports: [443, 993, 995, 5223, 8443, 8883, 9243]
  
  # Send TLS handshake details
  send_certificates: true
  
  # Include cipher information
  include_detailed_fields: true

# Custom application protocol
packetbeat.protocols.custom:
  ports: [9999]
  client_timeout: 15s
  send_request: true
  send_response: true
```

## Step 3: Network Interface Configuration

### Identify Network Interfaces

```bash
# List available network interfaces
ip link show

# Show interface statistics
ip -s link show

# Check if interface supports packet capture
sudo tcpdump -D
```

### Configure Interface for Monitoring

```bash
# For dedicated monitoring interface
sudo ip link set eth1 up
sudo ip link set eth1 promisc on

# For SPAN/mirror port configuration
sudo ethtool -K eth1 gro off
sudo ethtool -K eth1 lro off
```

### Network Tap Configuration

```bash
# Configure network tap interface
# /etc/netplan/01-netcfg.yaml
network:
  version: 2
  renderer: networkd
  ethernets:
    eth0:
      dhcp4: true
    eth1:
      # Monitor interface - no IP assignment
      dhcp4: false
      dhcp6: false

# Apply network configuration
sudo netplan apply
```

## Step 4: Deployment Strategies

### Strategy 1: Dedicated Network Monitoring Server

```bash
# Deploy on dedicated server with SPAN port access
# Best for comprehensive network monitoring

# Install on server connected to switch SPAN port
sudo packetbeat -e -c /etc/packetbeat/packetbeat.yml

# Monitor multiple network segments
# Configure separate Packetbeat instances per VLAN
```

### Strategy 2: Distributed Agent Deployment

```bash
# Deploy on critical servers and network segments
# Lightweight deployment for specific monitoring

# Deploy on web servers
sudo packetbeat -e -c /etc/packetbeat/web-server.yml

# Deploy on database servers  
sudo packetbeat -e -c /etc/packetbeat/db-server.yml
```

### Strategy 3: Container Deployment

```yaml
# docker-compose.yml for Packetbeat
version: '3.7'
services:
  packetbeat:
    image: docker.elastic.co/beats/packetbeat:7.9.1
    container_name: packetbeat
    user: root
    network_mode: host
    cap_add:
      - NET_ADMIN
      - NET_RAW
    volumes:
      - ./packetbeat.yml:/usr/share/packetbeat/packetbeat.yml:ro
      - /var/lib/docker/containers:/var/lib/docker/containers:ro
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - /sys/fs/cgroup:/hostfs/sys/fs/cgroup:ro
      - /proc:/hostfs/proc:ro
      - /:/hostfs:ro
    command: packetbeat -e -strict.perms=false
```

## Step 5: Testing and Verification

### Test Packetbeat Configuration

```bash
# Test configuration file
sudo packetbeat test config -c /etc/packetbeat/packetbeat.yml

# Test output connectivity
sudo packetbeat test output -c /etc/packetbeat/packetbeat.yml

# Test with verbose output
sudo packetbeat -e -v -c /etc/packetbeat/packetbeat.yml
```

### Generate Test Network Traffic

```bash
# Generate HTTP traffic
curl http://httpbin.org/get
curl -X POST http://httpbin.org/post -d '{"test": "data"}'

# Generate DNS queries
nslookup google.com
dig example.com

# Generate various protocol traffic
wget http://speedtest.tele2.net/1MB.zip
ssh user@test-server
mysql -h database-server -u user -p
```

### Verify Data in Kibana

1. **Access Kibana**: https://192.168.1.10:5601
2. **Create Index Pattern**:
   - Go to Management > Index Patterns
   - Create pattern: `packetbeat-*`
   - Select timestamp field: `@timestamp`

3. **View Network Data**:
   - Go to Discover
   - Select packetbeat-* index
   - Filter by `agent.type: packetbeat`

## Step 6: Custom Logstash Processing

### Logstash Configuration for Network Events

```ruby
# /opt/helk/logstash/pipeline/packetbeat.conf

filter {
  if [agent][type] == "packetbeat" {
    
    # Add network event category
    mutate {
      add_field => { "event_category" => "network" }
    }
    
    # Process HTTP events
    if [type] == "http" {
      mutate {
        add_field => { "protocol" => "http" }
      }
      
      # Categorize HTTP methods
      if [http][request][method] {
        if [http][request][method] in ["GET", "HEAD"] {
          mutate { add_field => { "http_action" => "read" } }
        } else if [http][request][method] in ["POST", "PUT", "PATCH"] {
          mutate { add_field => { "http_action" => "write" } }
        } else if [http][request][method] == "DELETE" {
          mutate { add_field => { "http_action" => "delete" } }
        }
      }
      
      # Detect suspicious HTTP activity
      if [http][request][url] {
        if [http][request][url] =~ /admin|login|wp-admin|phpmyadmin/ {
          mutate { add_field => { "suspicious_url" => "true" } }
        }
      }
    }
    
    # Process DNS events
    if [type] == "dns" {
      mutate {
        add_field => { "protocol" => "dns" }
      }
      
      # Categorize DNS queries
      if [dns][question][name] {
        if [dns][question][name] =~ /\.(exe|zip|rar|scr)$/ {
          mutate { add_field => { "suspicious_dns" => "true" } }
        }
      }
    }
    
    # Add GeoIP information for external IPs
    if [source][ip] {
      if [source][ip] !~ /^10\./ and [source][ip] !~ /^192\.168\./ and [source][ip] !~ /^172\.16\./ {
        geoip {
          source => "[source][ip]"
          target => "[source][geo]"
        }
      }
    }
    
    if [destination][ip] {
      if [destination][ip] !~ /^10\./ and [destination][ip] !~ /^192\.168\./ and [destination][ip] !~ /^172\.16\./ {
        geoip {
          source => "[destination][ip]"
          target => "[destination][geo]"
        }
      }
    }
    
    # Calculate flow direction
    if [source][ip] and [destination][ip] {
      if [source][ip] =~ /^(10\.|192\.168\.|172\.16\.)/ and [destination][ip] !~ /^(10\.|192\.168\.|172\.16\.)/ {
        mutate { add_field => { "flow_direction" => "outbound" } }
      } else if [source][ip] !~ /^(10\.|192\.168\.|172\.16\.)/ and [destination][ip] =~ /^(10\.|192\.168\.|172\.16\.)/ {
        mutate { add_field => { "flow_direction" => "inbound" } }
      } else {
        mutate { add_field => { "flow_direction" => "internal" } }
      }
    }
  }
}
```

## Step 7: Real-time Network Dashboard Creation

### Kibana Dashboard Configuration

Create JSON configuration for network monitoring dashboard:

```json
{
  "dashboard": {
    "id": "network-monitoring-dashboard",
    "title": "Real-time Network Activity Dashboard",
    "description": "Comprehensive network traffic monitoring and analysis",
    "panelsJSON": "[{\"version\":\"7.9.1\",\"gridData\":{\"x\":0,\"y\":0,\"w\":24,\"h\":15,\"i\":\"1\"},\"panelIndex\":\"1\",\"embeddableConfig\":{},\"panelRefName\":\"panel_1\"}]",
    "timeRestore": false,
    "timeTo": "now",
    "timeFrom": "now-15m",
    "version": 1
  }
}
```

### Key Dashboard Visualizations

1. **Network Traffic Volume**
   - Time series chart showing bytes transferred
   - Split by source/destination networks

2. **Protocol Distribution**
   - Pie chart showing traffic by protocol (HTTP, DNS, TLS, etc.)
   - Include packet counts and byte volumes

3. **Top Talkers**
   - Data table showing most active source IPs
   - Include destination information and traffic volume

4. **Geographic Traffic Map**
   - World map showing external connection destinations
   - Color-coded by traffic volume

5. **Suspicious Activity Alerts**
   - Table showing flagged suspicious network activity
   - Include threat indicators and recommended actions

## Step 8: Performance Optimization

### Optimize Packet Capture

```bash
# Increase capture buffer size
echo 'net.core.rmem_default = 134217728' >> /etc/sysctl.conf
echo 'net.core.rmem_max = 134217728' >> /etc/sysctl.conf
echo 'net.core.netdev_max_backlog = 300000' >> /etc/sysctl.conf

# Apply settings
sudo sysctl -p
```

### Monitor Packetbeat Performance

```bash
# Check Packetbeat statistics
curl -X GET "localhost:5067/stats"

# Monitor dropped packets
cat /proc/net/dev

# Check system resources
top -p $(pgrep packetbeat)
iostat -x 1
```

### Configure Log Rotation

```bash
# /etc/logrotate.d/packetbeat
/var/log/packetbeat/packetbeat {
  daily
  rotate 7
  compress
  delaycompress
  missingok
  notifempty
  postrotate
    systemctl reload packetbeat > /dev/null 2>&1 || true
  endscript
}
```

## Step 9: Security Considerations

### Secure Packet Capture

```bash
# Create dedicated user for Packetbeat
sudo useradd -r -s /bin/false packetbeat

# Set minimal required capabilities
sudo setcap cap_net_raw,cap_net_admin=eip /usr/bin/packetbeat

# Secure configuration files
sudo chown root:packetbeat /etc/packetbeat/packetbeat.yml
sudo chmod 640 /etc/packetbeat/packetbeat.yml
```

### Data Privacy

```yaml
# Add to packetbeat.yml for data privacy
processors:
- drop_fields:
    fields: ["http.request.body", "http.response.body"]
    when:
      contains:
        http.request.headers.content-type: "application/json"

- fingerprint:
    fields: ["source.ip", "destination.ip"]
    target_field: "network_hash"
    method: "SHA256"
```

## Troubleshooting Common Issues

### Issue 1: No Packets Captured

**Symptoms**: Packetbeat running but no network events in Kibana
**Solutions**:
```bash
# Check interface status
ip link show

# Verify packet capture permissions
sudo packetbeat -e -v -c /etc/packetbeat/packetbeat.yml

# Test with tcpdump
sudo tcpdump -i any -c 10
```

### Issue 2: High CPU Usage

**Symptoms**: Packetbeat consuming excessive CPU
**Solutions**:
- Reduce capture scope with BPF filters
- Increase buffer sizes
- Limit captured protocols
- Use sampling for high-traffic environments

### Issue 3: Missing Network Data

**Symptoms**: Some network traffic not captured
**Solutions**:
- Check network interface configuration
- Verify SPAN port setup
- Review protocol port configurations
- Check for packet drops

## Success Criteria

- ✅ Packetbeat installed and configured on network monitoring points
- ✅ HTTP, DNS, and TLS traffic captured and forwarded to HELK
- ✅ Network flow data visible in Kibana with proper indexing
- ✅ Real-time network activity dashboard created
- ✅ GeoIP enrichment for external connections
- ✅ Suspicious network activity detection rules implemented
- ✅ Performance optimizations applied
- ✅ Security best practices implemented

## Next Steps

After completing Task 3.2:
1. Proceed to Task 4.1: Create comprehensive security dashboards
2. Integrate network and endpoint data for correlation analysis
3. Begin attack simulations in Task 5 to test detection capabilities
4. Develop custom alerting rules for network-based threats 