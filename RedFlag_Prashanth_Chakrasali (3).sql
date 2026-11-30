-- =====================================================================
-- RedFlag - The Fraud Files
-- Fraud Detection Submission
-- Student: Prashanth Chakrasali | Batch: DA-DS-1
-- Database: redflag | Table: transactions
-- MySQL 8.0+
--
-- Dataset: Synthetic PayFast transaction records
-- IMPORTANT:
--   1. Run the supplied redflag_transactions.sql dataset script first.
--   2. This submission file does NOT recreate or insert dataset records.
--   3. Execute this file in MySQL Workbench after selecting the redflag DB.
--   4. Review each result set. Do not treat a flagged record as proven fraud.
--   5. Add your actual findings/examples in the comments after execution.
-- =====================================================================

USE redflag;

-- =====================================================================
-- TIER 1 - BASIC SQL
-- =====================================================================

-- ---------------------------------------------------------------------
-- PATTERN 1: VELOCITY FRAUD
-- Signature: One user makes 30 or more transactions on one calendar day.
-- Output is user-day level; a user may appear on more than one day.
-- Expected guide from brief: approximately 45-55 flagged user-days.
-- ---------------------------------------------------------------------

SELECT
    user_id,
    DATE(txn_time) AS transaction_date,
    COUNT(DISTINCT txn_id) AS daily_transaction_count
FROM transactions
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(DISTINCT txn_id) >= 30
ORDER BY daily_transaction_count DESC, user_id;

-- Findings after execution:
-- Flagged user-days: 50
-- Examples:
-- User 14556 - 2024-05-28 - 60 transactions
-- User 14569 - 2024-04-03 - 60 transactions
-- User 14559 - 2024-06-04 - 59 transactions

-- ---------------------------------------------------------------------
-- PATTERN 2: ROUND-AMOUNT CLUSTERING
-- Signature: One user has 15+ transactions at the listed exact amounts.
-- Expected guide from brief: exactly 25 users.
-- ---------------------------------------------------------------------

SELECT
    user_id,
    COUNT(*) AS round_amount_transaction_count,
    SUM(amount) AS round_amount_total
FROM transactions
WHERE amount IN (100, 200, 500, 1000, 2000, 5000, 10000)
GROUP BY user_id
HAVING COUNT(*) >= 15
ORDER BY round_amount_transaction_count DESC, user_id;

-- Findings after execution:
-- Flagged users: 25
-- Examples:
-- User 14533 - 30 round-amount transactions, total Rs.53,800
-- User 14534 - 30 round-amount transactions, total Rs.80,800
-- User 14535 - 30 round-amount transactions, total Rs.99,200

-- ---------------------------------------------------------------------
-- PATTERN 3: CARD TESTING
-- Signature: One user makes 30+ transactions below Rs.10 on one day.
-- Expected guide from brief: exactly 20 users.
-- ---------------------------------------------------------------------

SELECT
    user_id,
    DATE(txn_time) AS transaction_date,
    COUNT(*) AS tiny_transaction_count,
    SUM(amount) AS tiny_transaction_total
FROM transactions
WHERE amount < 10
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY tiny_transaction_count DESC, user_id;

-- Findings after execution:
-- Flagged user-days: 20
-- Examples:
-- User 14556 - 2024-05-28 - 60 transactions below Rs.10
-- User 14569 - 2024-04-03 - 60 transactions below Rs.10
-- User 14559 - 2024-06-04 - 59 transactions below Rs.10

-- ---------------------------------------------------------------------
-- PATTERN 4: FAILED-THEN-SUCCEEDED
-- Advanced signature: 20+ same-user, same-amount pairs where a FAILED
-- transaction is followed by a SUCCESS within two minutes.
-- Pair count is counted; one transaction may participate in multiple pairs.
-- Expected guide from brief: exactly 25 seeded users.
-- ---------------------------------------------------------------------

SELECT
    f.user_id,
    COUNT(*) AS failed_then_successful_pairs,
    COUNT(DISTINCT f.txn_id) AS failed_transactions_in_pairs
FROM transactions AS f
JOIN transactions AS s
    ON s.user_id = f.user_id
   AND s.amount = f.amount
   AND s.status = 'SUCCESS'
   AND s.txn_time > f.txn_time
   AND TIMESTAMPDIFF(SECOND, f.txn_time, s.txn_time) <= 120
