-- ============================================================================
-- RetailIQ – Retail Business Intelligence & Inventory Analytics System
-- File: database/business_queries.sql
-- Purpose: 30 meaningful business queries demonstrating Basic SQL,
--          Aggregations, Joins, Advanced SQL, and Business Intelligence.
-- Note: Revenue calculations consistently exclude 'Cancelled' orders.
-- ============================================================================

-- ============================================================================
-- SECTION A: BASIC SQL (SELECT, WHERE, ORDER BY, DISTINCT, LIMIT)
-- ============================================================================

-- Q1: List all distinct cities where RetailIQ customers reside, sorted A-Z.
SELECT DISTINCT
    city
FROM customers
ORDER BY city ASC;

-- Q2: Retrieve products priced above $50 that are currently in stock, highest price first.
SELECT
    product_id,
    product_name,
    price,
    stock_quantity
FROM products
WHERE price > 50.00
  AND stock_quantity > 0
ORDER BY price DESC;

-- Q3: Show the 10 most recent non-cancelled orders.
SELECT
    order_id,
    customer_id,
    order_date,
    order_status
FROM orders
WHERE order_status <> 'Cancelled'
ORDER BY order_date DESC
LIMIT 10;

-- Q4: Find all customers who registered in 2025.
SELECT
    customer_id,
    full_name,
    email,
    city,
    registration_date
FROM customers
WHERE registration_date >= DATE '2025-01-01'
ORDER BY registration_date ASC;

-- Q5: List the top 5 most expensive products in the catalog.
SELECT
    product_id,
    product_name,
    price,
    stock_quantity
FROM products
ORDER BY price DESC
LIMIT 5;

-- ============================================================================
-- SECTION B: AGGREGATIONS (COUNT, SUM, AVG, MIN, MAX, GROUP BY, HAVING)
-- ============================================================================

-- Q6: Count the number of orders by order_status.
SELECT
    order_status,
    COUNT(*) AS order_count
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;

-- Q7: Calculate product price statistics (count, min, max, avg) per category.
SELECT
    c.category_name,
    COUNT(p.product_id)              AS product_count,
    MIN(p.price)                     AS min_price,
    MAX(p.price)                     AS max_price,
    ROUND(AVG(p.price), 2)           AS avg_price,
    SUM(p.stock_quantity)            AS total_units_in_stock
FROM categories c
LEFT JOIN products p ON c.category_id = p.category_id
GROUP BY c.category_name
ORDER BY avg_price DESC;

-- Q8: Find cities with at least 3 registered customers.
SELECT
    city,
    COUNT(*) AS customer_count
FROM customers
GROUP BY city
HAVING COUNT(*) >= 3
ORDER BY customer_count DESC, city ASC;

-- Q9: Identify orders containing 3 or more distinct line items (excluding cancelled).
SELECT
    o.order_id,
    o.order_date,
    o.order_status,
    COUNT(oi.order_item_id)          AS distinct_items,
    SUM(oi.quantity)                 AS total_units,
    SUM(oi.quantity * oi.unit_price) AS order_total
FROM orders o
INNER JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status <> 'Cancelled'
GROUP BY o.order_id, o.order_date, o.order_status
HAVING COUNT(oi.order_item_id) >= 3
ORDER BY order_total DESC;

-- Q10: Calculate total inventory valuation (stock_quantity * price) across all products.
SELECT
    COUNT(*)                              AS total_skus,
    SUM(stock_quantity)                   AS total_units,
    ROUND(SUM(price * stock_quantity), 2) AS total_inventory_value
FROM products;

-- ============================================================================
-- SECTION C: JOINS (INNER JOIN, LEFT JOIN, MULTIPLE TABLE JOINS)
-- ============================================================================

-- Q11: Full order line-item breakdown joining customers, orders, order_items, products, and categories.
SELECT
    o.order_id,
    o.order_date::DATE               AS order_date,
    c.full_name                      AS customer_name,
    c.city,
    cat.category_name,
    p.product_name,
    oi.quantity,
    oi.unit_price,
    (oi.quantity * oi.unit_price)    AS line_total,
    o.order_status
FROM orders o
INNER JOIN customers c    ON o.customer_id = c.customer_id
INNER JOIN order_items oi ON o.order_id = oi.order_id
INNER JOIN products p     ON oi.product_id = p.product_id
INNER JOIN categories cat ON p.category_id = cat.category_id
ORDER BY o.order_date DESC, o.order_id DESC
LIMIT 25;

