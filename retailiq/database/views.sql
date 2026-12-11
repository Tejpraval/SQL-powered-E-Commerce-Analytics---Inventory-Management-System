-- ============================================================================
-- RetailIQ – Retail Business Intelligence & Inventory Analytics System
-- File: database/views.sql
-- Purpose: Creates analytical views for reporting and dashboard consumption.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. View: sales_summary
-- Denormalized line-item sales view excluding Cancelled orders.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW sales_summary AS
SELECT
    o.order_id,
    o.order_date,
    DATE_TRUNC('month', o.order_date)::DATE AS sales_month,
    o.order_status,
    c.customer_id,
    c.full_name                             AS customer_name,
    c.city                                  AS customer_city,
    cat.category_id,
    cat.category_name,
    p.product_id,
    p.product_name,
    oi.quantity,
    oi.unit_price,
    (oi.quantity * oi.unit_price)           AS line_total
FROM orders o
INNER JOIN customers c    ON o.customer_id = c.customer_id
INNER JOIN order_items oi ON o.order_id = oi.order_id
INNER JOIN products p     ON oi.product_id = p.product_id
INNER JOIN categories cat ON p.category_id = cat.category_id
WHERE o.order_status <> 'Cancelled';

-- ----------------------------------------------------------------------------
-- 2. View: product_inventory_status
-- Real-time inventory health, valuation, and historical units sold per SKU.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW product_inventory_status AS
SELECT
    p.product_id,
    p.product_name,
    cat.category_name,
    p.price,
    p.stock_quantity,
    ROUND(p.price * p.stock_quantity, 2) AS inventory_value,
    COALESCE(SUM(CASE WHEN o.order_status <> 'Cancelled' THEN oi.quantity ELSE 0 END), 0) AS total_units_sold,
    CASE
        WHEN p.stock_quantity = 0  THEN 'Out of Stock'
        WHEN p.stock_quantity <= 5 THEN 'Critical'
        WHEN p.stock_quantity <= 10 THEN 'Low Stock'
        ELSE 'In Stock'
    END AS stock_status
FROM products p
INNER JOIN categories cat ON p.category_id = cat.category_id
LEFT JOIN order_items oi  ON p.product_id = oi.product_id
LEFT JOIN orders o        ON oi.order_id = o.order_id
GROUP BY p.product_id, p.product_name, cat.category_name, p.price, p.stock_quantity;