WHERE f.status = 'FAILED'
GROUP BY f.user_id
HAVING COUNT(*) >= 20
ORDER BY failed_then_successful_pairs DESC, f.user_id;

-- Findings after execution:
-- Flagged users: 25
-- Examples:
-- User 14595 - 35 failed-then-successful pairs
-- User 14593 - 34 failed-then-successful pairs
-- User 14576 - 33 failed-then-successful pairs
-- Note: This implements the brief's advanced same-amount/two-minute rule.

-- ---------------------------------------------------------------------
-- PATTERN 5: ODD-HOUR CONCENTRATION
-- Signature: At least 30 transactions and 80% or more occur from
-- 02:00:00 through 04:59:59 (HOUR values 2, 3 and 4).
-- Expected guide from brief: exactly 20 users.
-- ---------------------------------------------------------------------

SELECT
    user_id,
    COUNT(*) AS total_transactions,
    SUM(CASE
            WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1
            ELSE 0
        END) AS odd_hour_transactions,
    ROUND(
        100.0 * SUM(CASE
                        WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1
                        ELSE 0
                    END) / COUNT(*),
        2
    ) AS odd_hour_percentage
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 30
   AND SUM(CASE
               WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1
               ELSE 0
           END) / COUNT(*) >= 0.80
ORDER BY odd_hour_percentage DESC, total_transactions DESC;

-- Findings after execution:
-- Flagged users: 20
-- Examples:
-- User 14606 - 49 of 52 transactions at odd hours (94.23%)
-- User 14609 - 45 of 48 transactions at odd hours (93.75%)
-- User 14608 - 58 of 63 transactions at odd hours (92.06%)

-- =====================================================================
-- TIER 2 - JOINS, SUBQUERIES AND AGGREGATION
-- =====================================================================

-- ---------------------------------------------------------------------
-- PATTERN 6: MULE ACCOUNTS
-- Advanced signature: At least five CREDIT transactions (NETBANKING)
-- followed within 30 minutes by a UPI DEBIT of at least 70% of the
-- CREDIT amount, for the same user.
-- Expected guide from brief: exactly 30 users.
-- ---------------------------------------------------------------------

SELECT
    c.user_id,
    COUNT(*) AS qualifying_credit_to_debit_instances
FROM transactions AS c
WHERE c.txn_type = 'CREDIT'
  AND c.payment_mode = 'NETBANKING'
  AND EXISTS (
      SELECT 1
      FROM transactions AS d
      WHERE d.user_id = c.user_id
        AND d.txn_type = 'DEBIT'
        AND d.payment_mode = 'UPI'
        AND d.txn_time > c.txn_time
        AND d.txn_time <= DATE_ADD(c.txn_time, INTERVAL 30 MINUTE)
        AND d.amount >= 0.70 * c.amount
  )
GROUP BY c.user_id
HAVING COUNT(*) >= 5
ORDER BY qualifying_credit_to_debit_instances DESC, c.user_id;

-- Findings after execution:
-- Flagged users: 30
-- Examples:
-- User 14630 - 15 qualifying credit-to-debit instances
-- User 14637 - 15 qualifying credit-to-debit instances
-- User 14640 - 15 qualifying credit-to-debit instances

-- ---------------------------------------------------------------------
-- PATTERN 7: REFUND ABUSE
-- Signature: At least 20 total transactions and refund ratio > 40%.
-- Refunds are counted using txn_type = 'REFUND' as specified in brief.
-- Expected guide from brief: approximately 24-25 users.
-- ---------------------------------------------------------------------

SELECT
    user_id,
    COUNT(*) AS total_transactions,
    SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) AS refund_count,
    ROUND(
        100.0 * SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END)
        / COUNT(*),
        2
    ) AS refund_percentage
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 20
   AND SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END)
       / COUNT(*) > 0.40
ORDER BY refund_percentage DESC, refund_count DESC;

-- Findings after execution:
-- Flagged users: 24
-- Examples:
-- User 14662 - 25 refunds out of 39 transactions (64.10%)
-- User 14670 - 32 refunds out of 50 transactions (64.00%)
-- User 14665 - 23 refunds out of 36 transactions (63.89%)

-- ---------------------------------------------------------------------
-- PATTERN 8: MERCHANT COLLUSION
-- Signature: The top five users by transaction value account for more
-- than 60% of a merchant's total transaction value.
-- Expected guide from brief: exactly 15 merchants (IDs 1-15 seeded).
-- ---------------------------------------------------------------------

