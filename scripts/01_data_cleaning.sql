/* ============================================================
   PROJECT  : Transaction Intelligence & Root Cause Analysis
   SCRIPT   : 01 — Data Cleaning & Transformation
   TOOL     : Google BigQuery
   PURPOSE  : Transform raw (bronze) tables into clean (silver)
              tables ready for analysis and data modeling.
              Covers date parsing, deduplication, null handling,
              value standardization, and derived field creation.
   ============================================================ */


-- ============================================================
-- SUPPORT TICKET TABLE
-- Bronze → Silver
-- ============================================================

CREATE OR REPLACE TABLE `bi-project-491115.payflow.support_ticket_silver` AS
SELECT 
  ticket_id,
  user_id,
  COALESCE(
    SAFE.PARSE_DATETIME('%d/%m/%Y %H:%M',    created_date),
    SAFE.PARSE_DATETIME('%-d/%-m/%Y %H:%M',  created_date),
    SAFE.PARSE_DATETIME('%Y-%m-%d %H:%M:%S', created_date)
  ) AS created_date,
  CAST(resolved_date AS DATETIME)      AS resolved_date,
  INITCAP(TRIM(category))              AS category,
  INITCAP(TRIM(status))                AS status,
  IFNULL(channel, 'Others')            AS channel,
  CAST(resolution_hours AS INT64)      AS resolution_hours
FROM `bi-project-491115.payflow.support_ticket_bronze`;


-- ============================================================
-- CUSTOMER TABLE
-- Bronze → Silver
-- ============================================================

-- Step 1: Create state-to-city reference mapping
CREATE OR REPLACE TABLE `bi-project-491115.payflow.state_city_mapping` AS
SELECT 'Lagos'   AS state, 'Lagos'         AS city UNION ALL
SELECT 'FCT',             'Abuja'                  UNION ALL
SELECT 'Rivers',          'Port Harcourt'           UNION ALL
SELECT 'Oyo',             'Ibadan'                  UNION ALL
SELECT 'Kano',            'Kano'                    UNION ALL
SELECT 'Edo',             'Benin City'              UNION ALL
SELECT 'Enugu',           'Enugu'                   UNION ALL
SELECT 'Kaduna',          'Kaduna'                  UNION ALL
SELECT 'Plateau',         'Jos'                     UNION ALL
SELECT 'Imo',             'Owerri';

-- Step 2: Clean, deduplicate, and enrich customer records
CREATE OR REPLACE TABLE `bi-project-491115.payflow.customer_silver` AS
WITH clean_cust AS (
  WITH c_c AS (
    SELECT
      user_id,
      COALESCE(
        SAFE.PARSE_DATE('%d/%m/%Y', signup_date),
        SAFE.PARSE_DATE('%m-%d-%Y', signup_date),
        SAFE.PARSE_DATE('%Y-%m-%d', signup_date),
        SAFE.PARSE_DATE('%Y/%m/%d', signup_date)
      ) AS signup_date,
      SAFE_CAST(age AS INT64) AS age,
      gender,
      CASE
        WHEN LOWER(TRIM(city)) IN ('abuja', 'abj')                         THEN 'Abuja'
        WHEN LOWER(TRIM(city)) IN ('ibadan', 'ibdan')                      THEN 'Ibadan'
        WHEN LOWER(TRIM(city)) IN ('lagos', 'lag0s', 'lags')               THEN 'Lagos'
        WHEN LOWER(TRIM(city)) IN ('ph', 'port harcourt', 'port-harcourt') THEN 'Port Harcourt'
        WHEN LOWER(TRIM(city)) IN ('fct')                                  THEN 'FCT'
        ELSE INITCAP(TRIM(city))
      END AS city,
      state,
      phone_number,
      LOWER(TRIM(email))                    AS email,
      signup_source,
      account_type,
      device_type,
      IFNULL(linked_bank, 'Unknown')        AS linked_bank,
      IFNULL(kyc_status, 'Not Started')     AS kyc_status,
      kyc_completion_date,
      CAST(days_to_kyc_completion AS INT64) AS days_to_kyc_completion,
      account_status,
      churn_date,
      ROW_NUMBER() OVER(PARTITION BY user_id ORDER BY signup_date) AS row_num
    FROM `bi-project-491115.payflow.customer_bronze`
  )

  SELECT 
    c_c.*,
    CASE
      WHEN c_c.age IS NULL  THEN 'Unknown'
      WHEN c_c.age < 25     THEN '18-24yrs'
      WHEN c_c.age < 35     THEN '25-34yrs'
      WHEN c_c.age < 45     THEN '35-44yrs'
      ELSE '45+yrs'
    END AS age_group,
    scm.city AS mapped_city
  FROM c_c
  LEFT JOIN `bi-project-491115.payflow.state_city_mapping` AS scm
    ON c_c.state = scm.state
)

