# Task 3.1: Install and Configure Winlogbeat and Sysmon

## Overview
This task focuses on setting up Windows endpoint logging by installing and configuring Sysmon for advanced system monitoring and Winlogbeat for log forwarding to HELK. This creates a comprehensive Windows endpoint monitoring solution.

## Objectives
- Install and configure Sysmon on Windows endpoints
- Install and configure Winlogbeat to forward logs to HELK
- Verify data flow from Windows endpoints to Kibana
- Create custom log parsing rules

## Prerequisites
- Windows endpoints (Windows 10/Windows Server 2016+)
- Administrative privileges on Windows systems
- Network connectivity to HELK server (port 5044)
- PowerShell execution policy allowing scripts

## Step 1: Sysmon Installation and Configuration

### Sysmon Overview
Sysmon (System Monitor) is a Windows system service that logs system activity including:
- Process creation and termination
- Network connections
- File creation and modification
- Registry changes
- Image/DLL loads

### Download and Install Sysmon

#### PowerShell Installation Script
```powershell
# Download Sysmon from Microsoft Sysinternals
$sysmonUrl = "https://download.sysinternals.com/files/Sysmon.zip"
$downloadPath = "$env:TEMP\Sysmon.zip"
$extractPath = "$env:TEMP\Sysmon"

# Download Sysmon
Invoke-WebRequest -Uri $sysmonUrl -OutFile $downloadPath

# Extract Sysmon
Expand-Archive -Path $downloadPath -DestinationPath $extractPath -Force

# Install Sysmon with configuration
cd $extractPath
.\Sysmon64.exe -accepteula -i sysmon-config.xml
```

### Sysmon Configuration File

Create comprehensive Sysmon configuration file:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!-- Sysmon Configuration File -->
<!-- Version: 14.0 -->
<!-- Date: 2024 -->