WITH user_merchant_totals AS (
    SELECT
        merchant_id,
        user_id,
        SUM(amount) AS user_transaction_value
    FROM transactions
    GROUP BY merchant_id, user_id
),
ranked_users AS (
    SELECT
        merchant_id,
        user_id,
        user_transaction_value,
        ROW_NUMBER() OVER (
            PARTITION BY merchant_id
            ORDER BY user_transaction_value DESC, user_id
        ) AS user_rank
    FROM user_merchant_totals
),
merchant_totals AS (
    SELECT
        merchant_id,
        SUM(amount) AS merchant_transaction_value
    FROM transactions
    GROUP BY merchant_id
),
top_five_totals AS (
    SELECT
        merchant_id,
        SUM(user_transaction_value) AS top_five_user_value
    FROM ranked_users
    WHERE user_rank <= 5
    GROUP BY merchant_id
)
SELECT
    m.merchant_id,
    m.merchant_transaction_value,
    t.top_five_user_value,
    ROUND(
        100.0 * t.top_five_user_value / m.merchant_transaction_value,
        2
    ) AS top_five_percentage
FROM merchant_totals AS m
JOIN top_five_totals AS t
    ON t.merchant_id = m.merchant_id
WHERE t.top_five_user_value / m.merchant_transaction_value > 0.60
ORDER BY top_five_percentage DESC, m.merchant_id;

-- Findings after execution:
-- Flagged merchants: 15
-- Examples:
-- Merchant 12 - top five users account for 99.91% of transaction value
-- Merchant 8 - top five users account for 99.87% of transaction value
-- Merchant 13 - top five users account for 99.85% of transaction value

-- ---------------------------------------------------------------------
-- PATTERN 9: JUST-UNDER-THRESHOLD (STRUCTURING)
-- Signature: A user has 10 or more transactions of exactly Rs.9,999.
-- Expected guide from brief: exactly 20 users.
-- ---------------------------------------------------------------------

SELECT
    user_id,
    COUNT(*) AS threshold_transactions,
    SUM(amount) AS threshold_transaction_value
FROM transactions
WHERE amount = 9999.00
GROUP BY user_id
HAVING COUNT(*) >= 10
ORDER BY threshold_transactions DESC, user_id;

-- Findings after execution:
-- Flagged users: 20
-- Examples:
-- User 14680 - 25 transactions of Rs.9,999
-- User 14690 - 25 transactions of Rs.9,999
-- User 14693 - 22 transactions of Rs.9,999

-- ---------------------------------------------------------------------
-- PATTERN 10: DORMANT-THEN-ACTIVE
-- Signature: A gap of 90+ days between consecutive transactions,
-- followed by 15+ later transactions for that user.
-- The brief does not specify a fixed post-gap time window; this query
-- counts all transactions after the qualifying gap.
-- Expected guide from brief: approximately 25-27 users.
-- ---------------------------------------------------------------------

WITH ordered_transactions AS (
    SELECT
        user_id,
        txn_id,
        txn_time,
        LAG(txn_time) OVER (
            PARTITION BY user_id
            ORDER BY txn_time, txn_id
        ) AS previous_txn_time
    FROM transactions
),
dormancy_events AS (
    SELECT
        user_id,
        txn_time AS reactivation_time,
        previous_txn_time,
        TIMESTAMPDIFF(DAY, previous_txn_time, txn_time) AS dormant_days
    FROM ordered_transactions
    WHERE previous_txn_time IS NOT NULL
      AND TIMESTAMPDIFF(DAY, previous_txn_time, txn_time) >= 90
),
post_gap_activity AS (
    SELECT
        e.user_id,
        e.reactivation_time,
        e.dormant_days,
        COUNT(t.txn_id) AS transactions_after_gap
    FROM dormancy_events AS e
    JOIN transactions AS t
        ON t.user_id = e.user_id
       AND t.txn_time >= e.reactivation_time
    GROUP BY e.user_id, e.reactivation_time, e.dormant_days
    HAVING COUNT(t.txn_id) >= 15
)
SELECT
    user_id,
    reactivation_time,
    dormant_days,
    transactions_after_gap
FROM post_gap_activity
ORDER BY transactions_after_gap DESC, dormant_days DESC, user_id;

