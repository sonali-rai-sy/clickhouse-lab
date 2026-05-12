-- ──────────────────────────────────────────
-- Q1: Error counts per service
-- ──────────────────────────────────────────
SELECT
    service_name,
    countIf(log_level = 'ERROR')    AS errors,
    countIf(log_level = 'CRITICAL') AS criticals,
    count()                          AS total,
    round(countIf(log_level IN ('ERROR','CRITICAL')) / count() * 100, 2) AS error_pct
FROM logs_db.logs_dist
WHERE timestamp >= '2024-01-01'
  AND timestamp <  '2024-02-01'   -- partition pruning!
GROUP BY service_name
ORDER BY errors DESC;

-- ──────────────────────────────────────────
-- Q2: Traffic per host (top 10)
-- ──────────────────────────────────────────
SELECT
    host,
    count()                                    AS requests,
    countIf(log_level = 'ERROR')               AS errors,
    formatReadableQuantity(count())            AS readable_count
FROM logs_db.logs_dist
WHERE timestamp >= '2024-01-01'
  AND timestamp <  '2024-02-01'
GROUP BY host
ORDER BY requests DESC
LIMIT 10;

-- ──────────────────────────────────────────
-- Q3: Logs over time — per-hour histogram
-- ──────────────────────────────────────────
SELECT
    toStartOfHour(timestamp)        AS hour,
    service_name,
    count()                          AS log_count,
    countIf(log_level = 'ERROR')    AS errors
FROM logs_db.logs_dist
WHERE timestamp >= '2024-01-01'
  AND timestamp <  '2024-01-08'   -- one week
GROUP BY hour, service_name
ORDER BY hour ASC, log_count DESC;

-- ──────────────────────────────────────────
-- Q4: SLOW QUERY (intentional — for demo)
-- Forces full table scan, no partition filter
-- ──────────────────────────────────────────
SELECT service_name, message, host
FROM logs_db.logs
ORDER BY message          -- no index on message!
LIMIT 1000;
