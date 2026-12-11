# RetailIQ – Database Design & Architecture

## 1. Overview
`retailiq` is a normalized relational database (3NF) built in **PostgreSQL** to support retail sales analytics, customer segmentation, and real-time inventory management.

## 2. Entity-Relationship (ER) Diagram

```mermaid
erDiagram
    CATEGORIES ||--o{ PRODUCTS : "contains"
    CUSTOMERS ||--o{ ORDERS : "places"
    ORDERS ||--|{ ORDER_ITEMS : "includes"
    PRODUCTS ||--o{ ORDER_ITEMS : "referenced_in"

    CUSTOMERS {
        SERIAL customer_id PK
        VARCHAR(100) full_name "NOT NULL"
        VARCHAR(150) email "UNIQUE, NOT NULL"
        VARCHAR(80) city "NOT NULL"
        DATE registration_date "NOT NULL, DEFAULT CURRENT_DATE"
    }

    CATEGORIES {
        SERIAL category_id PK
        VARCHAR(80) category_name "UNIQUE, NOT NULL"
    }

    PRODUCTS {
        SERIAL product_id PK
        VARCHAR(150) product_name "NOT NULL"
        INTEGER category_id FK "NOT NULL"
        NUMERIC(10_2) price "CHECK (price > 0)"
        INTEGER stock_quantity "CHECK (stock_quantity >= 0)"
    }

    ORDERS {
        SERIAL order_id PK
        INTEGER customer_id FK "NOT NULL"
        TIMESTAMP order_date "NOT NULL, DEFAULT CURRENT_TIMESTAMP"
        VARCHAR(20) order_status "CHECK (Pending|Processing|Shipped|Delivered|Cancelled)"
        BOOLEAN stock_deducted "NOT NULL, DEFAULT FALSE"
    }

    ORDER_ITEMS {
        SERIAL order_item_id PK
        INTEGER order_id FK "NOT NULL, ON DELETE CASCADE"
        INTEGER product_id FK "NOT NULL"
        INTEGER quantity "CHECK (quantity > 0)"
        NUMERIC(10_2) unit_price "CHECK (unit_price > 0)"
    }
```

## 3. Table Specifications & Constraints

### 3.1 `customers`
Stores registered retail customers.
- `customer_id`: Surrogate primary key (`SERIAL`).
- `full_name`: Required customer name (`VARCHAR(100) NOT NULL`).
- `email`: Unique email address (`VARCHAR(150) UNIQUE NOT NULL`).
- `city`: Customer city for geographic sales analysis (`VARCHAR(80) NOT NULL`).
- `registration_date`: Date the customer joined (`DATE NOT NULL DEFAULT CURRENT_DATE`).

### 3.2 `categories`
Lookup table for product categories.
- `category_id`: Surrogate primary key (`SERIAL`).
- `category_name`: Unique category name (`VARCHAR(80) UNIQUE NOT NULL`).

### 3.3 `products`
Product catalog with current unit price and stock on hand.
- `product_id`: Surrogate primary key (`SERIAL`).
- `product_name`: Product title (`VARCHAR(150) NOT NULL`).
- `category_id`: Foreign key referencing `categories(category_id)` with `ON DELETE RESTRICT` to prevent orphaned products.
- `price`: Current catalog price (`NUMERIC(10, 2) NOT NULL CHECK (price > 0)`).
- `stock_quantity`: Current inventory count (`INTEGER NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0)`).

### 3.4 `orders`
Order header table tracking customer purchases and fulfillment lifecycle.
- `order_id`: Surrogate primary key (`SERIAL`).
- `customer_id`: Foreign key referencing `customers(customer_id)` with `ON DELETE RESTRICT`.
- `order_date`: Timestamp of order placement (`TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP`).
- `order_status`: Lifecycle state constrained to `'Pending'`, `'Processing'`, `'Shipped'`, `'Delivered'`, or `'Cancelled'`.
- `stock_deducted`: Internal audit flag (`BOOLEAN NOT NULL DEFAULT FALSE`) used by triggers to guarantee atomic, idempotent stock deductions and prevent duplicate deductions.

### 3.5 `order_items`
Line-item bridge table resolving the many-to-many relationship between `orders` and `products`.
- `order_item_id`: Surrogate primary key (`SERIAL`).
- `order_id`: Foreign key referencing `orders(order_id)` with `ON DELETE CASCADE`.
- `product_id`: Foreign key referencing `products(product_id)` with `ON DELETE RESTRICT`.
- `quantity`: Units purchased (`INTEGER NOT NULL CHECK (quantity > 0)`).
- `unit_price`: Historical price at time of order (`NUMERIC(10, 2) NOT NULL CHECK (unit_price > 0)`), preserving revenue accuracy even if catalog prices change later.
- **Unique Constraint**: `UNIQUE (order_id, product_id)` so a product appears at most once per order (quantities are aggregated on a single line).

## 4. Indexing Strategy
Indexes are created on foreign keys and frequently filtered/sorted columns:
- `idx_customers_city` on `customers(city)` — speeds up regional customer breakdowns.
- `idx_products_category_id` on `products(category_id)` — accelerates category-level joins and aggregations.
- `idx_products_stock` on `products(stock_quantity)` — optimizes low-stock threshold queries.
- `idx_orders_customer_id` on `orders(customer_id)` — speeds up customer order history and spending calculations.
- `idx_orders_date_status` on `orders(order_date, order_status)` — accelerates monthly revenue trends that exclude `'Cancelled'` orders.
- `idx_order_items_order_id` on `order_items(order_id)` and `idx_order_items_product_id` on `order_items(product_id)` — optimizes multi-table joins.
