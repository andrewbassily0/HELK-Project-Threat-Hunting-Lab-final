# Task 4.1: Create a Security Dashboard

## Overview
This task focuses on creating comprehensive security dashboards in Kibana that provide real-time visibility into the organization's security posture. The dashboards will visualize data from Winlogbeat, Sysmon, and Packetbeat to provide actionable security insights.

## Dashboard Objectives
- **Real-time Security Monitoring**: Live view of security events across all monitored systems
- **Threat Detection**: Visual indicators of potential security threats
- **Network Analysis**: Comprehensive network traffic analysis and anomaly detection
- **Endpoint Monitoring**: Windows endpoint activity and process monitoring
- **Compliance Reporting**: Support regulatory compliance requirements

## Dashboard Components

### 1. Executive Security Overview Dashboard

#### Purpose
High-level security metrics for management and security teams.

#### Key Visualizations

##### Security Event Timeline
```json
{
  "visualization": {
    "title": "Security Events Timeline",
    "type": "line",
    "description": "Time series view of security events over the last 24 hours",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-24h"}}},
          {"terms": {"event.category": ["security", "network", "process"]}}
        ]
      }
    },
    "aggregations": {
      "timeline": {
        "date_histogram": {
          "field": "@timestamp",
          "interval": "1h"
        },
        "aggs": {
          "event_types": {
            "terms": {
              "field": "event.category"
            }
          }
        }
      }
    }
  }
}
```

##### Threat Level Indicator
```json
{
  "visualization": {
    "title": "Current Threat Level",
    "type": "metric",
    "description": "Current organizational threat level based on active alerts",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-1h"}}},
          {"exists": {"field": "threat.indicator"}}
        ]
      }
    },
    "aggregations": {
      "threat_score": {
        "avg": {
          "field": "threat.score"
        }
      }
    }
  }
}
```

##### Geographic Attack Sources
```json
{
  "visualization": {
    "title": "Attack Sources by Geography",
    "type": "maps",
    "description": "World map showing geographic distribution of external attack sources",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-24h"}}},
          {"term": {"flow_direction": "inbound"}},
          {"exists": {"field": "source.geo.location"}}
        ]
      }
    },
    "aggregations": {
      "countries": {
        "terms": {
          "field": "source.geo.country_name",
          "size": 20
        },
        "aggs": {
          "coordinates": {
            "geo_centroid": {
              "field": "source.geo.location"
            }
          }
        }
      }
    }
  }
}
```

##### Top Security Alerts
```json
{
  "visualization": {
    "title": "Top Security Alerts",
    "type": "data_table",
    "description": "Most frequent security alerts in the last 24 hours",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-24h"}}},
          {"term": {"event.type": "alert"}}
        ]
      }
    },
    "aggregations": {
      "alerts": {
        "terms": {
          "field": "rule.name",
          "size": 10
        },
        "aggs": {
          "severity": {
            "terms": {
              "field": "event.severity"
            }
          }
        }
      }
    }
  }
}
```

### 2. Network Security Dashboard

#### Purpose
Detailed network traffic analysis and threat detection.

#### Key Visualizations

##### Network Traffic Volume
```json
{
  "visualization": {
    "title": "Network Traffic Volume",
    "type": "area",
    "description": "Network traffic volume over time by protocol",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-4h"}}},
          {"term": {"agent.type": "packetbeat"}}
        ]
      }
    },
    "aggregations": {
      "timeline": {
        "date_histogram": {
          "field": "@timestamp",
          "interval": "5m"
        },
        "aggs": {
          "protocols": {
            "terms": {
              "field": "network.protocol"
            },
            "aggs": {
              "bytes": {
                "sum": {
                  "field": "network.bytes"
                }
              }
            }
          }
        }
      }
    }
  }
}
```

##### Suspicious Network Connections
```json
{
  "visualization": {
    "title": "Suspicious Network Connections",
    "type": "data_table",
    "description": "Network connections flagged as suspicious",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-1h"}}},
          {"term": {"suspicious_network": "true"}}
        ]
      }
    },
    "aggregations": {
      "connections": {
        "terms": {
          "field": "destination.ip",
          "size": 20
        },
        "aggs": {
          "source_count": {
            "cardinality": {
              "field": "source.ip"
            }
          },
          "ports": {
            "terms": {
              "field": "destination.port"
            }
          }
        }
      }
    }
  }
}
```

##### DNS Query Analysis
```json
{
  "visualization": {
    "title": "DNS Query Analysis",
    "type": "pie",
    "description": "DNS query distribution and suspicious domains",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-1h"}}},
          {"term": {"type": "dns"}}
        ]
      }
    },
    "aggregations": {
      "domains": {
        "terms": {
          "field": "dns.question.name",
          "size": 15
        },
        "aggs": {
          "suspicious": {
            "filter": {
              "term": {
                "suspicious_dns": "true"
              }
            }
          }
        }
      }
    }
  }
}
```

### 3. Endpoint Security Dashboard

#### Purpose
Windows endpoint monitoring and process analysis.

