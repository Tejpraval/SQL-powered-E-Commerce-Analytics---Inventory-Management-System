# RetailIQ – Advanced SQL Query Explanations

This guide explains the purpose and mechanics of the advanced SQL and Business Intelligence queries (`Q15`–`Q30`) in [business_queries.sql](../database/business_queries.sql) in plain language.

---

## Section D: Advanced SQL

### Q15: Above-Average Priced Products (Scalar Subquery)
- **What it answers:** Which products are priced higher than the store's overall average catalog price, and by how much?
- **How it works:** A scalar subquery `(SELECT AVG(price) FROM products)` computes the single average price across all 40 products. The outer query filters for products above that threshold and subtracts the average to show the price premium.

### Q16: Customer Spending Segmentation (CTE + `CASE`)
- **What it answers:** How do customers distribute across spending tiers (`VIP`, `Regular`, `Occasional`, `No Orders`)?
- **How it works:** A Common Table Expression (`customer_spending`) first aggregates valid (non-cancelled) orders and total spend per customer using `LEFT JOIN` so non-buyers are included. The main query then maps `total_spent` into business-friendly segments using `CASE`.

### Q17: Product Revenue Ranking Within Categories (`RANK` & `DENSE_RANK`)
- **What it answers:** Which products are the top performers inside each category, and how do they rank overall?
- **How it works:** After computing each product's revenue in a CTE, `RANK() OVER (PARTITION BY category_name ORDER BY revenue DESC)` resets the ranking for every category, while `DENSE_RANK() OVER (ORDER BY revenue DESC)` ranks all 40 products globally without gaps on ties.

### Q18: Most Recent Order per Customer (`ROW_NUMBER`)
- **What it answers:** When did each active customer last place a valid order?
- **How it works:** `ROW_NUMBER() OVER (PARTITION BY c.customer_id ORDER BY o.order_date DESC)` numbers each customer's orders from newest (`1`) to oldest. Filtering `WHERE rn = 1` returns only the latest order per customer.

### Q19: Quarterly Revenue & Order Volume (`EXTRACT`)
- **What it answers:** How do order counts, units sold, and revenue compare across quarters?
- **How it works:** `EXTRACT(YEAR ...)` and `EXTRACT(QUARTER ...)` group order activity into calendar quarters while excluding `'Cancelled'` orders.

### Q20: Cumulative Monthly Revenue (Running `SUM` Window)
- **What it answers:** How does total revenue accumulate month over month throughout the year?
- **How it works:** A CTE aggregates revenue by `DATE_TRUNC('month', o.order_date)`. Then `SUM(monthly_revenue) OVER (ORDER BY sales_month ASC)` computes a running total from January through December.

---

## Section E: Business Intelligence

### Q21: Core Sales & Cancellation KPIs
- **What it answers:** What are our overall valid orders, cancelled orders, cancellation rate (%), total units sold, and net revenue?
- **How it works:** Conditional aggregation (`COUNT(DISTINCT CASE WHEN ... END)`) separates valid vs. cancelled orders in a single scan, using `NULLIF(..., 0)` to guard against division-by-zero.

### Q22: Monthly Revenue Trends & MoM Growth % (`LAG`)
- **What it answers:** How much did revenue grow or decline each month compared to the previous month?
- **How it works:** `LAG(revenue) OVER (ORDER BY month_start)` fetches the prior month's revenue onto the current row so the percentage change can be calculated cleanly.

### Q23: Top 10 Best-Selling Products
- **What it answers:** Which 10 products generate the highest revenue (and units sold)?
- **How it works:** Joins `order_items`, `orders`, `products`, and `categories`, filters out `'Cancelled'` orders, sums `quantity * unit_price`, and limits to the top 10.

### Q24: Top 5 Customers by Spending
- **What it answers:** Who are our 5 highest-spending customers?
- **How it works:** Aggregates valid order counts and spending per customer, sorted descending with `LIMIT 5`.

### Q25: Category-Wise Revenue & Average Selling Price
- **What it answers:** How much revenue and unit volume does each product category drive?
- **How it works:** Groups valid order line items by `category_name` to compare total revenue, units sold, and average unit price.

### Q26: Average Order Value (AOV)
- **What it answers:** What is the average, minimum, and maximum dollar value of a valid order?
- **How it works:** A CTE first computes the total value of each order (`SUM(quantity * unit_price)`), and the outer query takes `AVG`, `MIN`, and `MAX` across those order totals.

### Q27: Low Inventory Alerts (`CASE`)
- **What it answers:** Which products have `<= 10` units in stock and need urgent restocking?
- **How it works:** Filters `stock_quantity <= 10` and classifies urgency into `Out of Stock` (`0`), `Critical` (`1–5`), and `Low Stock` (`6–10`).

### Q28: Customers Who Have Never Ordered (Anti-Join)
- **What it answers:** Which registered customers have not placed any order yet?
- **How it works:** Uses a `LEFT JOIN` from `customers` to `orders` and filters `WHERE o.order_id IS NULL`.

### Q29: Repeat Customer Analysis
- **What it answers:** Which customers have placed 2 or more valid orders, and over how many days have they been active?
- **How it works:** Aggregates valid orders per customer, filters `valid_orders >= 2`, and subtracts `first_order_date` from `last_order_date` to measure retention span.

### Q30: Revenue Contribution % by Category (Window Total)
- **What it answers:** What percentage of total company revenue comes from each category?
- **How it works:** `SUM(revenue) OVER ()` computes the grand total across all categories without collapsing rows, allowing each category's share to be expressed as a percentage.
