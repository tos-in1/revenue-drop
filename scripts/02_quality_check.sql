/* ============================================================
   PROJECT  : Transaction Intelligence & Root Cause Analysis
   SCRIPT   : 02 — Data Quality Checks
   TOOL     : Google BigQuery
   PURPOSE  : Validate transformed (silver) tables before moving to gold layer.
              Covers duplicate detection, date format inspection,
              data type checks, and value standardization checks.
   ============================================================ */


-- ============================================================
-- SUPPORT TICKET TABLE
-- ============================================================

-- Check for duplicates in ticket_id
SELECT *
FROM (
  SELECT
    ROW_NUMBER() OVER(PARTITION BY ticket_id ORDER BY created_date ASC) AS row_num
  FROM `bi-project-491115.payflow.support_ticket_silver`
)
WHERE row_num > 1;

-- Inspect created_date format
SELECT 
  created_date
FROM `bi-project-491115.payflow.support_ticket_silver`
LIMIT 20;

-- Inspect resolved_date format
SELECT 
  resolved_date
FROM `bi-project-491115.payflow.support_ticket_silver`
LIMIT 20;

-- Check distinct values in category (standardization check)
SELECT 
  DISTINCT(category)
FROM `bi-project-491115.payflow.support_ticket_silver`;

-- Check distinct values in status (standardization check)
SELECT 
  DISTINCT(status)
FROM `bi-project-491115.payflow.support_ticket_silver`;

-- Check for nulls in channel column
SELECT
  IFNULL(channel, 'Others') AS channel
FROM `bi-project-491115.payflow.support_ticket_silver`;

-- Inspect resolution_hours data type (expected: Integer)
SELECT 
  resolution_hours
FROM `bi-project-491115.payflow.support_ticket_silver`;


-- ============================================================
-- CUSTOMER TABLE
-- ============================================================

-- Inspect signup_date format
SELECT signup_date 
FROM `bi-project-491115.payflow.customer_bronze` 
LIMIT 10;

-- Inspect age data type (expected: Integer)
SELECT age
FROM `bi-project-491115.payflow.customer_silver`
WHERE age IS NOT NULL
LIMIT 20;

-- Check city column for inconsistencies and validate standardization logic
SELECT DISTINCT(city)
FROM `bi-project-491115.payflow.customer_silver`;

-- Check distinct values in linked_bank (flag nulls)
SELECT DISTINCT(linked_bank)
FROM `bi-project-491115.payflow.customer_silver`;

-- Check for duplicate user_id records
SELECT *
FROM (
  SELECT *,
    ROW_NUMBER() OVER(PARTITION BY user_id ORDER BY signup_date) AS row_num
  FROM `bi-project-491115.payflow.customer_silver`
)
WHERE row_num > 1;

-- Confirm row count after silver layer load
SELECT COUNT(*)
FROM `bi-project-491115.payflow.customer_silver`;


-- ============================================================
-- TRANSACTION TABLE
-- ============================================================

-- Check for duplicate transaction_id records (Expectation: No Data)
SELECT
  transaction_id,
  COUNT(*) AS cnt
FROM `bi-project-491115.payflow.transaction_silver`
GROUP BY transaction_id
HAVING COUNT(*) > 1;

-- Inspect transaction_date format (expected: DATETIME)
SELECT
  transaction_date
FROM `bi-project-491115.payflow.transaction_silver`;

-- Check distinct status values after case standardization
SELECT 
  DISTINCT status 
FROM `bi-project-491115.payflow.transaction_silver`;

-- Check for null fee_charged values (Expected: No data)
SELECT * 
FROM `bi-project-491115.payflow.transaction_bronze` 
WHERE fee_charged IS NULL;


-- ============================================================
-- DEPLOYMENT TABLE
-- ============================================================

-- Check for duplicate deployment_id records
SELECT 
  deployment_id,
  COUNT(*)
FROM `bi-project-491115.payflow.deployment_silver`
GROUP BY deployment_id
HAVING COUNT(*) > 1;

-- Check for null deployment_date values
SELECT * 
FROM `bi-project-491115.payflow.deployment_silver` 
WHERE deployment_date IS NULL;

-- Validate app_version cleaning logic (remove leading 'v' character)
SELECT 
  app_version
FROM `bi-project-491115.payflow.deployment_silver`
LIMIT 10;