-- Q12: List all products and their total units sold (including products with 0 sales via LEFT JOIN).
SELECT
    p.product_id,
    p.product_name,
    cat.category_name,
    COALESCE(SUM(CASE WHEN o.order_status <> 'Cancelled' THEN oi.quantity ELSE 0 END), 0) AS units_sold
FROM products p
INNER JOIN categories cat ON p.category_id = cat.category_id
LEFT JOIN order_items oi  ON p.product_id = oi.product_id
LEFT JOIN orders o        ON oi.order_id = o.order_id
GROUP BY p.product_id, p.product_name, cat.category_name
ORDER BY units_sold ASC, p.product_name ASC;

-- Q13: City-wise revenue and order count (multi-table join).
SELECT
    c.city,
    COUNT(DISTINCT o.order_id)               AS total_orders,
    COUNT(DISTINCT c.customer_id)            AS ordering_customers,
    COALESCE(SUM(oi.quantity * oi.unit_price), 0.00) AS total_revenue
FROM customers c
INNER JOIN orders o       ON c.customer_id = o.customer_id
INNER JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status <> 'Cancelled'
GROUP BY c.city
ORDER BY total_revenue DESC;

-- Q14: Customer order summary showing every customer including non-buyers (LEFT JOIN).
SELECT
    c.customer_id,
    c.full_name,
    c.city,
    COUNT(DISTINCT CASE WHEN o.order_status <> 'Cancelled' THEN o.order_id END) AS valid_orders,
    COALESCE(SUM(CASE WHEN o.order_status <> 'Cancelled' THEN oi.quantity * oi.unit_price ELSE 0 END), 0.00) AS total_spent
FROM customers c
LEFT JOIN orders o        ON c.customer_id = o.customer_id
LEFT JOIN order_items oi  ON o.order_id = oi.order_id
GROUP BY c.customer_id, c.full_name, c.city
ORDER BY total_spent DESC, c.full_name ASC;

-- ============================================================================
-- SECTION D: ADVANCED SQL (Subqueries, CTEs, CASE, Window Functions, Dates)
-- ============================================================================

-- Q15: Subquery – Find products priced higher than the overall average product price.
SELECT
    product_id,
    product_name,
    price,
    ROUND(price - (SELECT AVG(price) FROM products), 2) AS diff_from_avg
FROM products
WHERE price > (SELECT AVG(price) FROM products)
ORDER BY price DESC;

-- Q16: CTE + CASE – Segment customers into spending tiers (VIP, Regular, Occasional, No Orders).
WITH customer_spending AS (
    SELECT
        c.customer_id,
        c.full_name,
        c.city,
        COUNT(DISTINCT CASE WHEN o.order_status <> 'Cancelled' THEN o.order_id END) AS order_count,
        COALESCE(SUM(CASE WHEN o.order_status <> 'Cancelled' THEN oi.quantity * oi.unit_price ELSE 0 END), 0.00) AS total_spent
    FROM customers c
    LEFT JOIN orders o       ON c.customer_id = o.customer_id
    LEFT JOIN order_items oi ON o.order_id = oi.order_id
    GROUP BY c.customer_id, c.full_name, c.city
)
SELECT
    customer_id,
    full_name,
    city,
    order_count,
    total_spent,
    CASE
        WHEN total_spent >= 800 THEN 'VIP'
        WHEN total_spent >= 350 THEN 'Regular'
        WHEN total_spent > 0    THEN 'Occasional'
        ELSE 'No Orders'
    END AS customer_segment
FROM customer_spending
ORDER BY total_spent DESC;

-- Q17: Window Functions (RANK, DENSE_RANK) – Rank products by revenue within each category.
WITH product_revenue AS (
    SELECT
        cat.category_name,
        p.product_name,
        COALESCE(SUM(oi.quantity * oi.unit_price), 0.00) AS revenue
    FROM products p
    INNER JOIN categories cat ON p.category_id = cat.category_id
    LEFT JOIN order_items oi  ON p.product_id = oi.product_id
    LEFT JOIN orders o        ON oi.order_id = o.order_id AND o.order_status <> 'Cancelled'
    GROUP BY cat.category_name, p.product_name
)
SELECT
    category_name,
    product_name,
    revenue,
    RANK() OVER (PARTITION BY category_name ORDER BY revenue DESC)       AS category_rank,
    DENSE_RANK() OVER (ORDER BY revenue DESC)                          AS overall_dense_rank
FROM product_revenue
ORDER BY category_name ASC, category_rank ASC;

