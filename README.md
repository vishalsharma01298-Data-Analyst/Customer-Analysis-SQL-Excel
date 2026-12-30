# # Customer & Sales Performance Analysis (SQL)

This project demonstrates end-to-end customer and sales analytics using SQL on a sample dataset of 150 orders across multiple regions, categories, and sales channels.

### Files in this Repository
* `customer_sales_dataset.csv` — Sample order-level dataset (customers, regions, segments, quantities, pricing, discounts, and delivery status).
* `customer_analysis_queries.sql` — 10 business-focused SQL queries solving real-world reporting problems.

### Key Analyses Covered
* **Business KPI Summary:** Total orders, active customers, net revenue, and average order value (AOV).
* **MoM Revenue Growth:** Month-over-month sales growth using `LAG()`.
* **Top Customers per Region:** Ranking top 3 customers per region using `DENSE_RANK()`.
* **Repeat vs. One-Time Customers:** Comparing customer count, lifetime value (LTV), and revenue share.
* **Cumulative Revenue:** Daily running total using window functions.
* **Order Frequency & Churn Risk:** Days between consecutive orders and identifying customers inactive for 90+ days.
* **OTD % by Region:** On-time vs. delayed delivery tracking.
* **Discount & Channel Impact:** Revenue contribution by category/channel and impact of discount bands.

### Tools Used
* **SQL** (CTEs, Window Functions, Aggregations, Date Functions)
* **Excel / CSV** (Dataset preparation)

### Dashboard Preview
![Customer Analysis Dashboard Preview](dashboard-preview.svg)