#### Key Visualizations

##### Process Creation Timeline
```json
{
  "visualization": {
    "title": "Process Creation Timeline",
    "type": "histogram",
    "description": "Process creation events from Sysmon",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-2h"}}},
          {"term": {"winlog.event_id": 1}}
        ]
      }
    },
    "aggregations": {
      "timeline": {
        "date_histogram": {
          "field": "@timestamp",
          "interval": "10m"
        },
        "aggs": {
          "processes": {
            "terms": {
              "field": "winlog.event_data.Image"
            }
          }
        }
      }
    }
  }
}
```

##### PowerShell Execution Analysis
```json
{
  "visualization": {
    "title": "PowerShell Execution Analysis",
    "type": "data_table",
    "description": "PowerShell command execution monitoring",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-1h"}}},
          {"term": {"winlog.provider_name": "Microsoft-Windows-PowerShell"}}
        ]
      }
    },
    "aggregations": {
      "commands": {
        "terms": {
          "field": "winlog.event_data.ScriptBlockText",
          "size": 10
        },
        "aggs": {
          "hosts": {
            "cardinality": {
              "field": "host.name"
            }
          }
        }
      }
    }
  }
}
```

##### File System Activity
```json
{
  "visualization": {
    "title": "File System Activity",
    "type": "heatmap",
    "description": "File creation and modification activity heatmap",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-4h"}}},
          {"terms": {"winlog.event_id": [11, 2]}}
        ]
      }
    },
    "aggregations": {
      "timeline": {
        "date_histogram": {
          "field": "@timestamp",
          "interval": "30m"
        },
        "aggs": {
          "file_types": {
            "terms": {
              "script": {
                "source": "if (doc['winlog.event_data.TargetFilename'].size() > 0) { def filename = doc['winlog.event_data.TargetFilename'].value; def lastDot = filename.lastIndexOf('.'); return lastDot > 0 ? filename.substring(lastDot) : 'no_extension'; } return 'unknown';"
              }
            }
          }
        }
      }
    }
  }
}
```

##### Authentication Events
```json
{
  "visualization": {
    "title": "Authentication Events",
    "type": "donut",
    "description": "Successful and failed authentication attempts",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-2h"}}},
          {"terms": {"winlog.event_id": [4624, 4625]}}
        ]
      }
    },
    "aggregations": {
      "auth_status": {
        "terms": {
          "script": {
            "source": "if (doc['winlog.event_id'].value == 4624) { return 'Success'; } else if (doc['winlog.event_id'].value == 4625) { return 'Failed'; } return 'Unknown';"
          }
        },
        "aggs": {
          "users": {
            "cardinality": {
              "field": "winlog.event_data.TargetUserName"
            }
          }
        }
      }
    }
  }
}
```

### 4. Incident Response Dashboard

#### Purpose
Real-time incident detection and response coordination.

#### Key Visualizations

##### Active Incidents
```json
{
  "visualization": {
    "title": "Active Security Incidents",
    "type": "data_table",
    "description": "Currently active security incidents requiring attention",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-24h"}}},
          {"term": {"incident.status": "active"}}
        ]
      }
    },
    "aggregations": {
      "incidents": {
        "terms": {
          "field": "incident.id",
          "size": 20
        },
        "aggs": {
          "severity": {
            "max": {
              "field": "incident.severity"
            }
          },
          "last_update": {
            "max": {
              "field": "@timestamp"
            }
          }
        }
      }
    }
  }
}
```

##### MITRE ATT&CK Techniques
```json
{
  "visualization": {
    "title": "MITRE ATT&CK Techniques Detected",
    "type": "treemap",
    "description": "Distribution of detected MITRE ATT&CK techniques",
    "query": {
      "bool": {
        "filter": [
          {"range": {"@timestamp": {"gte": "now-7d"}}},
          {"exists": {"field": "threat.technique.id"}}
        ]
      }
    },
    "aggregations": {
      "tactics": {
        "terms": {
          "field": "threat.tactic.name",
          "size": 15
        },
        "aggs": {
          "techniques": {
            "terms": {
              "field": "threat.technique.name",
              "size": 50
            }
          }
        }
      }
    }
  }
}
```

## Dashboard Configuration Steps

### Step 1: Create Index Patterns

```bash
# In Kibana Dev Tools, create index patterns for each data source

# Winlogbeat index pattern
PUT _template/winlogbeat
{
  "index_patterns": ["winlogbeat-*"],
  "settings": {
    "number_of_shards": 1,
    "number_of_replicas": 0
  },
  "mappings": {
    "properties": {
      "@timestamp": {"type": "date"},
      "host.name": {"type": "keyword"},
      "winlog.event_id": {"type": "long"},
      "winlog.event_data": {"type": "object"},
      "event.category": {"type": "keyword"},
      "event.type": {"type": "keyword"}
    }
  }
}

# Packetbeat index pattern
PUT _template/packetbeat
{
  "index_patterns": ["packetbeat-*"],
  "settings": {
    "number_of_shards": 1,
    "number_of_replicas": 0
  },
  "mappings": {
    "properties": {
      "@timestamp": {"type": "date"},
      "source.ip": {"type": "ip"},
      "destination.ip": {"type": "ip"},
      "network.protocol": {"type": "keyword"},
      "network.bytes": {"type": "long"}
    }
  }
}
```

