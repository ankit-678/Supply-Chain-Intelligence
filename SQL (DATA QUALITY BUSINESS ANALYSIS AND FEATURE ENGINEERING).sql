TRUNCATE TABLE public.supply_chain;
CREATE TABLE supply_chain (
    type VARCHAR(50),
    days_for_shipping_real INTEGER,
    days_for_shipment_scheduled INTEGER,
    benefit_per_order NUMERIC,
    sales_per_customer NUMERIC,
    delivery_status VARCHAR(100),
    late_delivery_risk INTEGER,
    category_id INTEGER,
    category_name VARCHAR(150),
    customer_city VARCHAR(150),
    customer_country VARCHAR(100),
    customer_fname VARCHAR(100),
    customer_id BIGINT,
    customer_lname VARCHAR(100),
    customer_segment VARCHAR(100),
    customer_state VARCHAR(100),
    customer_street VARCHAR(255),
    customer_zipcode VARCHAR(30),
    department_id INTEGER,
    department_name VARCHAR(150),
    latitude NUMERIC,
    longitude NUMERIC,
    market VARCHAR(100),
    order_city VARCHAR(150),
    order_country VARCHAR(100),
    order_customer_id BIGINT,
    order_date TIMESTAMP,
    order_id BIGINT,
    order_item_cardprod_id BIGINT,
    order_item_discount NUMERIC,
    order_item_discount_rate NUMERIC,
    order_item_id BIGINT,
    order_item_product_price NUMERIC,
    order_item_profit_ratio NUMERIC,
    order_item_quantity INTEGER,
    sales NUMERIC,
    order_item_total NUMERIC,
    order_profit_per_order NUMERIC,
    order_region VARCHAR(150),
    order_state VARCHAR(150),
    order_status VARCHAR(100),
    order_zipcode VARCHAR(30),
    product_card_id BIGINT,
    product_category_id INTEGER,
    product_description TEXT,
    product_image TEXT,
    product_name TEXT,
    product_price NUMERIC,
    product_status INTEGER,
    shipping_date TIMESTAMP,
    shipping_mode VARCHAR(100)
);
SET datestyle = 'MDY';
TRUNCATE TABLE supply_chain;
SELECT COUNT(*) AS total_records
FROM supply_chain;
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_item_id) AS unique_items
FROM supply_chain;
--MISSING VALUE
SELECT
    COUNT(*) AS total_rows,

    SUM(CASE WHEN late_delivery_risk IS NULL
        THEN 1 ELSE 0 END) AS null_late_risk,

    SUM(CASE WHEN delivery_status IS NULL
        THEN 1 ELSE 0 END) AS null_delivery_status,

    SUM(CASE WHEN days_for_shipping_real IS NULL
        THEN 1 ELSE 0 END) AS null_shipping_days,

    SUM(CASE WHEN days_for_shipment_scheduled IS NULL
        THEN 1 ELSE 0 END) AS null_scheduled_days,

    SUM(CASE WHEN shipping_mode IS NULL
        THEN 1 ELSE 0 END) AS null_shipping_mode,

    SUM(CASE WHEN order_region IS NULL
        THEN 1 ELSE 0 END) AS null_order_region,

    SUM(CASE WHEN market IS NULL
        THEN 1 ELSE 0 END) AS null_market,

    SUM(CASE WHEN category_name IS NULL
        THEN 1 ELSE 0 END) AS null_category

FROM public.supply_chain;
--DUPLICATE 
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_item_id) AS unique_order_items,
    COUNT(*) - COUNT(DISTINCT order_item_id) AS duplicate_order_items
FROM public.supply_chain;
--Delivery Status vs Late Delivery Risk consistency.
SELECT
    delivery_status,
    late_delivery_risk,
    COUNT(*) AS total_records
FROM public.supply_chain
GROUP BY delivery_status, late_delivery_risk
ORDER BY delivery_status, late_delivery_risk;
--Shipping Days Validation
SELECT
    COUNT(*) AS total_records,
    SUM(CASE
        WHEN days_for_shipping_real < 0 THEN 1
        ELSE 0
    END) AS negative_actual_days,
    SUM(CASE
        WHEN days_for_shipment_scheduled < 0 THEN 1
        ELSE 0
    END) AS negative_scheduled_days,
    MIN(days_for_shipping_real) AS min_actual_days,
    MAX(days_for_shipping_real) AS max_actual_days,
    MIN(days_for_shipment_scheduled) AS min_scheduled_days,
    MAX(days_for_shipment_scheduled) AS max_scheduled_days