<Sysmon schemaversion="4.82">
  <EventFiltering>
    
    <!-- Event ID 1: Process Creation -->
    <ProcessCreate onmatch="exclude">
      <!-- Exclude common Windows processes to reduce noise -->
      <Image condition="end with">svchost.exe</Image>
      <Image condition="end with">audiodg.exe</Image>
      <Image condition="end with">dwm.exe</Image>
      <Image condition="end with">winlogon.exe</Image>
      <Image condition="end with">csrss.exe</Image>
    </ProcessCreate>

    <!-- Event ID 2: File Creation Time Changed -->
    <FileCreateTime onmatch="include">
      <TargetFilename condition="end with">.exe</TargetFilename>
      <TargetFilename condition="end with">.dll</TargetFilename>
      <TargetFilename condition="end with">.sys</TargetFilename>
      <TargetFilename condition="end with">.scr</TargetFilename>
      <TargetFilename condition="end with">.bat</TargetFilename>
      <TargetFilename condition="end with">.cmd</TargetFilename>
      <TargetFilename condition="end with">.ps1</TargetFilename>
      <TargetFilename condition="end with">.vbs</TargetFilename>
    </FileCreateTime>

    <!-- Event ID 3: Network Connection -->
    <NetworkConnect onmatch="exclude">
      <!-- Exclude local network traffic -->
      <DestinationIp condition="begin with">192.168.</DestinationIp>
      <DestinationIp condition="begin with">10.</DestinationIp>
      <DestinationIp condition="begin with">172.16.</DestinationIp>
      <DestinationIp condition="is">127.0.0.1</DestinationIp>
      <!-- Include suspicious ports -->
    </NetworkConnect>

    <!-- Event ID 7: Image/DLL Load -->
    <ImageLoad onmatch="include">
      <ImageLoaded condition="end with">.dll</ImageLoaded>
      <ImageLoaded condition="contains">temp</ImageLoaded>
      <ImageLoaded condition="contains">suspicious</ImageLoaded>
    </ImageLoad>

    <!-- Event ID 8: CreateRemoteThread -->
    <CreateRemoteThread onmatch="include" />

    <!-- Event ID 9: RawAccessRead -->
    <RawAccessRead onmatch="include">
      <Device condition="end with">PhysicalDrive</Device>
    </RawAccessRead>

    <!-- Event ID 10: Process Access -->
    <ProcessAccess onmatch="exclude">
      <SourceImage condition="end with">svchost.exe</SourceImage>
      <SourceImage condition="end with">audiodg.exe</SourceImage>
    </ProcessAccess>

    <!-- Event ID 11: File Create -->
    <FileCreate onmatch="include">
      <TargetFilename condition="end with">.exe</TargetFilename>
      <TargetFilename condition="end with">.dll</TargetFilename>
      <TargetFilename condition="end with">.bat</TargetFilename>
      <TargetFilename condition="end with">.cmd</TargetFilename>
      <TargetFilename condition="end with">.ps1</TargetFilename>
      <TargetFilename condition="end with">.vbs</TargetFilename>
      <TargetFilename condition="contains">temp</TargetFilename>
      <TargetFilename condition="contains">downloads</TargetFilename>
    </FileCreate>

    <!-- Event ID 12,13,14: Registry Events -->
    <RegistryEvent onmatch="include">
      <TargetObject condition="contains">CurrentVersion\Run</TargetObject>
      <TargetObject condition="contains">CurrentVersion\RunOnce</TargetObject>
      <TargetObject condition="contains">CurrentVersion\RunServices</TargetObject>
      <TargetObject condition="contains">CurrentVersion\RunServicesOnce</TargetObject>
      <TargetObject condition="contains">Microsoft\Windows\CurrentVersion\Policies</TargetObject>
    </RegistryEvent>

    <!-- Event ID 15: FileCreateStreamHash -->
    <FileCreateStreamHash onmatch="include">
      <TargetFilename condition="end with">.exe</TargetFilename>
      <TargetFilename condition="end with">.dll</TargetFilename>
      <TargetFilename condition="end with">.bat</TargetFilename>
      <TargetFilename condition="end with">.cmd</TargetFilename>
      <TargetFilename condition="end with">.ps1</TargetFilename>
    </FileCreateStreamHash>

    <!-- Event ID 17,18: Pipe Events -->
    <PipeEvent onmatch="include">
      <PipeName condition="contains">suspicious</PipeName>
    </PipeEvent>

    <!-- Event ID 19,20,21: WMI Events -->
    <WmiEvent onmatch="include" />

    <!-- Event ID 22: DNS Query -->
    <DnsQuery onmatch="exclude">
      <QueryName condition="end with">microsoft.com</QueryName>
      <QueryName condition="end with">windows.com</QueryName>
      <QueryName condition="end with">windowsupdate.com</QueryName>
    </DnsQuery>

    <!-- Event ID 23: File Delete -->
    <FileDelete onmatch="include">
      <TargetFilename condition="end with">.exe</TargetFilename>
      <TargetFilename condition="end with">.dll</TargetFilename>
      <TargetFilename condition="end with">.bat</TargetFilename>
      <TargetFilename condition="end with">.cmd</TargetFilename>
      <TargetFilename condition="end with">.ps1</TargetFilename>
    </FileDelete>

  </EventFiltering>
</Sysmon>
```

### Verify Sysmon Installation

```powershell
# Check if Sysmon service is running
Get-Service -Name Sysmon64

# Check Sysmon event logs
Get-WinEvent -LogName "Microsoft-Windows-Sysmon/Operational" -MaxEvents 10

# View Sysmon configuration
.\Sysmon64.exe -c
```

## Step 2: Winlogbeat Installation and Configuration

### Download and Install Winlogbeat

```powershell
# Download Winlogbeat
$winlogbeatUrl = "https://artifacts.elastic.co/downloads/beats/winlogbeat/winlogbeat-7.9.1-windows-x86_64.zip"
$downloadPath = "$env:TEMP\winlogbeat.zip"
$installPath = "C:\Program Files\Winlogbeat"

# Download Winlogbeat
Invoke-WebRequest -Uri $winlogbeatUrl -OutFile $downloadPath

# Extract to installation directory
New-Item -Path $installPath -ItemType Directory -Force
Expand-Archive -Path $downloadPath -DestinationPath $installPath -Force

# Install as Windows service
cd $installPath
.\install-service-winlogbeat.ps1
```

### Winlogbeat Configuration

Create comprehensive Winlogbeat configuration file:

```yaml
# winlogbeat.yml
# Winlogbeat Configuration for HELK Integration

#======================== Winlogbeat Configuration ===========================

