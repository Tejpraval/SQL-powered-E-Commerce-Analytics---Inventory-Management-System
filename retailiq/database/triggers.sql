-- ============================================================================
-- RetailIQ – Retail Business Intelligence & Inventory Analytics System
-- File: database/triggers.sql
-- Purpose:
--   1. Trigger to atomically deduct inventory when order items are placed,
--      preventing negative stock and duplicate deductions.
--   2. Trigger to handle order status transitions (restoring stock on
--      cancellation and deducting only once when un-cancelled).
--   3. Transaction demonstration (COMMIT and ROLLBACK).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Trigger Function: Deduct stock on order_items INSERT
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_deduct_stock_on_order_item()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_order_status VARCHAR(20);
    v_current_stock INTEGER;
BEGIN
    -- Lock parent order row to synchronize status/deduction state
    SELECT order_status
    INTO v_order_status
    FROM orders
    WHERE order_id = NEW.order_id
    FOR UPDATE;

    IF v_order_status IS NULL THEN
        RAISE EXCEPTION 'Order % does not exist.', NEW.order_id;
    END IF;

    -- Do not deduct inventory for cancelled orders
    IF v_order_status = 'Cancelled' THEN
        RETURN NEW;
    END IF;

    -- Lock the product row to guarantee atomic stock check & update
    SELECT stock_quantity
    INTO v_current_stock
    FROM products
    WHERE product_id = NEW.product_id
    FOR UPDATE;

    IF v_current_stock < NEW.quantity THEN
        RAISE EXCEPTION 'Insufficient stock for product_id % (available: %, requested: %).',
            NEW.product_id, v_current_stock, NEW.quantity;
    END IF;

    UPDATE products
    SET stock_quantity = stock_quantity - NEW.quantity
    WHERE product_id = NEW.product_id;

    UPDATE orders
    SET stock_deducted = TRUE
    WHERE order_id = NEW.order_id
      AND stock_deducted = FALSE;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_deduct_stock_on_order_item ON order_items;
CREATE TRIGGER trg_deduct_stock_on_order_item
AFTER INSERT ON order_items
FOR EACH ROW
EXECUTE FUNCTION fn_deduct_stock_on_order_item();

-- ----------------------------------------------------------------------------
-- 2. Trigger Function: Sync stock on order_status change (prevent duplicates)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_sync_stock_on_order_status()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_item RECORD;
    v_current_stock INTEGER;
BEGIN
    -- Case A: Order is cancelled -> restore stock only if it was previously deducted
    IF NEW.order_status = 'Cancelled' AND OLD.order_status <> 'Cancelled' AND OLD.stock_deducted = TRUE THEN
        FOR v_item IN
            SELECT product_id, quantity
            FROM order_items
            WHERE order_id = NEW.order_id
            ORDER BY product_id
        LOOP
            UPDATE products
            SET stock_quantity = stock_quantity + v_item.quantity
            WHERE product_id = v_item.product_id;
        END LOOP;

        NEW.stock_deducted := FALSE;

    -- Case B: Cancelled order is reopened -> deduct stock only if not already deducted
    ELSIF NEW.order_status <> 'Cancelled' AND OLD.order_status = 'Cancelled' AND OLD.stock_deducted = FALSE THEN
        FOR v_item IN
            SELECT product_id, quantity
            FROM order_items
            WHERE order_id = NEW.order_id
            ORDER BY product_id
        LOOP
            SELECT stock_quantity
            INTO v_current_stock
            FROM products
            WHERE product_id = v_item.product_id
            FOR UPDATE;

            IF v_current_stock < v_item.quantity THEN
                RAISE EXCEPTION 'Cannot reopen order %: insufficient stock for product_id % (available: %, needed: %).',
                    NEW.order_id, v_item.product_id, v_current_stock, v_item.quantity;
            END IF;

            UPDATE products
            SET stock_quantity = stock_quantity - v_item.quantity
            WHERE product_id = v_item.product_id;
        END LOOP;

        NEW.stock_deducted := TRUE;
    END IF;

    -- Status changes among Pending/Processing/Shipped/Delivered leave stock_deducted = TRUE,
    -- preventing duplicate deductions.
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_stock_on_order_status ON orders;
CREATE TRIGGER trg_sync_stock_on_order_status
BEFORE UPDATE OF order_status ON orders
FOR EACH ROW
EXECUTE FUNCTION fn_sync_stock_on_order_status();

-- ----------------------------------------------------------------------------
-- 3. Transaction Demonstration: COMMIT and ROLLBACK
--    (Run interactively in psql to verify atomic stock updates & rollbacks
--     without altering the 100-order baseline dataset during setup.)
-- ----------------------------------------------------------------------------

/*
-- Example A (COMMIT): Atomic order placement + automatic stock deduction
BEGIN;
    INSERT INTO orders (customer_id, order_date, order_status)
    VALUES (1, CURRENT_TIMESTAMP, 'Processing');

    INSERT INTO order_items (order_id, product_id, quantity, unit_price)
    VALUES (currval('orders_order_id_seq'), 2, 1, 39.99);
COMMIT;

-- Example B (ROLLBACK): Attempting to order out-of-stock item (product_id = 14)
-- The trigger raises an exception and the transaction is rolled back cleanly.
BEGIN;
    INSERT INTO orders (customer_id, order_date, order_status)
    VALUES (2, CURRENT_TIMESTAMP, 'Pending');

    -- Product 14 ('Merino Wool Winter Scarf') has stock_quantity = 0:
    INSERT INTO order_items (order_id, product_id, quantity, unit_price)
    VALUES (currval('orders_order_id_seq'), 14, 2, 29.99);
ROLLBACK;
*/