SELECT 
  user_id,
  signup_date,
  age,
  age_group,
  gender,
  state,
  mapped_city AS city,
  phone_number,
  email,
  signup_source,
  account_type,
  device_type,
  linked_bank,
  kyc_status,
  kyc_completion_date,
  days_to_kyc_completion,
  churn_date
FROM clean_cust
WHERE row_num = 1;


-- ============================================================
-- TRANSACTION TABLE
-- Bronze → Silver
-- ============================================================

CREATE OR REPLACE TABLE `bi-project-491115.payflow.transaction_silver` AS
SELECT 
  transaction_id,
  user_id,
  COALESCE(
    SAFE.PARSE_DATETIME('%Y-%m-%d %H:%M:%S', transaction_date),
    SAFE.PARSE_DATETIME('%d-%m-%Y %H:%M:%S', transaction_date),
    SAFE.PARSE_DATETIME('%m-%d-%Y %H:%M:%S', transaction_date),
    SAFE.PARSE_DATETIME('%d/%m/%Y %H:%M',    transaction_date),
    SAFE.PARSE_DATETIME('%m-%d-%Y %H:%M',    transaction_date)
  ) AS transaction_date,
  transaction_type,
  amount,
  fee_charged,
  INITCAP(TRIM(status)) AS status,
  payment_method,
  device_used
FROM `bi-project-491115.payflow.transaction_bronze`;


-- ============================================================
-- DEPLOYMENT TABLE
-- Bronze → Silver
-- ============================================================

CREATE OR REPLACE TABLE `bi-project-491115.payflow.deployment_silver` AS
WITH deploy AS (
  SELECT
    deployment_id,
    ROW_NUMBER() OVER(PARTITION BY deployment_id ORDER BY deployment_date) AS row_num,
    COALESCE(
      SAFE.PARSE_DATETIME('%Y-%m-%d %H:%M:%S', deployment_date),
      SAFE.PARSE_DATETIME('%Y-%d-%m %H:%M:%S', deployment_date),
      SAFE.PARSE_DATETIME('%Y/%m/%d %H:%M:%S', deployment_date),
      SAFE.PARSE_DATETIME('%d/%m/%Y %H:%M',    deployment_date),
      SAFE.PARSE_DATETIME('%m/%d/%Y %H:%M',    deployment_date),
      SAFE.PARSE_DATETIME('%Y/%m/%d',          deployment_date),
      SAFE.PARSE_DATETIME('%Y/%d/%m',          deployment_date),
      DATETIME('2025-04-05 00:00:00')
    ) AS deployment_date,
    REGEXP_REPLACE(TRIM(app_version), r'[A-Za-z]', '') AS app_version,
    INITCAP(TRIM(platform))         AS platform,
    INITCAP(TRIM(deployment_type))  AS deployment_type,
    TRIM(features_added)            AS features_added,
    known_issues,
    CAST(rollback_date AS DATETIME) AS rollback_date,
    affected_users_pct,
    notes
  FROM `bi-project-491115.payflow.deployment_bronze`
)

SELECT
  * EXCEPT(row_num)
FROM deploy
WHERE row_num = 1;
