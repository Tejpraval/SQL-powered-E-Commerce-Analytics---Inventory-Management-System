-- ============================================================================
-- RetailIQ – Retail Business Intelligence & Inventory Analytics System
-- File: database/schema.sql
-- Purpose: Defines the relational schema, constraints, and indexes for retailiq
--
-- Usage:
--   CREATE DATABASE retailiq;
--   \c retailiq
--   \i database/schema.sql
-- ============================================================================

-- Clean slate for idempotent re-execution
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS categories CASCADE;
DROP TABLE IF EXISTS customers CASCADE;

-- ----------------------------------------------------------------------------
-- 1. Customers
-- ----------------------------------------------------------------------------
CREATE TABLE customers (
    customer_id       SERIAL PRIMARY KEY,
    full_name         VARCHAR(100) NOT NULL,
    email             VARCHAR(150) NOT NULL UNIQUE,
    city              VARCHAR(80)  NOT NULL,
    registration_date DATE         NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT chk_customers_email_format CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
);

-- ----------------------------------------------------------------------------
-- 2. Categories
-- ----------------------------------------------------------------------------
CREATE TABLE categories (
    category_id   SERIAL PRIMARY KEY,
    category_name VARCHAR(80) NOT NULL UNIQUE
);

-- ----------------------------------------------------------------------------
-- 3. Products
-- ----------------------------------------------------------------------------
CREATE TABLE products (
    product_id     SERIAL PRIMARY KEY,
    product_name   VARCHAR(150)   NOT NULL,
    category_id    INTEGER        NOT NULL,
    price          NUMERIC(10, 2) NOT NULL,
    stock_quantity INTEGER        NOT NULL DEFAULT 0,
    CONSTRAINT fk_products_category
        FOREIGN KEY (category_id) REFERENCES categories (category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_products_price_positive CHECK (price > 0),
    CONSTRAINT chk_products_stock_non_negative CHECK (stock_quantity >= 0)
);

-- ----------------------------------------------------------------------------
-- 4. Orders
-- ----------------------------------------------------------------------------
CREATE TABLE orders (
    order_id       SERIAL PRIMARY KEY,
    customer_id    INTEGER     NOT NULL,
    order_date     TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    order_status   VARCHAR(20) NOT NULL DEFAULT 'Pending',
    stock_deducted BOOLEAN     NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_orders_customer
        FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_orders_status
        CHECK (order_status IN ('Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled'))
);

-- ----------------------------------------------------------------------------
-- 5. Order Items
-- ----------------------------------------------------------------------------
CREATE TABLE order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id      INTEGER        NOT NULL,
    product_id    INTEGER        NOT NULL,
    quantity      INTEGER        NOT NULL,
    unit_price    NUMERIC(10, 2) NOT NULL,
    CONSTRAINT fk_order_items_order
        FOREIGN KEY (order_id) REFERENCES orders (order_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_order_items_product
        FOREIGN KEY (product_id) REFERENCES products (product_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_order_items_order_product UNIQUE (order_id, product_id),
    CONSTRAINT chk_order_items_quantity_positive CHECK (quantity > 0),
    CONSTRAINT chk_order_items_unit_price_positive CHECK (unit_price > 0)
);

-- ----------------------------------------------------------------------------
-- Indexes for Analytical & Transactional Performance
-- ----------------------------------------------------------------------------
CREATE INDEX idx_customers_city          ON customers (city);
CREATE INDEX idx_products_category_id    ON products (category_id);
CREATE INDEX idx_products_stock_quantity ON products (stock_quantity);
CREATE INDEX idx_orders_customer_id      ON orders (customer_id);
CREATE INDEX idx_orders_date_status      ON orders (order_date, order_status);
CREATE INDEX idx_order_items_order_id    ON order_items (order_id);
CREATE INDEX idx_order_items_product_id  ON order_items (product_id);
