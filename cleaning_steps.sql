-- Preview raw data
SELECT *
FROM `intrepid-charge-485812-r5.customer_orders.customer_orders_sheet1`;


-- Standardize order_status values
SELECT
  order_status,
  CASE
    WHEN LOWER(order_status) LIKE '%deliver%' THEN 'Delivered'
    WHEN LOWER(order_status) LIKE '%return%'  THEN 'Returned'
    WHEN LOWER(order_status) LIKE '%refund%'  THEN 'Refunded'
    WHEN LOWER(order_status) LIKE '%pend%'    THEN 'Pending'
    WHEN LOWER(order_status) LIKE '%ship%'    THEN 'Shipped'
    ELSE 'Other'
  END AS cleaned_order_status
FROM `intrepid-charge-485812-r5.customer_orders.customer_orders_sheet1`;


-- Standardize product_name values
-- Bug fix: original code checked order_status instead of product_name
SELECT
  *,
  CASE
    WHEN LOWER(product_name) LIKE '%apple watch%'    THEN 'Apple Watch'
    WHEN LOWER(product_name) LIKE '%samsung galaxy%' THEN 'Samsung Galaxy'
    WHEN LOWER(product_name) LIKE '%google pixel%'   THEN 'Google Pixel'
    WHEN LOWER(product_name) LIKE '%macbook pro%'    THEN 'MacBook Pro'
    WHEN LOWER(product_name) LIKE '%iphone 14%'      THEN 'iPhone 14'
    ELSE 'Other'
  END AS cleaned_product_name
FROM `intrepid-charge-485812-r5.customer_orders.customer_orders_sheet1`;


-- Convert quantity to integer (handles word-based values like 'two')
SELECT
  *,
  CASE
    WHEN LOWER(quantity) = 'two' THEN 2
    ELSE SAFE_CAST(quantity AS INT64)
  END AS cleaned_quantity
FROM `intrepid-charge-485812-r5.customer_orders.customer_orders_sheet1`;


-- Normalize customer names to title case, exclude NULLs
SELECT
  customer_name                AS original_name,
  INITCAP(customer_name)       AS cleaned_customer_name
FROM `intrepid-charge-485812-r5.customer_orders.customer_orders_sheet1`
WHERE customer_name IS NOT NULL;


-- Standardize country values
SELECT
  *,
  CASE
    WHEN LOWER(TRIM(country)) IN ('usa', 'us', 'united states') THEN 'United States'
    WHEN LOWER(TRIM(country)) IN ('uk', 'united kingdom')       THEN 'United Kingdom'
    WHEN LOWER(TRIM(country)) = 'india'                         THEN 'India'
    WHEN LOWER(TRIM(country)) = 'spain'                         THEN 'Spain'
    WHEN LOWER(TRIM(country)) = 'canada'                        THEN 'Canada'
    ELSE country
  END AS cleaned_country
FROM `intrepid-charge-485812-r5.customer_orders.customer_orders_sheet1`;


-- Clean price: remove $ and commas, cast to FLOAT64
SELECT
  *,
  SAFE_CAST(
    REGEXP_REPLACE(TRIM(price), r'[$,]', '') AS FLOAT64
  ) AS cleaned_price
FROM `intrepid-charge-485812-r5.customer_orders.customer_orders_sheet1`;


-- Validate email: flag malformed emails as NULL
SELECT
  *,
  CASE
    WHEN REGEXP_CONTAINS(email, r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
    THEN email
    ELSE NULL
  END AS validated_email
FROM `intrepid-charge-485812-r5.customer_orders.customer_orders_sheet1`;


-- Standardize order_date: handle 3 different date formats
SELECT
  *,
  CASE
    WHEN REGEXP_CONTAINS(order_date, r'^\d{4}-\d{2}-\d{2}$')
      THEN PARSE_DATE('%Y-%m-%d', order_date)
    WHEN REGEXP_CONTAINS(order_date, r'^\d{2}/\d{2}/\d{4}$')
      THEN PARSE_DATE('%m/%d/%Y', order_date)
    WHEN REGEXP_CONTAINS(order_date, r'^\d{4}/\d{2}/\d{2}$')
      THEN PARSE_DATE('%Y/%m/%d', order_date)
  END AS cleaned_order_date
FROM `intrepid-charge-485812-r5.customer_orders.customer_orders_sheet1`;


-- Remove duplicate orders, keeping the earliest order_id per email + product
SELECT *
FROM (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY LOWER(TRIM(email)), LOWER(TRIM(product_name))
      ORDER BY order_id
    ) AS row_num
  FROM `intrepid-charge-485812-r5.customer_orders.customer_orders_sheet1`
) AS deduplicated
WHERE row_num = 1;