FROM public.supply_chain;
--Late Delivery Risk Logic Validation
SELECT
    COUNT(*) AS total_records,
    SUM(CASE
        WHEN days_for_shipping_real > days_for_shipment_scheduled
             AND late_delivery_risk = 1 THEN 1
        WHEN days_for_shipping_real <= days_for_shipment_scheduled
             AND late_delivery_risk = 0 THEN 1
        ELSE 0
    END) AS correct_records,
    SUM(CASE
        WHEN (days_for_shipping_real > days_for_shipment_scheduled
              AND late_delivery_risk <> 1)
          OR (days_for_shipping_real <= days_for_shipment_scheduled
              AND late_delivery_risk <> 0)
        THEN 1
        ELSE 0
    END) AS mismatched_records
FROM public.supply_chain;
--Mismatch Details
SELECT
    delivery_status,
    late_delivery_risk,
    days_for_shipping_real,
    days_for_shipment_scheduled,
    COUNT(*) AS total_records
FROM public.supply_chain
WHERE
    (days_for_shipping_real > days_for_shipment_scheduled
     AND late_delivery_risk <> 1)
    OR
    (days_for_shipping_real <= days_for_shipment_scheduled
     AND late_delivery_risk <> 0)
GROUP BY
    delivery_status,
    late_delivery_risk,
    days_for_shipping_real,
    days_for_shipment_scheduled
ORDER BY total_records DESC
LIMIT 15;

SELECT 'Delivery Status' AS column_name,
       delivery_status AS category,
       COUNT(*) AS total_records
FROM public.supply_chain
GROUP BY delivery_status

UNION ALL

SELECT 'Shipping Mode',
       shipping_mode,
       COUNT(*)
FROM public.supply_chain
GROUP BY shipping_mode

UNION ALL

SELECT 'Market',
       market,
       COUNT(*)
FROM public.supply_chain
GROUP BY market

UNION ALL

SELECT 'Customer Segment',
       customer_segment,
       COUNT(*)
FROM public.supply_chain
GROUP BY customer_segment

ORDER BY column_name, total_records DESC;
--Financial Field Sanity Checks
SELECT
    SUM(CASE WHEN sales < 0 THEN 1 ELSE 0 END) AS negative_sales,
    SUM(CASE WHEN order_item_total < 0 THEN 1 ELSE 0 END) AS negative_item_total,
    SUM(CASE WHEN product_price < 0 THEN 1 ELSE 0 END) AS negative_product_price,
    SUM(CASE WHEN order_item_quantity < 0 THEN 1 ELSE 0 END) AS negative_quantity
FROM public.supply_chain;
--Quantity Range Check
SELECT
    MIN(order_item_quantity) AS min_quantity,
    MAX(order_item_quantity) AS max_quantity
FROM public.supply_chain;
--Overall Delivery Performance
--Is query se hum calculate karenge:- Total Orders- Late Orders- On-Time Orders- Late Delivery Rate (%)
SELECT
    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(DISTINCT CASE
        WHEN late_delivery_risk = 1 THEN order_id
    END) AS late_orders,

    COUNT(DISTINCT CASE
        WHEN late_delivery_risk = 0 THEN order_id
    END) AS on_time_orders,

    ROUND(
        100.0 * COUNT(DISTINCT CASE
            WHEN late_delivery_risk = 1 THEN order_id
        END) / COUNT(DISTINCT order_id),
        2
    ) AS late_delivery_rate

FROM public.supply_chain;
--Delivery Performance by Region
SELECT
    order_region,

    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(DISTINCT CASE
        WHEN late_delivery_risk = 1 THEN order_id
    END) AS late_orders,

    ROUND(
        100.0 * COUNT(DISTINCT CASE
            WHEN late_delivery_risk = 1 THEN order_id
        END) / COUNT(DISTINCT order_id),
        2
    ) AS late_delivery_rate

FROM public.supply_chain
GROUP BY order_region
ORDER BY late_delivery_rate DESC;
--Delivery Performance by Shipping Mode
SELECT
    shipping_mode,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT CASE
        WHEN late_delivery_risk = 1 THEN order_id
    END) AS late_orders,
    ROUND(
        100.0 * COUNT(DISTINCT CASE
            WHEN late_delivery_risk = 1 THEN order_id
        END) / COUNT(DISTINCT order_id),
        2
    ) AS late_delivery_rate
