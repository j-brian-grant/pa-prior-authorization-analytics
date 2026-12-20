-- =====================================================================
-- Prior Authorization KPI Queries
-- Table: pa_intake_logs (one row per simulated PA case, see Notebook 2)
-- Written for SQLite so they run inside the notebook. PERCENT_RANK and
-- window functions also work in PostgreSQL, Snowflake and SQL Server,
-- those platforms can use PERCENTILE_CONT for Q3 instead.
-- =====================================================================

-- Q1. Channel mix and touchless (auto-approval) rate by drug class.
-- Two denominators: touchless share of ALL cases vs. of ePA cases only.
-- NULLIF guards against divide-by-zero if a class has no ePA cases.
SELECT
    drug_class,
    COUNT(*) AS total_cases,
    ROUND(100.0 * SUM(CASE WHEN submission_channel = 'ePA' THEN 1 ELSE 0 END) / COUNT(*), 1) AS epa_share_pct,
    ROUND(100.0 * SUM(CASE WHEN submission_channel = 'Manual Fax' THEN 1 ELSE 0 END) / COUNT(*), 1) AS fax_share_pct,
    ROUND(100.0 * SUM(auto_approved_flag) / COUNT(*), 1) AS overall_touchless_pct,
    ROUND(100.0 * SUM(auto_approved_flag)
          / NULLIF(SUM(CASE WHEN submission_channel = 'ePA' THEN 1 ELSE 0 END), 0), 1) AS epa_touchless_pct
FROM pa_intake_logs
GROUP BY drug_class
ORDER BY total_cases DESC;

-- Q2. Where SLA breaches are concentrated.
-- Breach = Urgent over 24h (1,440 min) or Standard over 72h (4,320 min).
-- SUM() OVER () gives each queue's share of ALL breaches, so the table
-- shows absolute exposure as well as the breach rate.
WITH flagged AS (
    SELECT
        line_of_business,
        urgency_type,
        submission_channel,
        CASE
            WHEN urgency_type = 'Urgent'   AND tat_minutes > 1440 THEN 1
            WHEN urgency_type = 'Standard' AND tat_minutes > 4320 THEN 1
            ELSE 0
        END AS sla_breach
    FROM pa_intake_logs
),
queues AS (
    SELECT
        line_of_business,
        urgency_type,
        submission_channel,
        COUNT(*)        AS cases,
        SUM(sla_breach) AS breaches
    FROM flagged
    GROUP BY line_of_business, urgency_type, submission_channel
)
SELECT
    line_of_business,
    urgency_type,
    submission_channel,
    cases,
    breaches,
    ROUND(100.0 * breaches / cases, 1)                 AS breach_rate_pct,
    ROUND(100.0 * breaches / SUM(breaches) OVER (), 1) AS pct_of_all_breaches
FROM queues
ORDER BY breaches DESC
LIMIT 10;

-- Q3. Median and 90th-percentile turnaround (hours) by workflow path.
-- The P90 shows whether the slowest cases breach SLAs even when the median looks fine.
WITH workflow AS (
    SELECT
        CASE
            WHEN auto_approved_flag = 1      THEN 'ePA (Touchless Auto)'
            WHEN submission_channel = 'ePA'  THEN 'ePA (Manual Review)'
            ELSE submission_channel
        END AS workflow_type,
        tat_minutes
    FROM pa_intake_logs
),
ranked AS (
    SELECT
        workflow_type,
        tat_minutes,
        PERCENT_RANK() OVER (PARTITION BY workflow_type ORDER BY tat_minutes) AS pct_rank
    FROM workflow
)
SELECT
    workflow_type,
    COUNT(*) AS cases,
    ROUND(MIN(CASE WHEN pct_rank >= 0.5 THEN tat_minutes END) / 60.0, 1) AS median_tat_hours,
    ROUND(MIN(CASE WHEN pct_rank >= 0.9 THEN tat_minutes END) / 60.0, 1) AS p90_tat_hours
FROM ranked
GROUP BY workflow_type
ORDER BY median_tat_hours;
