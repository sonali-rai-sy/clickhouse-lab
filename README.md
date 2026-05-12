# ClickHouse Replicated Cluster Lab

## Overview

This project demonstrates a replicated ClickHouse cluster using Docker Compose and ZooKeeper-based replication.

The setup includes:

- 3 ClickHouse nodes
- 1 ZooKeeper node
- ReplicatedMergeTree tables
- Distributed table for cluster-wide querying
- Synthetic log ingestion (~1 million rows)
- Failover and recovery testing
- Also all testing result are stored under scripts/logs folder

---

# Architecture

- Shard 1
  - clickhouse-01
  - clickhouse-02 (replica)

- Shard 2
  - clickhouse-03

ZooKeeper is used for replication coordination.

---

# Deployment

Start the cluster:

```bash
docker compose up -d
```

Verify running containers:

```bash
docker ps
```

---

# Table Schema

```sql
CREATE TABLE logsdb.logs ON CLUSTER '{cluster}'
(
    timestamp DateTime,
    service_name String,
    host String,
    log_level String,
    message String
)
ENGINE = ReplicatedMergeTree(
    '/clickhouse/tables/{shard}/logs',
    '{replica}'
)
PARTITION BY toYYYYMM(timestamp)
ORDER BY (service_name, timestamp);
```

---

# Data Ingestion

Load synthetic log data:

```bash
python3 scripts/ingest.py
```

Approximately 1 million records are inserted into the cluster.

---

# Replication Validation

Replication was verified by:

- Inserting data from one node
- Querying data from another node
- Checking `system.replicas`

```sql
SELECT
    replica_name,
    queue_size,
    active_replicas,
    total_replicas
FROM system.replicas
WHERE table = 'logs';
```

---

# Query Performance

Tested queries:

- Error count per service
- Traffic per host
- Hourly log histogram

Slow queries were analyzed using:

- `system.query_log`
- `EXPLAIN`
- `system.parts`

A `tokenbf_v1` skipping index was added to improve text-search performance.

---

# Failover and Recovery

Replica failure was simulated by stopping one ClickHouse node.

```bash
docker stop clickhouse-02
```

Data was inserted during the outage, and after restarting the node:

```bash
docker start clickhouse-02
```

The replica synchronized automatically through the replication queue.

---

# Key Findings

- Replication worked successfully across replicas
- Automatic recovery completed in ~20 seconds
- Partition pruning significantly improved query performance
- Skipping indexes reduced scan size for message searches

---

# Deliverables Included

- Docker Compose setup
- Table DDLs
- Ingestion script
- Query optimization examples
- Replication and failover validation
- Logs and screenshots