FROM public.supply_chain
GROUP BY shipping_mode
ORDER BY late_delivery_rate DESC;
--Actual vs Scheduled Shipping Days by Mode
SELECT
    shipping_mode,
    ROUND(AVG(days_for_shipping_real), 2) AS avg_actual_days,
    ROUND(AVG(days_for_shipment_scheduled), 2) AS avg_scheduled_days
FROM public.supply_chain
GROUP BY shipping_mode
ORDER BY avg_actual_days DESC;

--Delivery Performance by Market

SELECT
    market,
    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(DISTINCT CASE
        WHEN late_delivery_risk = 1 THEN order_id
    END) AS late_orders,

    ROUND(
        100.0 * COUNT(DISTINCT CASE
            WHEN late_delivery_risk = 1 THEN order_id
        END) / COUNT(DISTINCT order_id),
        2
    ) AS late_delivery_rate

FROM public.supply_chain
GROUP BY market
ORDER BY late_delivery_rate DESC;
--Delivery Performance by Product Category
SELECT
    category_name,
    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(DISTINCT CASE
        WHEN late_delivery_risk = 1 THEN order_id
    END) AS late_orders,

    ROUND(
        100.0 * COUNT(DISTINCT CASE
            WHEN late_delivery_risk = 1 THEN order_id
        END) / COUNT(DISTINCT order_id),
        2
    ) AS late_delivery_rate

FROM public.supply_chain
GROUP BY category_name
ORDER BY late_delivery_rate DESC;
--Delivery Risk by Region and Shipping Mode

SELECT
    order_region,
    shipping_mode,

    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(DISTINCT CASE
        WHEN late_delivery_risk = 1 THEN order_id
    END) AS late_orders,

    ROUND(
        100.0 * COUNT(DISTINCT CASE
            WHEN late_delivery_risk = 1 THEN order_id
        END) / COUNT(DISTINCT order_id),
        2
    ) AS late_delivery_rate

FROM public.supply_chain
GROUP BY order_region, shipping_mode
ORDER BY late_delivery_rate DESC;
--Monthly Delivery Performance Trend
SELECT
    EXTRACT(YEAR FROM order_date)::INT AS order_year,
    EXTRACT(MONTH FROM order_date)::INT AS order_month,

    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(DISTINCT CASE
        WHEN late_delivery_risk = 1 THEN order_id
    END) AS late_orders,

    ROUND(
        100.0 * COUNT(DISTINCT CASE
            WHEN late_delivery_risk = 1 THEN order_id
        END) / COUNT(DISTINCT order_id),
        2
    ) AS late_delivery_rate

FROM public.supply_chain
GROUP BY
    EXTRACT(YEAR FROM order_date),
    EXTRACT(MONTH FROM order_date)
ORDER BY order_year, order_month;
--High-volume, high-risk regions

SELECT
    order_region,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT CASE
        WHEN late_delivery_risk = 1 THEN order_id
    END) AS late_orders,
    ROUND(
        100.0 * COUNT(DISTINCT CASE
            WHEN late_delivery_risk = 1 THEN order_id
        END) / COUNT(DISTINCT order_id),
        2
    ) AS late_delivery_rate
FROM public.supply_chain
GROUP BY order_region
HAVING COUNT(DISTINCT order_id) >= 2000
ORDER BY late_delivery_rate DESC;
---Region + Shipping Mode
SELECT
    order_region,
    shipping_mode,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT CASE
        WHEN late_delivery_risk = 1 THEN order_id
    END) AS late_orders,
    ROUND(
        100.0 * COUNT(DISTINCT CASE
            WHEN late_delivery_risk = 1 THEN order_id
        END) / COUNT(DISTINCT order_id),
        2
    ) AS late_delivery_rate
FROM public.supply_chain
GROUP BY order_region, shipping_mode
HAVING COUNT(DISTINCT order_id) >= 500
ORDER BY late_delivery_rate DESC;
--Late Delivery Rate by Scheduled Shipping Days

SELECT
    days_for_shipment_scheduled,
    COUNT(*) AS total_shipments,
    SUM(late_delivery_risk) AS late_shipments,
    ROUND(
        100.0 * SUM(late_delivery_risk) / COUNT(*),
        2
    ) AS late_delivery_rate