-- Q18: Window Function (ROW_NUMBER) – Find each customer's most recent non-cancelled order.
WITH ranked_orders AS (
    SELECT
        c.customer_id,
        c.full_name,
        o.order_id,
        o.order_date,
        o.order_status,
        ROW_NUMBER() OVER (PARTITION BY c.customer_id ORDER BY o.order_date DESC) AS rn
    FROM customers c
    INNER JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status <> 'Cancelled'
)
SELECT
    customer_id,
    full_name,
    order_id   AS latest_order_id,
    order_date AS latest_order_date,
    order_status
FROM ranked_orders
WHERE rn = 1
ORDER BY latest_order_date DESC;

-- Q19: Date-Based Analysis – Quarterly revenue and order volume comparison.
SELECT
    EXTRACT(YEAR FROM o.order_date)::INT    AS sales_year,
    EXTRACT(QUARTER FROM o.order_date)::INT AS sales_quarter,
    COUNT(DISTINCT o.order_id)              AS total_orders,
    SUM(oi.quantity)                        AS total_units_sold,
    SUM(oi.quantity * oi.unit_price)        AS quarterly_revenue
FROM orders o
INNER JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status <> 'Cancelled'
GROUP BY sales_year, sales_quarter
ORDER BY sales_year ASC, sales_quarter ASC;

-- Q20: Running cumulative revenue over time by month (Window SUM).
WITH monthly_sales AS (
    SELECT
        DATE_TRUNC('month', o.order_date)::DATE AS sales_month,
        SUM(oi.quantity * oi.unit_price)        AS monthly_revenue
    FROM orders o
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status <> 'Cancelled'
    GROUP BY DATE_TRUNC('month', o.order_date)
)
SELECT
    TO_CHAR(sales_month, 'YYYY-MM')                             AS month,
    monthly_revenue,
    SUM(monthly_revenue) OVER (ORDER BY sales_month ASC)        AS cumulative_revenue
FROM monthly_sales
ORDER BY sales_month ASC;

-- ============================================================================
-- SECTION E: BUSINESS INTELLIGENCE KPIs & INSIGHTS
-- ============================================================================

-- Q21: Total Revenue, Total Valid Orders, Total Units Sold, and Cancelled Order Rate.
SELECT
    COUNT(DISTINCT CASE WHEN o.order_status <> 'Cancelled' THEN o.order_id END) AS valid_orders,
    COUNT(DISTINCT CASE WHEN o.order_status = 'Cancelled'  THEN o.order_id END) AS cancelled_orders,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN o.order_status = 'Cancelled' THEN o.order_id END)
        / NULLIF(COUNT(DISTINCT o.order_id), 0), 2
    ) AS cancellation_rate_pct,
    COALESCE(SUM(CASE WHEN o.order_status <> 'Cancelled' THEN oi.quantity ELSE 0 END), 0) AS total_units_sold,
    COALESCE(SUM(CASE WHEN o.order_status <> 'Cancelled' THEN oi.quantity * oi.unit_price ELSE 0 END), 0.00) AS total_revenue
FROM orders o
LEFT JOIN order_items oi ON o.order_id = oi.order_id;

-- Q22: Monthly Revenue Trends with Month-over-Month (MoM) Growth %.
WITH monthly_rev AS (
    SELECT
        DATE_TRUNC('month', o.order_date)::DATE AS month_start,
        COUNT(DISTINCT o.order_id)              AS orders_count,
        SUM(oi.quantity * oi.unit_price)        AS revenue
    FROM orders o
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status <> 'Cancelled'
    GROUP BY DATE_TRUNC('month', o.order_date)
)
SELECT
    TO_CHAR(month_start, 'YYYY-MM') AS sales_month,
    orders_count,
    revenue,
    LAG(revenue) OVER (ORDER BY month_start) AS prev_month_revenue,
    ROUND(
        100.0 * (revenue - LAG(revenue) OVER (ORDER BY month_start))
        / NULLIF(LAG(revenue) OVER (ORDER BY month_start), 0), 2
    ) AS mom_growth_pct
FROM monthly_rev
ORDER BY month_start ASC;

-- Q23: Top 10 Best-Selling Products (by revenue and units sold).
SELECT
    p.product_id,
    p.product_name,
    cat.category_name,
    SUM(oi.quantity)                 AS total_units_sold,
    SUM(oi.quantity * oi.unit_price) AS total_revenue
