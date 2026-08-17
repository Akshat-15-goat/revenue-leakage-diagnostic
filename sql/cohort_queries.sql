-- ============================================================
-- Revenue Leakage Diagnostic — SQL layer
-- Executed against the real Olist Brazilian E-Commerce dataset
-- (customers, orders, order_items, order_payments)
-- ============================================================

-- 1. Order-level revenue (payments joined to orders, delivered only)
CREATE VIEW IF NOT EXISTS order_revenue AS
SELECT
    o.order_id,
    o.customer_id,
    o.order_purchase_timestamp,
    SUM(p.payment_value) AS order_value
FROM orders o
JOIN order_payments p ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY o.order_id, o.customer_id, o.order_purchase_timestamp;

-- 2. Customer-level RFM base table
-- (unique_id used since Olist gives a new customer_id per order)
CREATE VIEW IF NOT EXISTS rfm_base AS
SELECT
    c.customer_unique_id,
    JULIANDAY('2018-10-17') - JULIANDAY(MAX(r.order_purchase_timestamp)) AS recency_days,
    COUNT(DISTINCT r.order_id) AS frequency,
    ROUND(SUM(r.order_value), 2) AS monetary_value
FROM order_revenue r
JOIN customers c ON r.customer_id = c.customer_id
GROUP BY c.customer_unique_id;

-- 3. At-risk cohort: above-average spend, but gone quiet (>180 days)
SELECT customer_unique_id, recency_days, frequency, monetary_value
FROM rfm_base
WHERE recency_days > 180
  AND monetary_value > (SELECT AVG(monetary_value) FROM rfm_base);

-- 4. Headline number — total revenue at risk
SELECT
    COUNT(*) AS at_risk_customers,
    ROUND(SUM(monetary_value), 2) AS revenue_at_risk,
    ROUND(100.0 * SUM(monetary_value) / (SELECT SUM(monetary_value) FROM rfm_base), 2) AS pct_of_total_revenue
FROM rfm_base
WHERE recency_days > 180
  AND monetary_value > (SELECT AVG(monetary_value) FROM rfm_base);