FROM public.supply_chain
GROUP BY days_for_shipment_scheduled
ORDER BY days_for_shipment_scheduled;
--Actual vs Scheduled Shipping Days

SELECT
    days_for_shipment_scheduled,
    days_for_shipping_real,
    COUNT(*) AS total_shipments
FROM public.supply_chain
GROUP BY
    days_for_shipment_scheduled,
    days_for_shipping_real
ORDER BY
    days_for_shipment_scheduled,
    days_for_shipping_real;
--Financial NULL Value Check

SELECT
    COUNT(*) FILTER (WHERE sales IS NULL) AS null_sales,
    COUNT(*) FILTER (WHERE order_item_total IS NULL) AS null_order_item_total,
    COUNT(*) FILTER (WHERE product_price IS NULL) AS null_product_price,
    COUNT(*) FILTER (WHERE order_item_quantity IS NULL) AS null_quantity,
    COUNT(*) FILTER (WHERE order_item_profit_ratio IS NULL) AS null_profit_ratio
FROM public.supply_chain;
--Date Range Validation
SELECT
    MIN(order_date) AS first_order_date,
    MAX(order_date) AS last_order_date,
    MIN(shipping_date) AS first_shipping_date,
    MAX(shipping_date) AS last_shipping_date
FROM public.supply_chain;
--Invalid Shipping Date Check
SELECT
    COUNT(*) AS invalid_date_records
FROM public.supply_chain
WHERE shipping_date < order_date;
--Zero-Day Shipment Analysis
SELECT
    shipping_mode,
    delivery_status,
    COUNT(*) AS total_shipments
FROM public.supply_chain
WHERE days_for_shipping_real = 0
GROUP BY shipping_mode, delivery_status
ORDER BY shipping_mode, delivery_status;
--Negative Shipping Days Check
SELECT
    COUNT(*) FILTER (
        WHERE days_for_shipping_real < 0
    ) AS negative_actual_days,
    COUNT(*) FILTER (
        WHERE days_for_shipment_scheduled < 0
    ) AS negative_scheduled_days
FROM public.supply_chain;
--Grain / Uniqueness Check
SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT order_id) AS unique_orders,
    COUNT(DISTINCT order_item_id) AS unique_order_items
FROM public.supply_chain;
--Check orders with the most line items

SELECT
    order_id,
    COUNT(*) AS total_order_items
FROM public.supply_chain
GROUP BY order_id
ORDER BY total_order_items DESC
LIMIT 10;
--Check whether one order has multiple customers
SELECT
    order_id,
    COUNT(DISTINCT order_customer_id) AS unique_customers
FROM public.supply_chain
GROUP BY order_id
HAVING COUNT(DISTINCT order_customer_id) > 1
ORDER BY unique_customers DESC;
--Duplicate Order Item Check
SELECT
    order_item_id,
    COUNT(*) AS duplicate_count
FROM public.supply_chain
GROUP BY order_item_id
HAVING COUNT(*) > 1;
--mportant Pending Task – Late-Risk Mismatch Investigation
--, we found 4,423 mismatched records (2.45%) between actual shipping days and late_delivery_risk.
SELECT
    days_for_shipping_real,
    days_for_shipment_scheduled,
    late_delivery_risk,
    delivery_status,
    COUNT(*) AS total_records
FROM public.supply_chain
WHERE
    (days_for_shipping_real > days_for_shipment_scheduled
     AND late_delivery_risk = 0)
    OR
    (days_for_shipping_real <= days_for_shipment_scheduled
     AND late_delivery_risk = 1)
GROUP BY
    days_for_shipping_real,
    days_for_shipment_scheduled,
    late_delivery_risk,
    delivery_status
ORDER BY total_records DESC;
--Verify all mismatch records
SELECT
    delivery_status,
    late_delivery_risk,
    COUNT(*) AS total_records
FROM public.supply_chain
WHERE
    (days_for_shipping_real > days_for_shipment_scheduled
     AND late_delivery_risk = 0)
    OR
    (days_for_shipping_real <= days_for_shipment_scheduled
     AND late_delivery_risk = 1)
GROUP BY
    delivery_status,
    late_delivery_risk
