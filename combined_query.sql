-- Final cleaned query: all standardizations and deduplication in one pass
SELECT
  order_id,

  -- Normalize customer names to title case
  INITCAP(customer_name) AS customer_name,

  -- Validate email: flag malformed emails as NULL
  CASE
    WHEN REGEXP_CONTAINS(email, r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
    THEN email
    ELSE NULL
  END AS email,

  -- Standardize product names (bug fix: was checking order_status instead of product_name)
  CASE
    WHEN LOWER(product_name) LIKE '%apple watch%'    THEN 'Apple Watch'
    WHEN LOWER(product_name) LIKE '%samsung galaxy%' THEN 'Samsung Galaxy'
    WHEN LOWER(product_name) LIKE '%google pixel%'   THEN 'Google Pixel'
    WHEN LOWER(product_name) LIKE '%macbook pro%'    THEN 'MacBook Pro'
    WHEN LOWER(product_name) LIKE '%iphone 14%'      THEN 'iPhone 14'
    ELSE 'Other'
  END AS product_name,

  -- Standardize order status values
  CASE
    WHEN LOWER(order_status) LIKE '%deliver%' THEN 'Delivered'
    WHEN LOWER(order_status) LIKE '%return%'  THEN 'Returned'
    WHEN LOWER(order_status) LIKE '%refund%'  THEN 'Refunded'
    WHEN LOWER(order_status) LIKE '%pend%'    THEN 'Pending'
    WHEN LOWER(order_status) LIKE '%ship%'    THEN 'Shipped'
    ELSE 'Other'
  END AS order_status,

  -- Convert quantity to integer (handles word-based values like 'two')
  CASE
    WHEN LOWER(quantity) = 'two' THEN 2
    ELSE SAFE_CAST(quantity AS INT64)
  END AS quantity,

  -- Standardize country values
  CASE
    WHEN LOWER(TRIM(country)) IN ('usa', 'us', 'united states') THEN 'United States'
    WHEN LOWER(TRIM(country)) IN ('uk', 'united kingdom')       THEN 'United Kingdom'
    WHEN LOWER(TRIM(country)) = 'india'                         THEN 'India'
    WHEN LOWER(TRIM(country)) = 'spain'                         THEN 'Spain'
    WHEN LOWER(TRIM(country)) = 'canada'                        THEN 'Canada'
    ELSE country
  END AS country,

  -- Clean price: remove $ and commas, cast to FLOAT64
  SAFE_CAST(
    REGEXP_REPLACE(TRIM(price), r'[$,]', '') AS FLOAT64
  ) AS price,

  -- Standardize order_date: handle 3 different date formats
  CASE
    WHEN REGEXP_CONTAINS(order_date, r'^\d{4}-\d{2}-\d{2}$')
      THEN PARSE_DATE('%Y-%m-%d', order_date)
    WHEN REGEXP_CONTAINS(order_date, r'^\d{2}/\d{2}/\d{4}$')
      THEN PARSE_DATE('%m/%d/%Y', order_date)
    WHEN REGEXP_CONTAINS(order_date, r'^\d{4}/\d{2}/\d{2}$')
      THEN PARSE_DATE('%Y/%m/%d', order_date)
  END AS order_date

FROM (
  -- Remove duplicates: keep earliest order_id per email + product
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY LOWER(TRIM(email)), LOWER(TRIM(product_name))
      ORDER BY order_id
    ) AS row_num
  FROM `intrepid-charge-485812-r5.customer_orders.customer_orders_sheet1`
  WHERE customer_name IS NOT NULL  -- Exclude rows with missing customer names
) AS deduplicated
WHERE row_num = 1;