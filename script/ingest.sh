#!/bin/bash

TOTAL_ROWS=1000000
BATCH_SIZE=50000
INSERTED=0

SERVICES=("auth-service" "api-gateway" "billing" "user-service" "notification" "search" "inventory" "payments")
LOG_LEVELS=("DEBUG" "INFO" "WARNING" "ERROR" "CRITICAL")

MESSAGES=(
"Request processed successfully"
"Database connection timeout"
"Cache miss, fetching from DB"
"Authentication failed: invalid token"
"Retrying after transient error"
"Memory usage high: 85%"
"Disk I/O wait exceeded threshold"
"Graceful shutdown initiated"
"Config reloaded successfully"
"Unhandled exception in worker thread"
)

echo "Inserting $TOTAL_ROWS rows in batches of $BATCH_SIZE..."

while [ $INSERTED -lt $TOTAL_ROWS ]
do
    TMPFILE=$(mktemp)

    LIMIT=$BATCH_SIZE

    if [ $((TOTAL_ROWS - INSERTED)) -lt $BATCH_SIZE ]; then
        LIMIT=$((TOTAL_ROWS - INSERTED))
    fi

    for ((i=1; i<=LIMIT; i++))
    do
        TS=$(date "+%Y-%m-%d %H:%M:%S")

        SERVICE=${SERVICES[$RANDOM % ${#SERVICES[@]}]}
        HOST=$(printf "host-%03d" $((RANDOM % 20 + 1)))
        LEVEL=${LOG_LEVELS[$RANDOM % ${#LOG_LEVELS[@]}]}
        MESSAGE=${MESSAGES[$RANDOM % ${#MESSAGES[@]}]}

        echo -e "$TS\t$SERVICE\t$HOST\t$LEVEL\t$MESSAGE" >> $TMPFILE
    done

    cat $TMPFILE | clickhouse-client \
    --host localhost \
    --port 9000 \
    --user clickhouse \
    --password click123 \
    --query="INSERT INTO logs_db.logs_dist FORMAT TabSeparated"

    rm -f $TMPFILE

    INSERTED=$((INSERTED + LIMIT))

    echo "✓ Inserted $INSERTED / $TOTAL_ROWS rows"
done

echo ""
echo "Verifying counts per node..."

for PORT in 9000 9001 9002
do
    COUNT=$(clickhouse-client \
    --host localhost \
    --port $PORT \
    --user clickhouse \
    --password click123 \
    --query="SELECT count() FROM logs_db.logs")

    echo "Port $PORT : $COUNT rows"
done

TOTAL=$(clickhouse-client \
--host localhost \
--port 9000 \
--user clickhouse \
--password click123 \
--query="SELECT count() FROM logs_db.logs_dist")

echo ""
echo "Total via Distributed table: $TOTAL rows"

