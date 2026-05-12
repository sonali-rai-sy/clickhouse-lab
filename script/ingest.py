#!/usr/bin/env python3
import random
from datetime import datetime, timedelta
from clickhouse_driver import Client

client = Client(
    host='localhost',
    port=9000,
    database='logs_db',
    user='default',
    password=''
)

SERVICES = [
    'auth-service',
    'api-gateway',
    'billing',
    'user-service',
    'notification',
    'search',
    'inventory',
    'payments'
]

HOSTS = [f'host-{i:03d}' for i in range(1, 21)]

LOG_LEVELS = [
    'DEBUG',
    'INFO',
    'WARNING',
    'ERROR',
    'CRITICAL'
]

MESSAGES = [
    'Request processed successfully',
    'Database connection timeout',
    'Cache miss, fetching from DB',
    'Authentication failed: invalid token',
    'Retrying after transient error',
    'Memory usage high: 85%',
    'Disk I/O wait exceeded threshold',
    'Graceful shutdown initiated',
    'Config reloaded successfully',
    'Unhandled exception in worker thread'
]

def generate_batch(n, base_time):
    rows = []
    for _ in range(n):
        ts = base_time + timedelta(
            seconds=random.randint(0, 86400 * 30)
        )
        rows.append((
            ts,
            random.choice(SERVICES),
            random.choice(HOSTS),
            random.choice(LOG_LEVELS),
            random.choice(MESSAGES)
        ))
    return rows

def main():
    TOTAL_ROWS = 1_000_000
    BATCH_SIZE = 50_000
    inserted = 0
    base_time = datetime(2024, 1, 1)

    print(f"Inserting {TOTAL_ROWS:,} rows in batches of {BATCH_SIZE:,}...")

    client.execute("SELECT 1")
    print("✓ ClickHouse connection successful")

    while inserted < TOTAL_ROWS:
        batch = generate_batch(
            min(BATCH_SIZE, TOTAL_ROWS - inserted),
            base_time
        )
        client.execute(
            '''
            INSERT INTO logs_db.logs_dist
            (timestamp, service_name, host, log_level, message)
            VALUES
            ''',
            batch
        )
        inserted += len(batch)
        print(f"  Inserted {inserted:,} / {TOTAL_ROWS:,} rows")

    print("\nVerifying counts per node:")
    for port, name in [
        (9000, 'clickhouse-01'),
        (9001, 'clickhouse-02'),
        (9002, 'clickhouse-03')
    ]:
        try:
            c = Client(
                host='localhost',
                port=port,
                database='logs_db',
                user='default',
                password=''
            )
            count = c.execute(
                "SELECT count() FROM logs_db.logs"
            )[0][0]
            print(f"  {name} (:{port}): {count:,} rows")
        except Exception as e:
            print(f"  {name} (:{port}): connection failed -> {e}")

    total = client.execute(
        "SELECT count() FROM logs_db.logs_dist"
    )[0][0]
    print(f"\nTotal via Distributed table: {total:,} rows")

if __name__ == '__main__':
    main()