# Configure which event logs to read from
winlogbeat.event_logs:
  - name: Application
    level: critical, error, warning
    ignore_older: 72h
    
  - name: System
    level: critical, error, warning
    ignore_older: 72h
    
  - name: Security
    level: critical, error, warning, information
    ignore_older: 72h
    event_id: 4624, 4625, 4648, 4656, 4672, 4768, 4769, 4771, 4776, 4778, 4779
    
  - name: Microsoft-Windows-Sysmon/Operational
    level: critical, error, warning, information
    ignore_older: 72h
    
  - name: Windows PowerShell
    level: critical, error, warning, information
    ignore_older: 72h
    event_id: 400, 403, 600, 800
    
  - name: Microsoft-Windows-PowerShell/Operational
    level: critical, error, warning, information
    ignore_older: 72h
    event_id: 4103, 4104, 4105, 4106
    
  - name: Microsoft-Windows-DNS-Client/Operational
    level: critical, error, warning, information
    ignore_older: 72h

#======================== General Configuration ==========================

# Name of the shipper that publishes the network data
name: ${COMPUTERNAME}

# Array of tags to include in the shipped data
tags: ["windows", "endpoint", "production"]

# Optional fields that you can specify to add additional information
fields:
  logstash_codec: json
  env: production
  role: endpoint

#======================== Output Configuration =========================

# Configure Logstash output (HELK)
output.logstash:
  hosts: ["192.168.1.10:5044"]
  
  # Enable SSL/TLS encryption (if configured)
  #ssl.enabled: true
  #ssl.certificate_authorities: ["C:\\Program Files\\Winlogbeat\\ca.crt"]
  #ssl.verification_mode: certificate

#======================== Processors Configuration ===================

processors:
  - add_host_metadata:
      when.not.contains.tags: forwarded
      
  - add_cloud_metadata: ~
  
  - add_docker_metadata: ~
  
  - add_kubernetes_metadata: ~
  
  # Add computer name to events
  - add_fields:
      target: ''
      fields:
        host.hostname: ${COMPUTERNAME}
        agent.type: winlogbeat

  # Decode PowerShell script content
  - script:
      lang: javascript
      id: powershell_decode
      source: >
        function process(event) {
          var message = event.Get("message");
          if (message && message.includes("CommandInvocation")) {
            // Process PowerShell command invocation
            event.Put("powershell.decoded", true);
          }
        }

#======================== Logging Configuration ======================

logging.level: info
logging.to_files: true
logging.files:
  path: C:\ProgramData\winlogbeat\Logs
  name: winlogbeat
  keepfiles: 7
  permissions: 0644

#======================== HTTP Endpoint ============================

http.enabled: true
http.host: localhost
http.port: 5066

#======================== Monitoring Configuration =================

monitoring.enabled: true
monitoring.elasticsearch:
  hosts: ["http://192.168.1.10:9200"]
```

### Install and Start Winlogbeat Service

```powershell
# Navigate to Winlogbeat directory
cd "C:\Program Files\Winlogbeat"

# Test configuration
.\winlogbeat.exe test config -c .\winlogbeat.yml

# Test output connectivity
.\winlogbeat.exe test output -c .\winlogbeat.yml

# Install as Windows service
.\winlogbeat.exe --environment=windows_service --path.home="C:\Program Files\Winlogbeat" --path.config="C:\Program Files\Winlogbeat" --path.data="C:\ProgramData\winlogbeat" --path.logs="C:\ProgramData\winlogbeat\logs" -c .\winlogbeat.yml install

# Start the service
Start-Service winlogbeat

# Check service status
Get-Service winlogbeat
```

## Step 3: Verification and Testing

### Verify Sysmon Events

```powershell
# Generate test events
Start-Process notepad.exe
Stop-Process -Name notepad -Force

# Check Sysmon events
Get-WinEvent -LogName "Microsoft-Windows-Sysmon/Operational" -MaxEvents 5 | Format-List
```

### Verify Winlogbeat Connectivity

```powershell
# Check Winlogbeat logs
Get-Content "C:\ProgramData\winlogbeat\logs\winlogbeat" -Tail 10

# Test network connectivity to HELK
Test-NetConnection -ComputerName 192.168.1.10 -Port 5044

