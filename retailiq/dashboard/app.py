"""
RetailIQ – Retail Business Intelligence & Inventory Analytics Dashboard
Connects to the PostgreSQL `retailiq` database and visualizes KPIs,
monthly revenue trends, best-selling products, category performance,
and low-stock inventory alerts.
"""

import os
import pandas as pd
import psycopg2
import streamlit as st

st.set_page_config(
    page_title="RetailIQ Analytics",
    page_icon="📊",
    layout="wide",
)


def get_connection(host: str, port: int, dbname: str, user: str, password: str):
    """Create a PostgreSQL connection using provided credentials."""
    return psycopg2.connect(
        host=host,
        port=port,
        dbname=dbname,
        user=user,
        password=password,
    )


@st.cache_data(ttl=60)
def load_dashboard_data(host: str, port: int, dbname: str, user: str, password: str):
    """Fetch KPIs and analytical datasets from PostgreSQL views and tables."""
    with get_connection(host, port, dbname, user, password) as conn:
        kpis = pd.read_sql_query(
            """
            SELECT
                COALESCE(SUM(line_total), 0.00)              AS total_revenue,
                COUNT(DISTINCT order_id)                     AS total_orders,
                (SELECT COUNT(*) FROM customers)             AS total_customers,
                COALESCE(
                    ROUND(SUM(line_total) / NULLIF(COUNT(DISTINCT order_id), 0), 2),
                    0.00
                )                                            AS avg_order_value
            FROM sales_summary;
            """,
            conn,
        )

        monthly_rev = pd.read_sql_query(
            """
            SELECT
                TO_CHAR(sales_month, 'YYYY-MM') AS month,
                SUM(line_total)                 AS revenue,
                COUNT(DISTINCT order_id)        AS orders
            FROM sales_summary
            GROUP BY sales_month
            ORDER BY sales_month ASC;
            """,
            conn,
        )

        top_products = pd.read_sql_query(
            """
            SELECT
                product_name,
                category_name,
                SUM(quantity)   AS units_sold,
                SUM(line_total) AS revenue
            FROM sales_summary
            GROUP BY product_name, category_name
            ORDER BY revenue DESC, units_sold DESC
            LIMIT 10;
            """,
            conn,
        )

        category_perf = pd.read_sql_query(
            """
            SELECT
                category_name,
                SUM(line_total) AS revenue,
                SUM(quantity)   AS units_sold,
                ROUND(
                    100.0 * SUM(line_total) / NULLIF(SUM(SUM(line_total)) OVER (), 0),
                    2
                ) AS revenue_share_pct
            FROM sales_summary
            GROUP BY category_name
            ORDER BY revenue DESC;
            """,
            conn,
        )

        low_stock = pd.read_sql_query(
            """
            SELECT
                product_id,
                product_name,
                category_name,
                stock_quantity,
                price,
                stock_status
            FROM product_inventory_status
            WHERE stock_quantity <= 10
            ORDER BY stock_quantity ASC, product_name ASC;
            """,
            conn,
        )

    return kpis, monthly_rev, top_products, category_perf, low_stock


def main():
    st.title("RetailIQ – Business Intelligence & Inventory Analytics")
    st.caption("PostgreSQL-backed retail sales, category performance, and stock monitoring.")

    with st.sidebar:
        st.header("Database Connection")
        db_host = st.text_input("Host", value=os.getenv("RETAILIQ_DB_HOST", "localhost"))
        db_port = st.number_input("Port", value=int(os.getenv("RETAILIQ_DB_PORT", "5432")), step=1)
        db_name = st.text_input("Database", value=os.getenv("RETAILIQ_DB_NAME", "retailiq"))
        db_user = st.text_input("User", value=os.getenv("RETAILIQ_DB_USER", "postgres"))
        db_pass = st.text_input("Password", value=os.getenv("RETAILIQ_DB_PASSWORD", ""), type="password")

    try:
        kpis, monthly_rev, top_products, category_perf, low_stock = load_dashboard_data(
            db_host, int(db_port), db_name, db_user, db_pass
        )
    except Exception as exc:
        st.error(f"Could not connect to PostgreSQL database `{db_name}`: {exc}")
        st.info("Verify your PostgreSQL service is running and credentials in the sidebar are correct.")
        return

    # KPI Row
    row = kpis.iloc[0]
    c1, c2, c3, c4 = st.columns(4)
    c1.metric("Total Revenue", f"${float(row['total_revenue']):,.2f}")
    c2.metric("Total Valid Orders", f"{int(row['total_orders']):,}")
    c3.metric("Total Customers", f"{int(row['total_customers']):,}")
    c4.metric("Average Order Value", f"${float(row['avg_order_value']):,.2f}")

    st.divider()

    # Monthly Revenue & Category Performance
    col_left, col_right = st.columns([3, 2])
    with col_left:
        st.subheader("Monthly Revenue Trend")
        if not monthly_rev.empty:
            st.line_chart(monthly_rev.set_index("month")["revenue"])
        else:
            st.info("No monthly sales data available.")

    with col_right:
        st.subheader("Category Performance")
        if not category_perf.empty:
            st.bar_chart(category_perf.set_index("category_name")["revenue"])
            st.dataframe(
                category_perf.rename(
                    columns={
                        "category_name": "Category",
                        "revenue": "Revenue ($)",
                        "units_sold": "Units Sold",
                        "revenue_share_pct": "Share (%)",
                    }
                ),
                use_container_width=True,
                hide_index=True,
            )

    st.divider()

    # Best-Selling Products & Low Stock Alerts
    col_prod, col_stock = st.columns(2)
    with col_prod:
        st.subheader("Top 10 Best-Selling Products")
        st.dataframe(
            top_products.rename(
                columns={
                    "product_name": "Product",
                    "category_name": "Category",
                    "units_sold": "Units Sold",
                    "revenue": "Revenue ($)",
                }
            ),
            use_container_width=True,
            hide_index=True,
        )

    with col_stock:
        st.subheader("Low Stock Alerts (<= 10 units)")
        st.dataframe(
            low_stock.rename(
                columns={
                    "product_id": "ID",
                    "product_name": "Product",
                    "category_name": "Category",
                    "stock_quantity": "Stock",
                    "price": "Price ($)",
                    "stock_status": "Status",
                }
            ),
            use_container_width=True,
            hide_index=True,
        )


if __name__ == "__main__":
    main()