-- Findings after execution:
-- Flagged dormant-then-active events: 26
-- Distinct flagged users: 26
-- Examples:
-- User 14526 - reactivated 2024-05-20 09:29:14 after 102 dormant days;
-- 55 transactions from reactivation onward.
-- User 14708 - reactivated 2024-06-24 00:25:00 after 165 dormant days;
-- 28 transactions from reactivation onward.
-- User 14701 - reactivated 2024-06-05 08:51:00 after 135 dormant days;
-- 28 transactions from reactivation onward.

-- =====================================================================
-- TIER 3 - WINDOW FUNCTIONS
-- =====================================================================

-- ---------------------------------------------------------------------
-- PATTERN 11: VELOCITY SPIKE
-- Signature: Peak monthly transaction count is at least 5 times the
-- user's average monthly transaction count, with peak >= 20.
-- Average is calculated across months in which the user transacted,
-- matching the monthly-activity CTE approach described in the brief.
-- Expected guide from brief: approximately 35-45 users.
-- ---------------------------------------------------------------------

WITH monthly_user_activity AS (
    SELECT
        user_id,
        DATE_FORMAT(txn_time, '%Y-%m') AS transaction_month,
        COUNT(*) AS monthly_transaction_count
    FROM transactions
    GROUP BY user_id, DATE_FORMAT(txn_time, '%Y-%m')
),
user_monthly_statistics AS (
    SELECT
        user_id,
        AVG(monthly_transaction_count) AS average_monthly_transactions,
        MAX(monthly_transaction_count) AS peak_monthly_transactions
    FROM monthly_user_activity
    GROUP BY user_id
)
SELECT
    user_id,
    ROUND(average_monthly_transactions, 2) AS average_monthly_transactions,
    peak_monthly_transactions,
    ROUND(
        peak_monthly_transactions / average_monthly_transactions,
        2
    ) AS peak_to_average_ratio
FROM user_monthly_statistics
WHERE peak_monthly_transactions >= 20
  AND peak_monthly_transactions >= 5 * average_monthly_transactions
ORDER BY peak_to_average_ratio DESC, peak_monthly_transactions DESC;

-- Findings after execution:
-- Flagged users: 3
-- Examples:
-- User 14517 - Average: 8.00, peak: 41, ratio: 5.13
-- User 14504 - Average: 8.83, peak: 45, ratio: 5.09
-- User 14528 - Average: 7.67, peak: 39, ratio: 5.09
-- Note: The brief's expected guide is approximately 35-45 users.
-- The actual exported result contains 3 users. This query calculates
-- the average across months in which each user transacted, excluding
-- zero-transaction months. The result is documented as executed;
-- the expected-count discrepancy should be confirmed with the instructor.

-- ---------------------------------------------------------------------
-- PATTERN 12: GEOGRAPHIC IMPOSSIBILITY
-- Signature: Consecutive transactions by one user occur in different
-- cities within 60 minutes.
-- Expected guide from brief: exactly 15 users.
-- ---------------------------------------------------------------------

WITH ordered_locations AS (
    SELECT
        user_id,
        txn_id,
        txn_time,
        city,
        LAG(txn_time) OVER (
            PARTITION BY user_id
            ORDER BY txn_time, txn_id
        ) AS previous_txn_time,
        LAG(city) OVER (
            PARTITION BY user_id
            ORDER BY txn_time, txn_id
        ) AS previous_city
    FROM transactions
)
SELECT
    user_id,
    previous_city,
    city AS current_city,
    previous_txn_time,
    txn_time AS current_txn_time,
    TIMESTAMPDIFF(MINUTE, previous_txn_time, txn_time) AS minutes_between
FROM ordered_locations
WHERE previous_txn_time IS NOT NULL
  AND previous_city <> city
  AND TIMESTAMPDIFF(MINUTE, previous_txn_time, txn_time) BETWEEN 0 AND 60
ORDER BY minutes_between, user_id, current_txn_time;

-- Findings after execution:
-- Flagged transaction pairs: 80
-- Distinct flagged users: 15
-- Examples:
-- User 14750 - Visakhapatnam to Delhi in 1 minute
-- User 14745 - Surat to Thiruvananthapuram in 9 minutes
-- User 14745 - Nagpur to Visakhapatnam in 15 minutes

-- =====================================================================
-- END OF REDFLAG FRAUD DETECTION SUBMISSION
-- =====================================================================