# Check Winlogbeat status
Get-Service winlogbeat
```

### Verify Data in Kibana

1. **Access Kibana**: https://192.168.1.10:5601
2. **Create Index Pattern**: 
   - Go to Management > Index Patterns
   - Create pattern: `winlogbeat-*`
   - Select timestamp field: `@timestamp`

3. **View Incoming Data**:
   - Go to Discover
   - Select winlogbeat-* index
   - Filter by `agent.type: winlogbeat`

## Step 4: Custom Log Parsing and Enrichment

### Logstash Configuration for Windows Events

Create custom Logstash filter for Windows events:

```ruby
# /opt/helk/logstash/pipeline/winlogbeat.conf

filter {
  if [agent][type] == "winlogbeat" {
    
    # Parse Windows Event Log fields
    if [winlog][event_id] {
      mutate {
        add_field => { "event_category" => "windows" }
      }
      
      # Parse Security Events
      if [winlog][event_id] == 4624 {
        mutate {
          add_field => { "event_type" => "logon_success" }
        }
      }
      
      if [winlog][event_id] == 4625 {
        mutate {
          add_field => { "event_type" => "logon_failure" }
        }
      }
      
      # Parse Sysmon Events
      if [winlog][provider_name] == "Microsoft-Windows-Sysmon" {
        mutate {
          add_field => { "event_category" => "sysmon" }
        }
        
        if [winlog][event_id] == 1 {
          mutate {
            add_field => { "sysmon_event" => "process_creation" }
          }
        }
        
        if [winlog][event_id] == 3 {
          mutate {
            add_field => { "sysmon_event" => "network_connection" }
          }
        }
        
        if [winlog][event_id] == 11 {
          mutate {
            add_field => { "sysmon_event" => "file_creation" }
          }
        }
      }
    }
    
    # Add GeoIP for network connections
    if [winlog][event_data][DestinationIp] {
      geoip {
        source => "[winlog][event_data][DestinationIp]"
        target => "geoip"
      }
    }
    
    # Parse PowerShell events
    if [winlog][provider_name] == "Microsoft-Windows-PowerShell" {
      mutate {
        add_field => { "event_category" => "powershell" }
      }
    }
  }
}
```

## Step 5: Monitoring and Maintenance

### Performance Monitoring

```powershell
# Monitor Winlogbeat performance
Get-Counter "\Process(winlogbeat)\% Processor Time"
Get-Counter "\Process(winlogbeat)\Working Set"

# Monitor event log sizes
Get-WinEvent -ListLog * | Where-Object {$_.LogName -match "Security|System|Application|Sysmon"} | Select-Object LogName, FileSize, RecordCount
```

### Maintenance Tasks

```powershell
# Rotate Winlogbeat logs
# (Configured automatically in winlogbeat.yml)

# Update Sysmon configuration
.\Sysmon64.exe -c new-sysmon-config.xml

# Restart services if needed
Restart-Service winlogbeat
Restart-Service Sysmon64
```

## Troubleshooting Common Issues

### Issue 1: Winlogbeat Not Sending Data

**Symptoms**: No data appearing in Kibana
**Solutions**:
```powershell
# Check service status
Get-Service winlogbeat

# Check configuration
.\winlogbeat.exe test config

# Check connectivity
Test-NetConnection -ComputerName 192.168.1.10 -Port 5044

# Check logs
Get-Content "C:\ProgramData\winlogbeat\logs\winlogbeat" -Tail 20
```

### Issue 2: High CPU Usage

**Symptoms**: High CPU usage from Sysmon or Winlogbeat
**Solutions**:
- Tune Sysmon configuration to reduce noise
- Adjust Winlogbeat batch size and flush interval
- Exclude unnecessary event IDs

### Issue 3: Missing Events

**Symptoms**: Expected events not appearing
**Solutions**:
- Verify event log permissions
- Check Windows Event Log service
- Review Sysmon configuration filters

## Success Criteria

- ✅ Sysmon installed and configured on Windows endpoints
- ✅ Winlogbeat installed and forwarding logs to HELK
- ✅ Windows Security, System, and Application logs visible in Kibana
- ✅ Sysmon events (process creation, network connections, file operations) visible in Kibana
- ✅ PowerShell execution logs captured and forwarded
- ✅ Custom log parsing rules applied
- ✅ GeoIP enrichment for network connections
- ✅ Performance monitoring implemented

## Next Steps

After completing Task 3.1:
1. Proceed to Task 3.2: Configure Packetbeat for network traffic monitoring
2. Create custom dashboards in Task 4.1
3. Begin attack simulations in Task 5 