ORDER BY total_records DESC;
------------FEATURE ENGINNERING ----------------
SELECT
    ordinal_position,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'supply_chain'
ORDER BY ordinal_position;
--Target Variable Distribution
SELECT
    late_delivery_risk,
    COUNT(*) AS record_count,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER(),
        2
    ) AS percentage
FROM public.supply_chain
GROUP BY late_delivery_risk
ORDER BY late_delivery_risk;
--Order-Time Features
SELECT
    EXTRACT(YEAR FROM order_date)::INTEGER AS order_year,
    EXTRACT(MONTH FROM order_date)::INTEGER AS order_month,
    EXTRACT(DAY FROM order_date)::INTEGER AS order_day,
    EXTRACT(ISODOW FROM order_date)::INTEGER AS order_day_of_week,
    COUNT(*) AS record_count
FROM public.supply_chain
GROUP BY
    EXTRACT(YEAR FROM order_date),
    EXTRACT(MONTH FROM order_date),
    EXTRACT(DAY FROM order_date),
    EXTRACT(ISODOW FROM order_date)
ORDER BY
    order_year,
    order_month,
    order_day;
--Order-Time Feature Preview
SELECT
    order_id,
    order_date,
    EXTRACT(YEAR FROM order_date)::INTEGER AS order_year,
    EXTRACT(MONTH FROM order_date)::INTEGER AS order_month,
    EXTRACT(ISODOW FROM order_date)::INTEGER AS order_day_of_week,
    late_delivery_risk
FROM public.supply_chain
LIMIT 10;
--Order-Value Features
SELECT
    order_id,
    order_item_quantity,
    order_item_product_price,
    order_item_discount,
    order_item_discount_rate,
    sales,
    order_item_total,
    order_profit_per_order,
    order_item_profit_ratio,
    late_delivery_risk
FROM public.supply_chain
LIMIT 10;
--Operational Features.
SELECT
    order_id,
    shipping_mode,
    days_for_shipment_scheduled,
    market,
    order_region,
    order_country,
    customer_segment,
    department_name,
    category_name,
    late_delivery_risk
FROM public.supply_chain
LIMIT 10;
--Verification query
SELECT
    category_name,
    late_delivery_risk
FROM public.supply_chain
LIMIT 10;
--Categorical Feature Cardinality
SELECT
    COUNT(DISTINCT shipping_mode) AS shipping_modes,
    COUNT(DISTINCT market) AS markets,
    COUNT(DISTINCT order_region) AS regions,
    COUNT(DISTINCT order_country) AS countries,
    COUNT(DISTINCT customer_segment) AS customer_segments,
    COUNT(DISTINCT department_name) AS departments,
    COUNT(DISTINCT category_name) AS categories
FROM public.supply_chain;
--Build Baseline ML Dataset
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name = 'ml_delivery_risk';
--Create ML Dataset
CREATE TABLE public.ml_delivery_risk AS
SELECT
    EXTRACT(YEAR FROM order_date)::INTEGER AS order_year,
    EXTRACT(MONTH FROM order_date)::INTEGER AS order_month,
    EXTRACT(ISODOW FROM order_date)::INTEGER AS order_day_of_week,
    shipping_mode,
    days_for_shipment_scheduled,
    market,
    order_region,
    customer_segment,
    department_name,
    category_name,
    order_item_quantity,
    order_item_product_price,
    order_item_discount_rate,
    sales,
    order_item_profit_ratio,
    late_delivery_risk
FROM public.supply_chain;
--Verify ML Dataset.
--Query 1: Check total rows and target classes
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT late_delivery_risk) AS target_classes
FROM public.ml_delivery_risk;
--Preview ML Dataset
SELECT *
FROM public.ml_delivery_risk
LIMIT 10;
--Financial Feature Range Check
SELECT
    MIN(order_item_product_price) AS min_product_price,
    MAX(order_item_product_price) AS max_product_price,
    MIN(order_item_discount_rate) AS min_discount_rate,
    MAX(order_item_discount_rate) AS max_discount_rate,
    MIN(sales) AS min_sales,
    MAX(sales) AS max_sales,
    MIN(order_item_profit_ratio) AS min_profit_ratio,
    MAX(order_item_profit_ratio) AS max_profit_ratio
FROM public.ml_delivery_risk;
--Export ML Dataset:
SELECT *
FROM public.ml_delivery_risk;

  










