### Step 2: Import Dashboard Configuration

```bash
# Save dashboard configurations as JSON files
# Import via Kibana UI: Stack Management > Saved Objects > Import
```

### Step 3: Configure Refresh Intervals

```json
{
  "refresh_interval": {
    "real_time": "5s",
    "executive": "30s",
    "detailed": "10s"
  },
  "time_range": {
    "default": "Last 4 hours",
    "executive": "Last 24 hours",
    "incident": "Last 1 hour"
  }
}
```

### Step 4: Set Up Alerting

```json
{
  "watchers": [
    {
      "name": "High Threat Score Alert",
      "trigger": {
        "schedule": {
          "interval": "1m"
        }
      },
      "input": {
        "search": {
          "request": {
            "search_type": "query_then_fetch",
            "indices": ["winlogbeat-*", "packetbeat-*"],
            "body": {
              "query": {
                "bool": {
                  "filter": [
                    {"range": {"@timestamp": {"gte": "now-5m"}}},
                    {"range": {"threat.score": {"gte": 80}}}
                  ]
                }
              }
            }
          }
        }
      },
      "condition": {
        "compare": {
          "ctx.payload.hits.total": {
            "gt": 0
          }
        }
      },
      "actions": {
        "send_email": {
          "email": {
            "to": ["security-team@company.com"],
            "subject": "High Threat Score Detected",
            "body": "A high threat score event has been detected. Please investigate immediately."
          }
        }
      }
    }
  ]
}
```

## Dashboard Usage Guidelines

### For Security Analysts
1. **Start with Executive Dashboard** - Get overall security posture
2. **Drill down to specific areas** - Use network or endpoint dashboards for detailed analysis
3. **Investigate anomalies** - Use filters and queries to investigate suspicious activity
4. **Document findings** - Create annotations and notes for incident tracking

### For SOC Teams
1. **Monitor real-time feeds** - Keep dashboards open with auto-refresh enabled
2. **Respond to alerts** - Use incident dashboard for coordinated response
3. **Track metrics** - Monitor KPIs and SLAs using dashboard metrics
4. **Generate reports** - Export dashboard data for management reporting

### For Management
1. **Review executive dashboard daily** - Understand current security posture
2. **Track trends** - Monitor security metrics over time
3. **Assess risk** - Use threat indicators to inform risk decisions
4. **Plan resources** - Use incident data to plan security investments

## Dashboard Customization

### Adding Custom Visualizations

```json
{
  "custom_visualization": {
    "name": "Custom Security Metric",
    "type": "metric",
    "query": {
      "query_string": {
        "query": "event.category:security AND event.severity:high"
      }
    },
    "aggregation": {
      "metric": {
        "cardinality": {
          "field": "host.name"
        }
      }
    }
  }
}
```

### Creating Custom Filters

```json
{
  "custom_filters": [
    {
      "name": "Last Hour High Severity",
      "filter": {
        "bool": {
          "filter": [
            {"range": {"@timestamp": {"gte": "now-1h"}}},
            {"term": {"event.severity": "high"}}
          ]
        }
      }
    },
    {
      "name": "Windows Security Events",
      "filter": {
        "bool": {
          "filter": [
            {"term": {"agent.type": "winlogbeat"}},
            {"term": {"winlog.channel": "Security"}}
          ]
        }
      }
    }
  ]
}
```

## Dashboard Maintenance

### Regular Tasks
1. **Review and update queries** - Ensure queries capture relevant security events
2. **Optimize performance** - Monitor dashboard load times and optimize slow queries
3. **Update visualizations** - Add new visualizations based on emerging threats
4. **Train users** - Provide regular training on dashboard usage and interpretation

### Performance Optimization
1. **Use appropriate time ranges** - Avoid overly broad time ranges for real-time dashboards
2. **Implement data lifecycle management** - Archive old data to maintain performance
3. **Monitor resource usage** - Track Elasticsearch cluster performance
4. **Cache frequently used queries** - Use Kibana caching features for better performance

## Success Metrics

### Dashboard Effectiveness
- **Mean Time to Detection (MTTD)**: < 5 minutes for critical threats
- **Mean Time to Response (MTTR)**: < 15 minutes for high-severity incidents
- **False Positive Rate**: < 5% for automated alerts
- **Dashboard Usage**: > 90% SOC analyst adoption

### Security Metrics
- **Threat Detection Rate**: > 95% of simulated attacks detected
- **Incident Response Time**: < 30 minutes average response time
- **Security Posture Score**: Maintain > 85% security score
- **Compliance Coverage**: 100% coverage of required security controls

This comprehensive dashboard framework provides the foundation for effective security monitoring and incident response capabilities. 