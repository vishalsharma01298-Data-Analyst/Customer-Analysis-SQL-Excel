-- =====================================================================
-- Project: Customer & Sales Performance Analysis (SQL)
-- Author: Vishal Sharma
-- Description: Real-world SQL queries covering Joins, CTEs, Window
--              Functions, Cohort/Repeat Analysis, and KPI Tracking.
-- Table Name: customer_sales (loaded from customer_sales_dataset.csv)
-- =====================================================================

-- 1. Overall Business KPI Summary (Excluding Cancelled Orders)
SELECT
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT customer_id) AS active_customers,
    SUM(quantity) AS total_units_sold,
    ROUND(SUM(net_amount), 2) AS total_net_revenue,
    ROUND(AVG(net_amount), 2) AS avg_order_value
FROM customer_sales
WHERE order_status <> 'Cancelled';

-- 2. Monthly Revenue & Month-over-Month (MoM) Growth % using LAG()
WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(order_date, '%Y-%m') AS sales_month,
        ROUND(SUM(net_amount), 2) AS revenue
    FROM customer_sales
    WHERE order_status <> 'Cancelled'
    GROUP BY DATE_FORMAT(order_date, '%Y-%m')
)
SELECT
    sales_month,
    revenue,
    LAG(revenue) OVER (ORDER BY sales_month) AS prev_month_revenue,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY sales_month)) * 100.0 /
        NULLIF(LAG(revenue) OVER (ORDER BY sales_month), 0),
        2
    ) AS mom_growth_pct
FROM monthly_sales
ORDER BY sales_month;

-- 3. Top 3 Customers in Each Region using DENSE_RANK()
WITH customer_region_rev AS (
    SELECT
        region,
        customer_id,
        customer_name,
        ROUND(SUM(net_amount), 2) AS total_revenue
    FROM customer_sales
    WHERE order_status <> 'Cancelled'
    GROUP BY region, customer_id, customer_name
),
ranked_customers AS (
    SELECT
        *,
        DENSE_RANK() OVER (PARTITION BY region ORDER BY total_revenue DESC) AS rnk
    FROM customer_region_rev
)
SELECT region, rnk, customer_id, customer_name, total_revenue
FROM ranked_customers
WHERE rnk <= 3
ORDER BY region, rnk;

-- 4. Repeat vs. One-Time Customers Analysis
WITH customer_order_counts AS (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id) AS order_count,
        SUM(net_amount) AS lifetime_value
    FROM customer_sales
    WHERE order_status <> 'Cancelled'
    GROUP BY customer_id
)
SELECT
    CASE WHEN order_count > 1 THEN 'Repeat Customer' ELSE 'One-Time Customer' END AS customer_type,
    COUNT(customer_id) AS total_customers,
    ROUND(SUM(lifetime_value), 2) AS total_revenue,
    ROUND(AVG(lifetime_value), 2) AS avg_ltv
FROM customer_order_counts
GROUP BY CASE WHEN order_count > 1 THEN 'Repeat Customer' ELSE 'One-Time Customer' END;

-- 5. Running Total (Cumulative Revenue) by Order Date
SELECT
    order_date,
    ROUND(SUM(net_amount), 2) AS daily_revenue,
    ROUND(SUM(SUM(net_amount)) OVER (ORDER BY order_date), 2) AS cumulative_revenue
FROM customer_sales
WHERE order_status <> 'Cancelled'
GROUP BY order_date
ORDER BY order_date;

-- 6. Days Between Consecutive Orders per Customer (Churn / Frequency Check)
WITH order_gaps AS (
    SELECT
        customer_id,
        order_id,
        order_date,
        LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date) AS prev_order_date
    FROM customer_sales
    WHERE order_status <> 'Cancelled'
)
SELECT
    customer_id,
    order_id,
    order_date,
    prev_order_date,
    DATEDIFF(order_date, prev_order_date) AS days_since_last_order
FROM order_gaps
WHERE prev_order_date IS NOT NULL
ORDER BY customer_id, order_date;

-- 7. On-Time vs. Delayed Delivery Performance by Region (OTD KPI)
SELECT
    region,
    COUNT(*) AS total_non_cancelled_orders,
    SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END) AS on_time_orders,
    SUM(CASE WHEN order_status = 'Delayed' THEN 1 ELSE 0 END) AS delayed_orders,
    ROUND(
        SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS on_time_delivery_pct
FROM customer_sales
WHERE order_status <> 'Cancelled'
GROUP BY region
ORDER BY on_time_delivery_pct DESC;

-- 8. Category & Channel Revenue Contribution (% of Total)
SELECT
    category,
    channel,
    ROUND(SUM(net_amount), 2) AS revenue,
    ROUND(
        SUM(net_amount) * 100.0 / SUM(SUM(net_amount)) OVER (),
        2
    ) AS pct_of_total_revenue
FROM customer_sales
WHERE order_status <> 'Cancelled'
GROUP BY category, channel
ORDER BY revenue DESC;

-- 9. High-Value Discount Impact Analysis
SELECT
    CASE
        WHEN discount_pct = 0 THEN 'No Discount'
        WHEN discount_pct <= 0.05 THEN 'Low (5%)'
        WHEN discount_pct <= 0.10 THEN 'Medium (10%)'
        ELSE 'High (15%)'
    END AS discount_band,
    COUNT(order_id) AS orders,
    ROUND(SUM(gross_amount), 2) AS gross_revenue,
    ROUND(SUM(net_amount), 2) AS net_revenue,
    ROUND(SUM(gross_amount - net_amount), 2) AS total_discount_given
FROM customer_sales
WHERE order_status <> 'Cancelled'
GROUP BY 1
ORDER BY total_discount_given DESC;

-- 10. Inactive / At-Risk Customers (No Order in Last 90 Days from Dataset Max Date)
WITH max_dt AS (
    SELECT MAX(order_date) AS latest_date FROM customer_sales
),
cust_last_order AS (
    SELECT
        customer_id,
        customer_name,
        region,
        MAX(order_date) AS last_order_date
    FROM customer_sales
    WHERE order_status <> 'Cancelled'
    GROUP BY customer_id, customer_name, region
)
SELECT
    c.customer_id,
    c.customer_name,
    c.region,
    c.last_order_date,
    DATEDIFF(m.latest_date, c.last_order_date) AS days_inactive
FROM cust_last_order c
CROSS JOIN max_dt m
WHERE DATEDIFF(m.latest_date, c.last_order_date) > 90
ORDER BY days_inactive DESC;