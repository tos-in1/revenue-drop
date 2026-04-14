/* ============================================================
   PROJECT  : Transaction Intelligence & Root Cause Analysis
   SCRIPT   : 03 — Exploratory Data Analysis
   TOOL     : Google BigQuery
   PURPOSE  : Investigate the root cause of the 26% transaction
              volume decline in November 2025. Analysis is
              structured across four investigative layers:
              (1) Transaction trends, (2) Segment breakdown,
              (3) Support ticket analysis, (4) Deployment correlation.
   ============================================================ */
 
 
-- ============================================================
-- SECTION 1: TRANSACTION TRENDS
-- ============================================================
 
-- Date range of the dataset
SELECT
  MIN(transaction_date) AS min_date,
  MAX(transaction_date) AS max_date
FROM `bi-project-491115.payflow.fact_transaction`;
 
-- Transaction volume by month
-- Finding: Stable upward growth until a significant drop in November
SELECT 
  d.month_name,
  COUNT(t.transaction_id) AS transaction_count
FROM `bi-project-491115.payflow.fact_transaction` AS t
LEFT JOIN `bi-project-491115.payflow.dim_date` AS d
  ON t.transaction_date = d.full_date
GROUP BY d.month_name, d.month_number
ORDER BY d.month_number ASC;
 
-- Month-over-month (MoM) transaction volume change
-- Finding: November recorded a -25.91% MoM decline, the only negative month of the year
WITH monthly_transaction AS (
  SELECT
    d.month_number, 
    d.month_name,
    COUNT(t.transaction_id) AS transaction_volume
  FROM `bi-project-491115.payflow.fact_transaction` AS t
  LEFT JOIN `bi-project-491115.payflow.dim_date` AS d
    ON t.transaction_date = d.full_date
  GROUP BY d.month_name, d.month_number
)
SELECT
  *,
  ROUND(
    SAFE_DIVIDE(
      transaction_volume - LAG(transaction_volume) OVER(ORDER BY month_number),
      LAG(transaction_volume) OVER(ORDER BY month_number)
    ) * 100, 2
  ) AS MoM_percent
FROM monthly_transaction
ORDER BY month_number;
 
-- Revenue by month
-- Finding: Revenue decline mirrors the transaction volume decline in November
SELECT 
  d.month_name,
  ROUND(SUM(t.revenue_gained), 2) AS total_revenue
FROM `bi-project-491115.payflow.fact_transaction` AS t
LEFT JOIN `bi-project-491115.payflow.dim_date` AS d
  ON t.transaction_date = d.full_date
GROUP BY d.month_name, d.month_number
ORDER BY d.month_number ASC;
 
-- Month-over-month revenue change
-- Finding: Payflow lost approximately ₦1,000,000 in revenue due to the November decline
WITH monthly_revenue AS (
  SELECT
    d.month_number,
    d.month_name,
    ROUND(SUM(t.revenue_gained), 2) AS total_revenue
  FROM `bi-project-491115.payflow.fact_transaction` AS t
  LEFT JOIN `bi-project-491115.payflow.dim_date` AS d
    ON t.transaction_date = d.full_date
  GROUP BY d.month_name, d.month_number
)
SELECT
  *,
  ROUND(
    SAFE_DIVIDE(
      total_revenue - LAG(total_revenue) OVER(ORDER BY month_number),
      LAG(total_revenue) OVER(ORDER BY month_number)
    ) * 100, 2
  ) AS MoM_revenue_percent
FROM monthly_revenue
ORDER BY month_number;
 
 
-- ============================================================
-- SECTION 2: CUSTOMER SEGMENT BREAKDOWN
-- ============================================================
 
-- Transaction volume by device type (overall)
-- Finding: Android users account for ~2x the volume of iOS users
SELECT 
  device_used,
  COUNT(transaction_id) AS transaction_count
FROM `bi-project-491115.payflow.fact_transaction`
GROUP BY device_used
ORDER BY COUNT(transaction_id) DESC;
 
-- Transaction volume by device type — Sep, Oct, Nov comparison
-- Finding: Android transaction volume dropped significantly in November; iOS and Web held stable
SELECT
  d.month_name,
  t.device_used,
  COUNT(transaction_id) AS transaction_count
FROM `bi-project-491115.payflow.fact_transaction` AS t
LEFT JOIN `bi-project-491115.payflow.dim_date` AS d
  ON t.transaction_date = d.full_date
WHERE d.month_name IN ('September', 'October', 'November')
GROUP BY d.month_number, d.month_name, t.device_used
ORDER BY d.month_number, COUNT(transaction_id) DESC;
 
