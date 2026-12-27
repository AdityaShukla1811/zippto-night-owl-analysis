
/*
=========================================================
PROJECT: ZIPPTO NIGHT OWL
FILE: data_cleaning.sql
DATABASE: PostgreSQL
PURPOSE: Raw data cleaning and preparation
=========================================================

IMPORTANT:
Run this on the raw imported orders table.
Keep the original source files and backup unchanged.
*/

/* =====================================================
   1. CREATE RAW BACKUP
===================================================== */

CREATE TABLE orders_backup AS
SELECT * FROM orders;


/* =====================================================
   2. STANDARDISE TEXT VALUES
===================================================== */

UPDATE orders
SET
    city = LOWER(TRIM(city)),
    status = LOWER(TRIM(status)),
    source_system = LOWER(TRIM(source_system)),
    promo_code = TRIM(promo_code);


/* =====================================================
   3. STANDARDISE CITY NAMES
===================================================== */

UPDATE orders
SET city = CASE
    WHEN city IN ('bengaluru', 'bangalore', 'blr')
        THEN 'Bengaluru'
    WHEN city IN ('bombay', 'mumbai')
        THEN 'Mumbai'
    WHEN city IN ('gurugran', 'gurgaon', 'gurugram')
        THEN 'Gurugram'
    WHEN city IN ('hyderabad', 'hyd', 'hydeabad')
        THEN 'Hyderabad'
    ELSE INITCAP(city)
END;


/* =====================================================
   4. REMOVE EXACT DUPLICATE ROWS
===================================================== */

DELETE FROM orders a
USING orders b
WHERE a.ctid > b.ctid
  AND a.order_id = b.order_id
  AND ROW(
      a.customer_id, a.store_id, a.rider_id, a.city,
      a.created_at, a.source_system, a.status, a.gmv,
      a.discount, a.delivery_fee, a.promo_code,
      a.promised_minutes, a.delivered_minutes, a.is_test
  ) IS NOT DISTINCT FROM ROW(
      b.customer_id, b.store_id, b.rider_id, b.city,
      b.created_at, b.source_system, b.status, b.gmv,
      b.discount, b.delivery_fee, b.promo_code,
      b.promised_minutes, b.delivered_minutes, b.is_test
  );


/* =====================================================
   5. REMOVE DUPLICATE SOURCE OVERLAPS
   Retain legacy_pos and remove matching app records.

   This compares all other business fields. It assumes
   matching order IDs represent the same transaction.
===================================================== */

DELETE FROM orders a
USING orders b
WHERE LOWER(TRIM(a.source_system)) = 'app'
  AND LOWER(TRIM(b.source_system)) = 'legacy_pos'
  AND a.order_id = b.order_id
  AND ROW(
      a.customer_id, a.store_id, a.rider_id, a.city,
      a.status, a.gmv, a.discount, a.delivery_fee,
      a.promo_code, a.promised_minutes,
      a.delivered_minutes, a.is_test
  ) IS NOT DISTINCT FROM ROW(
      b.customer_id, b.store_id, b.rider_id, b.city,
      b.status, b.gmv, b.discount, b.delivery_fee,
      b.promo_code, b.promised_minutes,
      b.delivered_minutes, b.is_test
  );


/* =====================================================
   6. TIMEZONE PREPARATION

   Original timestamps are retained in timezone_fix.
   Convert UTC timestamps to IST (+05:30).

   IMPORTANT:
   Verify that timezone_fix has one unambiguous original
   timestamp per order_id before using this update.
   Do not rerun after conversion.
===================================================== */

-- Count raw UTC timestamps
SELECT COUNT(*) AS utc_rows
FROM timezone_fix
WHERE created_at LIKE '%Z';

-- Check for ambiguous order IDs
SELECT order_id, COUNT(DISTINCT created_at) AS timestamp_count
FROM timezone_fix
GROUP BY order_id
HAVING COUNT(DISTINCT created_at) > 1;

-- Run only after resolving any ambiguous IDs.
UPDATE orders o
SET created_at =
    CASE
        WHEN t.created_at LIKE '%Z'
        THEN LEFT(t.created_at, 19)::TIMESTAMP
             + INTERVAL '5 hours 30 minutes'
        ELSE t.created_at::TIMESTAMP
    END
FROM timezone_fix t
WHERE o.order_id = t.order_id;


/* =====================================================
   7. REMOVE NON-DELIVERED AND TEST ORDERS

   Refund transactions are handled separately.
===================================================== */

DELETE FROM orders
WHERE status IS NULL
   OR LOWER(TRIM(status)) <> 'delivered'
   OR is_test = TRUE;


/* =====================================================
   8. FINAL DATA VALIDATION
===================================================== */

-- Total delivered orders
SELECT COUNT(DISTINCT order_id) AS delivered_orders
FROM orders
WHERE LOWER(TRIM(status)) = 'delivered'
  AND is_test = FALSE;

-- Duplicate order IDs
SELECT order_id, COUNT(*)
FROM orders
GROUP BY order_id
HAVING COUNT(*) > 1;

-- City validation
SELECT city, COUNT(*) AS order_count
FROM orders
GROUP BY city
ORDER BY order_count DESC;

-- Null checks
SELECT
    COUNT(*) FILTER (WHERE order_id IS NULL) AS null_order_ids,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS null_customers,
    COUNT(*) FILTER (WHERE created_at IS NULL) AS null_timestamps
FROM orders;