FROM order_items oi
INNER JOIN orders o       ON oi.order_id = o.order_id
INNER JOIN products p     ON oi.product_id = p.product_id
INNER JOIN categories cat ON p.category_id = cat.category_id
WHERE o.order_status <> 'Cancelled'
GROUP BY p.product_id, p.product_name, cat.category_name
ORDER BY total_revenue DESC, total_units_sold DESC
LIMIT 10;

-- Q24: Top 5 Customers by Total Spending.
SELECT
    c.customer_id,
    c.full_name,
    c.email,
    c.city,
    COUNT(DISTINCT o.order_id)       AS orders_placed,
    SUM(oi.quantity * oi.unit_price) AS total_spending
FROM customers c
INNER JOIN orders o       ON c.customer_id = o.customer_id
INNER JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status <> 'Cancelled'
GROUP BY c.customer_id, c.full_name, c.email, c.city
ORDER BY total_spending DESC
LIMIT 5;

-- Q25: Category-Wise Revenue & Average Item Value.
SELECT
    cat.category_name,
    COUNT(DISTINCT o.order_id)       AS orders_containing_category,
    SUM(oi.quantity)                 AS units_sold,
    SUM(oi.quantity * oi.unit_price) AS category_revenue,
    ROUND(AVG(oi.unit_price), 2)     AS avg_selling_price
FROM categories cat
INNER JOIN products p     ON cat.category_id = p.category_id
INNER JOIN order_items oi ON p.product_id = oi.product_id
INNER JOIN orders o       ON oi.order_id = o.order_id
WHERE o.order_status <> 'Cancelled'
GROUP BY cat.category_name
ORDER BY category_revenue DESC;

-- Q26: Average Order Value (AOV) overall and by order status.
WITH order_totals AS (
    SELECT
        o.order_id,
        o.order_status,
        SUM(oi.quantity * oi.unit_price) AS order_value
    FROM orders o
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status <> 'Cancelled'
    GROUP BY o.order_id, o.order_status
)
SELECT
    ROUND(AVG(order_value), 2) AS overall_aov,
    ROUND(MIN(order_value), 2) AS min_order_value,
    ROUND(MAX(order_value), 2) AS max_order_value
FROM order_totals;

-- Q27: Products with Low Inventory (stock_quantity <= 10), categorized by urgency.
SELECT
    p.product_id,
    p.product_name,
    cat.category_name,
    p.stock_quantity,
    p.price,
    CASE
        WHEN p.stock_quantity = 0 THEN 'Out of Stock'
        WHEN p.stock_quantity <= 5 THEN 'Critical'
        ELSE 'Low Stock'
    END AS restock_urgency
FROM products p
INNER JOIN categories cat ON p.category_id = cat.category_id
WHERE p.stock_quantity <= 10
ORDER BY p.stock_quantity ASC, p.product_name ASC;

-- Q28: Customers Who Have Never Ordered.
SELECT
    c.customer_id,
    c.full_name,
    c.email,
    c.city,
    c.registration_date
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL
ORDER BY c.registration_date ASC;

-- Q29: Repeat Customer Analysis (customers with >= 2 non-cancelled orders).
WITH customer_orders AS (
    SELECT
        c.customer_id,
        c.full_name,
        c.city,
        COUNT(DISTINCT o.order_id) AS valid_orders,
        MIN(o.order_date)::DATE    AS first_order_date,
        MAX(o.order_date)::DATE    AS last_order_date
    FROM customers c
    INNER JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status <> 'Cancelled'
    GROUP BY c.customer_id, c.full_name, c.city
)
SELECT
    customer_id,
    full_name,
    city,
    valid_orders,
    first_order_date,
    last_order_date,
    (last_order_date - first_order_date) AS active_span_days
FROM customer_orders
WHERE valid_orders >= 2
ORDER BY valid_orders DESC, active_span_days DESC;

-- Q30: Revenue Contribution Percentage by Product Category.
WITH category_rev AS (
    SELECT
        cat.category_name,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM categories cat
    INNER JOIN products p     ON cat.category_id = p.category_id
    INNER JOIN order_items oi ON p.product_id = oi.product_id
    INNER JOIN orders o       ON oi.order_id = o.order_id
    WHERE o.order_status <> 'Cancelled'
    GROUP BY cat.category_name
)
SELECT
    category_name,
    revenue,
    ROUND(100.0 * revenue / NULLIF(SUM(revenue) OVER (), 0), 2) AS revenue_share_pct
FROM category_rev
ORDER BY revenue DESC;
