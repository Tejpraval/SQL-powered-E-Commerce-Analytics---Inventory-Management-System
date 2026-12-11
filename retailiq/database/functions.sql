-- ============================================================================
-- RetailIQ – Retail Business Intelligence & Inventory Analytics System
-- File: database/functions.sql
-- Purpose: Stored functions for reusable business logic.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Function: get_customer_total_spending(p_customer_id)
-- Returns the total amount spent by a customer across all non-cancelled orders.
-- Returns 0.00 if the customer has no valid orders.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION get_customer_total_spending(p_customer_id INTEGER)
RETURNS NUMERIC(12, 2)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_total_spent NUMERIC(12, 2);
BEGIN
    SELECT COALESCE(SUM(oi.quantity * oi.unit_price), 0.00)
    INTO v_total_spent
    FROM orders o
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.customer_id = p_customer_id
      AND o.order_status <> 'Cancelled';

    RETURN v_total_spent;
END;
$$;
