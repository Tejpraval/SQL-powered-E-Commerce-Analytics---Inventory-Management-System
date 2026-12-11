# RetailIQ – Retail Business Intelligence & Inventory Analytics System

**RetailIQ** is a compact, portfolio-ready PostgreSQL database and analytics project designed to demonstrate practical SQL engineering, relational data modeling, transactional integrity, and business intelligence reporting.

---

## Problem Statement
Growing retail businesses struggle with fragmented order tracking, inaccurate revenue reporting (such as accidentally counting cancelled orders), and stockouts caused by non-atomic inventory updates. Without structured SQL analytics, teams also lack visibility into customer retention, category performance, and restocking priorities.

## Objectives
1. Design a clean, 3NF relational schema in PostgreSQL with strict referential integrity and check constraints.
2. Populate realistic multi-table retail data (30 customers, 8 categories, 40 products, 100 orders, 268 order items).
3. Implement 30 analytical SQL queries covering basic filtering, aggregations, joins, CTEs, window functions, and BI KPIs.
4. Build reusable database objects: views, stored functions, atomic inventory triggers, and ACID transaction demonstrations.
5. Provide a minimal Streamlit dashboard connected directly to PostgreSQL views.

---

## Technology Stack
- **Database:** PostgreSQL 18
- **Query Language:** SQL / PL/pgSQL
- **Optional Dashboard:** Python 3, Streamlit, Pandas, psycopg2
- **Version Control:** Git & GitHub

---

## Project Structure
```text
retailiq/
├── database/
│   ├── schema.sql            # Tables, constraints, and indexes
│   ├── sample_data.sql       # 30 customers, 8 categories, 40 products, 100 orders
│   ├── business_queries.sql  # 30 business & analytical SQL queries
│   ├── views.sql             # sales_summary & product_inventory_status views
│   ├── functions.sql         # get_customer_total_spending() function
│   └── triggers.sql          # Atomic inventory triggers + transaction demos
├── dashboard/
│   └── app.py                # Minimal Streamlit BI dashboard
├── docs/
│   ├── database_design.md    # Detailed schema & indexing documentation
│   └── query_explanations.md # Plain-language guide to advanced SQL queries
├── screenshots/              # Dashboard & query output screenshots
├── README.md
└── requirements.txt
```

---

## Database Schema & ER Diagram

```mermaid
erDiagram
    CATEGORIES ||--o{ PRODUCTS : "contains"
    CUSTOMERS ||--o{ ORDERS : "places"
    ORDERS ||--|{ ORDER_ITEMS : "includes"
    PRODUCTS ||--o{ ORDER_ITEMS : "referenced_in"

    CUSTOMERS {
        SERIAL customer_id PK
        VARCHAR(100) full_name
        VARCHAR(150) email UK
        VARCHAR(80) city
        DATE registration_date
    }

    CATEGORIES {
        SERIAL category_id PK
        VARCHAR(80) category_name UK
    }

    PRODUCTS {
        SERIAL product_id PK
        VARCHAR(150) product_name
        INTEGER category_id FK
        NUMERIC(10_2) price
        INTEGER stock_quantity
    }

    ORDERS {
        SERIAL order_id PK
        INTEGER customer_id FK
        TIMESTAMP order_date
        VARCHAR(20) order_status
        BOOLEAN stock_deducted
    }

    ORDER_ITEMS {
        SERIAL order_item_id PK
        INTEGER order_id FK
        INTEGER product_id FK
        INTEGER quantity
        NUMERIC(10_2) unit_price
    }
```

See [docs/database_design.md](docs/database_design.md) for full constraint and indexing details.

---

## SQL Concepts Demonstrated
- **DDL & Constraints:** `PRIMARY KEY`, `FOREIGN KEY` (`ON DELETE RESTRICT` / `CASCADE`), `UNIQUE`, `NOT NULL`, `CHECK` constraints, and composite/B-tree `INDEX`es.
- **Basic & Aggregation SQL:** `SELECT`, `DISTINCT`, `WHERE`, `ORDER BY`, `LIMIT`, `COUNT`, `SUM`, `AVG`, `MIN`, `MAX`, `GROUP BY`, `HAVING`.
- **Joins:** `INNER JOIN`, `LEFT JOIN`, anti-joins (`WHERE o.order_id IS NULL`), and 5-table joins.
- **Advanced SQL:** Scalar subqueries, Common Table Expressions (`WITH`), `CASE` expressions, Window Functions (`RANK`, `DENSE_RANK`, `ROW_NUMBER`, `LAG`, running `SUM() OVER`), and date functions (`DATE_TRUNC`, `EXTRACT`, `TO_CHAR`).
- **Database Programmability:** `CREATE VIEW`, PL/pgSQL `FUNCTION`, `BEFORE`/`AFTER` `TRIGGER`s with `FOR UPDATE` row locking, and `BEGIN` / `COMMIT` / `ROLLBACK` ACID transactions.

---

## Key Business Insights (Observed from Sample Data)
- **Net Revenue & Order Volume:** Across 100 total orders, **92 valid orders** (393 units) generated **$21,597.88** in revenue, while **8 cancelled orders** (8.00% cancellation rate) were excluded from revenue totals.
- **Average Order Value (AOV):** **$234.76** per valid order (ranging from **$44.49** to **$1,124.97**).
- **Top Revenue Category:** **Electronics** leads with **$6,894.35** (**31.92%** of total revenue), followed by **Home & Kitchen** (**$3,159.33**, **14.63%**) and **Toys & Games** (**$2,798.73**, **12.96%**).
- **Top Product & Stock Risk:** **Smart Fitness Watch Pro** is the #1 revenue-generating product (**$2,388.00** across 12 units) and is currently at **Critical** stock (**4 units remaining**).
- **Customer Retention:** **23 of 27 active buyers** are repeat customers (2+ valid orders), led by **Vikram Singh** (**11 orders**, **$2,617.32**). **3 registered customers** have never placed an order.

---

## Setup & Execution Instructions

### 1. Create and Populate the Database
Ensure PostgreSQL is running, then execute the scripts in exact order using `psql`:

```bash
# 1. Create the database
psql -U postgres -c "CREATE DATABASE retailiq;"

# 2. Run SQL scripts in order
psql -U postgres -d retailiq -f database/schema.sql
psql -U postgres -d retailiq -f database/sample_data.sql
psql -U postgres -d retailiq -f database/views.sql
psql -U postgres -d retailiq -f database/functions.sql
psql -U postgres -d retailiq -f database/triggers.sql

# 3. Run the 30 business intelligence queries
psql -U postgres -d retailiq -f database/business_queries.sql
```

### 2. Run the Optional Streamlit Dashboard
```bash
pip install -r requirements.txt
streamlit run dashboard/app.py
```
Configure the PostgreSQL connection in the dashboard sidebar (or via `RETAILIQ_DB_HOST`, `RETAILIQ_DB_PORT`, `RETAILIQ_DB_NAME`, `RETAILIQ_DB_USER`, `RETAILIQ_DB_PASSWORD` environment variables).

---

## Screenshots
Add screenshots of `psql` query results and the Streamlit dashboard to the `screenshots/` directory.

---

## Future Improvements
- Add a `suppliers` and `purchase_orders` table to automate restock workflows when `stock_status` hits `Critical`.
- Implement materialized views with scheduled refresh for larger datasets.
- Add role-based access control (`retail_analyst` read-only role vs. `retail_app` read-write role).