-- Transaction volume by device, status, and month (Android focus)
-- Finding: Android successful transactions declined sharply in November
SELECT
  d.month_name,
  t.device_used,
  t.transaction_status,
  COUNT(t.transaction_id) AS transaction_count
FROM `bi-project-491115.payflow.fact_transaction` AS t
INNER JOIN `bi-project-491115.payflow.dim_date` AS d
  ON t.transaction_date = d.full_date
WHERE d.month_name IN ('October', 'November', 'December')
  AND t.device_used = 'Android'
GROUP BY t.device_used, t.transaction_status, d.month_name, d.month_number
ORDER BY d.month_number, COUNT(t.transaction_id) DESC;
 
-- Android failed transactions — Oct, Nov, Dec
-- Finding: Despite lower overall volume, November had the highest failed transaction count
SELECT
  d.month_name,
  t.device_used,
  t.transaction_status,
  COUNT(t.transaction_id) AS transaction_count
FROM `bi-project-491115.payflow.fact_transaction` AS t
INNER JOIN `bi-project-491115.payflow.dim_date` AS d
  ON t.transaction_date = d.full_date
WHERE d.month_name IN ('October', 'November', 'December')
  AND t.device_used = 'Android'
  AND t.transaction_status = 'Failed'
GROUP BY t.device_used, t.transaction_status, d.month_name, d.month_number
ORDER BY d.month_number, COUNT(t.transaction_id) DESC;
 
-- Transaction volume by location (state) — Sep, Oct, Nov
-- Finding: Decline is consistent across all states; issue is not geographic
SELECT
  c.state,
  d.month_name,
  COUNT(transaction_id) AS transaction_count
FROM `bi-project-491115.payflow.fact_transaction` AS t
LEFT JOIN `bi-project-491115.payflow.dim_customer` AS c
  ON t.user_id = c.user_id
LEFT JOIN `bi-project-491115.payflow.dim_date` AS d
  ON t.transaction_date = d.full_date
GROUP BY c.state, d.month_name, d.month_number
ORDER BY d.month_number, COUNT(transaction_id) DESC;
 
-- Transaction volume by payment method — Sep, Oct, Nov
-- Finding: No significant change across payment methods; issue is not payment-method related
SELECT
  d.month_name,
  t.payment_method,
  COUNT(transaction_id) AS transaction_count
FROM `bi-project-491115.payflow.fact_transaction` AS t
LEFT JOIN `bi-project-491115.payflow.dim_date` AS d
  ON t.transaction_date = d.full_date
WHERE d.month_name IN ('September', 'October', 'November')
  AND t.payment_method IS NOT NULL
GROUP BY d.month_number, d.month_name, t.payment_method
ORDER BY d.month_number, COUNT(transaction_id) DESC;
 
 
-- ============================================================
-- SECTION 3: SUPPORT TICKET ANALYSIS
-- ============================================================
 
-- Total support ticket count
SELECT 
  COUNT(ticket_id) AS ticket_count
FROM `bi-project-491115.payflow.dim_support_ticket`;
 
-- Support ticket count by month
-- Finding: November had the highest ticket volume — ~30% more than October
SELECT 
  d.month_name,
  COUNT(s.ticket_id) AS ticket_count
FROM `bi-project-491115.payflow.dim_date` AS d
LEFT JOIN `bi-project-491115.payflow.dim_support_ticket` AS s
  ON d.full_date = s.created_date
GROUP BY d.month_name, d.month_number
ORDER BY d.month_number;
 
-- Support ticket categories in November
SELECT 
  support_category,
  COUNT(ticket_id) AS ticket_count
FROM `bi-project-491115.payflow.dim_support_ticket` AS s
LEFT JOIN `bi-project-491115.payflow.dim_date` AS d
  ON s.created_date = d.full_date
WHERE d.month_name = 'November'
GROUP BY support_category
ORDER BY COUNT(ticket_id) DESC;
 
-- Support ticket count by device type in November
-- Finding: Android users (65% of customer base) had the highest ticket volume
SELECT
  c.device_type,
  COUNT(s.ticket_id) AS ticket_count
FROM `bi-project-491115.payflow.dim_support_ticket` AS s
LEFT JOIN `bi-project-491115.payflow.dim_customer` AS c
  ON s.user_id = c.user_id
LEFT JOIN `bi-project-491115.payflow.dim_date` AS d
  ON s.created_date = d.full_date
GROUP BY c.device_type, d.month_name
HAVING d.month_name = 'November'
ORDER BY COUNT(ticket_id) DESC;
 
-- Top complaint categories from Android users in November
-- Finding: "Failed Transaction" and "App Not Working" account for ~50% of Android complaints
SELECT
  s.support_category,
  COUNT(s.ticket_id) AS ticket_count
