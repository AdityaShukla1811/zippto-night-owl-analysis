
/*
=========================================================
PROJECT: ZIPPTO NIGHT OWL
FILE: data_validation.sql
DATABASE: PostgreSQL
PURPOSE: Validate cleaned orders data
=========================================================

Run these checks after data cleaning.
These queries do not modify or delete records.
*/


/* =====================================================
   1. TOTAL ROW COUNT
===================================================== */

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_orders
FROM orders_cleaned;


/* =====================================================
   2. VALIDATE DELIVERED ORDERS
Expected benchmark: 316,981
===================================================== */

SELECT
    COUNT(DISTINCT order_id) AS delivered_orders
FROM orders_cleaned
WHERE LOWER(TRIM(status)) = 'delivered'
  AND is_test = FALSE;


/* =====================================================
   3. CHECK DUPLICATE ORDER IDs
Expected: No results
===================================================== */

SELECT
    order_id,
    COUNT(*) AS duplicate_count
FROM orders_cleaned
GROUP BY order_id
HAVING COUNT(*) > 1;


/* =====================================================
   4. CHECK NULL VALUES
===================================================== */

SELECT
    COUNT(*) FILTER (WHERE order_id IS NULL) AS null_order_id,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS null_customer_id,
    COUNT(*) FILTER (WHERE store_id IS NULL) AS null_store_id,
    COUNT(*) FILTER (WHERE rider_id IS NULL) AS null_rider_id,
    COUNT(*) FILTER (WHERE city IS NULL) AS null_city,
    COUNT(*) FILTER (WHERE created_at IS NULL) AS null_created_at
FROM orders_cleaned;


/* =====================================================
   5. CHECK ORDER STATUS
Expected: Delivered only
===================================================== */

SELECT
    status,
    COUNT(*) AS total_orders
FROM orders_cleaned
GROUP BY status;


/* =====================================================
   6. CHECK TEST ORDERS
Expected: No test orders
===================================================== */

SELECT COUNT(*) AS test_orders
FROM orders_cleaned
WHERE is_test = TRUE;


/* =====================================================
   7. CITY STANDARDISATION CHECK
===================================================== */

SELECT
    city,
    COUNT(*) AS total_orders
FROM orders_cleaned
GROUP BY city
ORDER BY total_orders DESC;


/* =====================================================
   8. CHECK SOURCE SYSTEM DISTRIBUTION
===================================================== */

SELECT
    source_system,
    COUNT(*) AS total_orders
FROM orders_cleaned
GROUP BY source_system
ORDER BY total_orders DESC;


/* =====================================================
   9. CHECK NEGATIVE OR INVALID VALUES
===================================================== */

SELECT
    COUNT(*) FILTER (WHERE gmv < 0) AS negative_gmv,
    COUNT(*) FILTER (WHERE discount < 0) AS negative_discount,
    COUNT(*) FILTER (WHERE delivery_fee < 0) AS negative_delivery_fee,
    COUNT(*) FILTER (WHERE promised_minutes <= 0) AS invalid_promised_minutes,
    COUNT(*) FILTER (WHERE delivered_minutes < 0) AS invalid_delivery_minutes
FROM orders_cleaned;


/* =====================================================
   10. CHECK ORDER DATE RANGE
===================================================== */

SELECT
    MIN(created_at) AS first_order,
    MAX(created_at) AS last_order
FROM orders_cleaned;


/* =====================================================
   11. CHECK NIGHT AND DAY ORDERS SINCE LAUNCH
Night: 00:00 to 04:00 IST
Launch: 28 September 2026
===================================================== */

SELECT
    CASE
        WHEN EXTRACT(HOUR FROM created_at) >= 0
         AND EXTRACT(HOUR FROM created_at) < 4
        THEN 'Night'
        ELSE 'Day'
    END AS delivery_period,
    COUNT(DISTINCT order_id) AS total_orders
FROM orders_cleaned
WHERE created_at >= TIMESTAMP '2026-09-28 00:00:00'
GROUP BY delivery_period;


/* =====================================================
   12. CHECK RAW UTC TIMESTAMP COUNT
Expected benchmark: 102,224
Run on original timezone_fix data.
===================================================== */

SELECT
    COUNT(*) AS utc_timestamp_rows
FROM timezone_fix
WHERE created_at LIKE '%Z';


/* =====================================================
   13. CHECK REFUND RECORDS
Run on the separate refunds table.
===================================================== */

SELECT
    COUNT(*) AS refund_rows,
    COUNT(DISTINCT order_id) AS unique_refund_ids,
    SUM(refund_amount) AS signed_refund_total,
    ABS(SUM(refund_amount)) AS absolute_refund_total
FROM refunds;


/* =====================================================
   14. CHECK FINAL DATA QUALITY SUMMARY
===================================================== */

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_orders,
    COUNT(DISTINCT customer_id) AS unique_customers,
    COUNT(DISTINCT store_id) AS unique_stores,
    COUNT(DISTINCT rider_id) AS unique_riders
FROM orders_cleaned;


/*
=========================================================
END OF VALIDATION SCRIPT
=========================================================
*/