FROM `bi-project-491115.payflow.dim_support_ticket` AS s
LEFT JOIN `bi-project-491115.payflow.dim_customer` AS c
  ON s.user_id = c.user_id
LEFT JOIN `bi-project-491115.payflow.dim_date` AS d
  ON s.created_date = d.full_date
WHERE c.device_type = 'Android'
  AND d.month_name = 'November'
GROUP BY s.support_category
ORDER BY ticket_count DESC;
 
-- Historical trend: Android "Failed Transaction" & "App Not Working" complaints by month
-- Finding: These categories existed before, but spiked abnormally starting November 1st
SELECT
  d.month_name,
  s.support_category,
  COUNT(s.ticket_id) AS ticket_count
FROM `bi-project-491115.payflow.dim_date` AS d
LEFT JOIN `bi-project-491115.payflow.dim_support_ticket` AS s
  ON d.full_date = s.created_date
LEFT JOIN `bi-project-491115.payflow.dim_customer` AS c
  ON s.user_id = c.user_id
WHERE s.support_category IN ('App Not Working', 'Failed Transaction')
  AND c.device_type = 'Android'
GROUP BY d.month_name, s.support_category, d.month_number
ORDER BY d.month_number;
 
-- Daily complaint trend for Android users — Oct, Nov, Dec
-- Finding: The spike began November 1st and subsided around December 1st
SELECT
  d.month_name,
  d.day_of_month,
  s.support_category,
  COUNT(ticket_id) AS daily_ticket_count
FROM `bi-project-491115.payflow.dim_date` AS d
LEFT JOIN `bi-project-491115.payflow.dim_support_ticket` AS s
  ON d.full_date = s.created_date
LEFT JOIN `bi-project-491115.payflow.dim_customer` AS c
  ON s.user_id = c.user_id
WHERE s.support_category IN ('App Not Working', 'Failed Transaction')
  AND c.device_type = 'Android'
  AND d.month_name IN ('October', 'November', 'December')
GROUP BY d.month_name, d.day_of_month, s.support_category
ORDER BY d.month_name DESC, d.day_of_month, s.support_category;
 
 
-- ============================================================
-- SECTION 4: DEPLOYMENT CORRELATION & STATISTICAL VALIDATION
-- ============================================================
 
-- Identify Android app deployments in October and November
-- Finding: Android version 3.6 was deployed on October 31st — one day before the spike
SELECT
  dp.*
FROM `bi-project-491115.payflow.dim_deployment` AS dp
LEFT JOIN `bi-project-491115.payflow.dim_date` AS d
  ON dp.deployment_date = d.full_date
WHERE d.month_name IN ('October', 'November')
  AND dp.platform = 'Android';
 
-- Pearson correlation: Failed transactions vs support complaints (Android users, by month)
-- Finding: Pearson correlation of 0.93 in November vs ~0.06 baseline confirms a strong
--          relationship between the app deployment and the spike in failed transactions
SELECT
  month_name,
  month_number,
  CORR(failed_transactions, ticket_count) AS pearson_correlation
FROM (
  SELECT
    d.full_date,
    d.month_name,
    d.month_number,
    COUNT(DISTINCT CASE 
      WHEN t.transaction_status = 'Failed' THEN t.transaction_id 
    END) AS failed_transactions,
    COUNT(DISTINCT CASE 
      WHEN st.support_category IN ('App Not Working', 'Failed Transaction') THEN st.ticket_id
    END) AS ticket_count
  FROM `bi-project-491115.payflow.dim_date` AS d
  LEFT JOIN `bi-project-491115.payflow.fact_transaction` AS t
    ON d.full_date = t.transaction_date
  LEFT JOIN `bi-project-491115.payflow.dim_customer` AS c
    ON t.user_id = c.user_id
    AND c.device_type = 'Android'
  LEFT JOIN `bi-project-491115.payflow.dim_support_ticket` AS st
    ON d.full_date = st.created_date
    AND st.user_id = c.user_id
  WHERE c.device_type = 'Android'
  GROUP BY d.full_date, d.month_name, d.month_number
) AS monthly_data
GROUP BY month_name, month_number
ORDER BY month_number;
 
-- ============================================================
-- CONCLUSION
-- A Pearson correlation of 0.93 in November (vs ~0.03 in prior
-- month) statistically confirms that the surge in failed
-- transactions was directly linked to the October 31st Android
-- app deployment. Users were not disengaging — the product
-- update prevented successful transactions for a significant
-- portion of the Android user base, causing the 26% platform-
-- wide transaction decline and almost ~₦1,000,000 in lost revenue.
-- ============================================================
