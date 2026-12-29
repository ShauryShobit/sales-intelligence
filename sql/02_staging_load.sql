-- Run with psql from the repo root. Safe to re-run: staging tables are rebuilt.
\set ON_ERROR_STOP on
\encoding UTF8

DROP TABLE IF EXISTS staging.orders;
CREATE TABLE staging.orders (
  order_id text,
  customer_id text,
  order_status text,
  order_purchase_timestamp text,
  order_approved_at text,
  order_delivered_carrier_date text,
  order_delivered_customer_date text,
  order_estimated_delivery_date text,
  loaded_at timestamptz DEFAULT now(),
  source_file text DEFAULT 'olist_orders_dataset.csv',
  batch_id int DEFAULT 1
);
\copy staging.orders (order_id, customer_id, order_status, order_purchase_timestamp, order_approved_at, order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date) FROM 'data/raw/olist_orders_dataset.csv' WITH (FORMAT csv, HEADER match, ENCODING 'UTF8')

DROP TABLE IF EXISTS staging.order_items;
CREATE TABLE staging.order_items (
  order_id text,
  order_item_id text,
  product_id text,
  seller_id text,
  shipping_limit_date text,
  price text,
  freight_value text,
  loaded_at timestamptz DEFAULT now(),
  source_file text DEFAULT 'olist_order_items_dataset.csv',
  batch_id int DEFAULT 1
);
\copy staging.order_items (order_id, order_item_id, product_id, seller_id, shipping_limit_date, price, freight_value) FROM 'data/raw/olist_order_items_dataset.csv' WITH (FORMAT csv, HEADER match, ENCODING 'UTF8')

DROP TABLE IF EXISTS staging.order_payments;
CREATE TABLE staging.order_payments (
  order_id text,
  payment_sequential text,
  payment_type text,
  payment_installments text,
  payment_value text,
  loaded_at timestamptz DEFAULT now(),
  source_file text DEFAULT 'olist_order_payments_dataset.csv',
  batch_id int DEFAULT 1
);
\copy staging.order_payments (order_id, payment_sequential, payment_type, payment_installments, payment_value) FROM 'data/raw/olist_order_payments_dataset.csv' WITH (FORMAT csv, HEADER match, ENCODING 'UTF8')

DROP TABLE IF EXISTS staging.order_reviews;
CREATE TABLE staging.order_reviews (
  review_id text,
  order_id text,
  review_score text,
  review_comment_title text,
  review_comment_message text,
  review_creation_date text,
  review_answer_timestamp text,
  loaded_at timestamptz DEFAULT now(),
  source_file text DEFAULT 'olist_order_reviews_dataset.csv',
  batch_id int DEFAULT 1
);
\copy staging.order_reviews (review_id, order_id, review_score, review_comment_title, review_comment_message, review_creation_date, review_answer_timestamp) FROM 'data/raw/olist_order_reviews_dataset.csv' WITH (FORMAT csv, HEADER match, ENCODING 'UTF8')

DROP TABLE IF EXISTS staging.customers;
CREATE TABLE staging.customers (
  customer_id text,
  customer_unique_id text,
  customer_zip_code_prefix text,
  customer_city text,
  customer_state text,
  loaded_at timestamptz DEFAULT now(),
  source_file text DEFAULT 'olist_customers_dataset.csv',
  batch_id int DEFAULT 1
);
\copy staging.customers (customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state) FROM 'data/raw/olist_customers_dataset.csv' WITH (FORMAT csv, HEADER match, ENCODING 'UTF8')

DROP TABLE IF EXISTS staging.products;
CREATE TABLE staging.products (
  product_id text,
  product_category_name text,
  product_name_lenght text,
  product_description_lenght text,
  product_photos_qty text,
  product_weight_g text,
  product_length_cm text,
  product_height_cm text,
  product_width_cm text,
  loaded_at timestamptz DEFAULT now(),
  source_file text DEFAULT 'olist_products_dataset.csv',
  batch_id int DEFAULT 1
);
\copy staging.products (product_id, product_category_name, product_name_lenght, product_description_lenght, product_photos_qty, product_weight_g, product_length_cm, product_height_cm, product_width_cm) FROM 'data/raw/olist_products_dataset.csv' WITH (FORMAT csv, HEADER match, ENCODING 'UTF8')

DROP TABLE IF EXISTS staging.sellers;
CREATE TABLE staging.sellers (
  seller_id text,
  seller_zip_code_prefix text,
  seller_city text,
  seller_state text,
  loaded_at timestamptz DEFAULT now(),
  source_file text DEFAULT 'olist_sellers_dataset.csv',
  batch_id int DEFAULT 1
);
\copy staging.sellers (seller_id, seller_zip_code_prefix, seller_city, seller_state) FROM 'data/raw/olist_sellers_dataset.csv' WITH (FORMAT csv, HEADER match, ENCODING 'UTF8')

DROP TABLE IF EXISTS staging.geolocation;
CREATE TABLE staging.geolocation (
  geolocation_zip_code_prefix text,
  geolocation_lat text,
  geolocation_lng text,
  geolocation_city text,
  geolocation_state text,
  loaded_at timestamptz DEFAULT now(),
  source_file text DEFAULT 'olist_geolocation_dataset.csv',
  batch_id int DEFAULT 1
);
\copy staging.geolocation (geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state) FROM 'data/raw/olist_geolocation_dataset.csv' WITH (FORMAT csv, HEADER match, ENCODING 'UTF8')

DROP TABLE IF EXISTS staging.category_translation;
CREATE TABLE staging.category_translation (
  product_category_name text,
  product_category_name_english text,
  loaded_at timestamptz DEFAULT now(),
  source_file text DEFAULT 'product_category_name_translation.csv',
  batch_id int DEFAULT 1
);
\copy staging.category_translation (product_category_name, product_category_name_english) FROM 'data/raw/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- Staging row counts: compare with 00_count_source_rows.ps1
SELECT 'olist_orders_dataset.csv' AS file, count(*) AS row_count FROM staging.orders
UNION ALL
SELECT 'olist_order_items_dataset.csv' AS file, count(*) AS row_count FROM staging.order_items
UNION ALL
SELECT 'olist_order_payments_dataset.csv' AS file, count(*) AS row_count FROM staging.order_payments
UNION ALL
SELECT 'olist_order_reviews_dataset.csv' AS file, count(*) AS row_count FROM staging.order_reviews
UNION ALL
SELECT 'olist_customers_dataset.csv' AS file, count(*) AS row_count FROM staging.customers
UNION ALL
SELECT 'olist_products_dataset.csv' AS file, count(*) AS row_count FROM staging.products
UNION ALL
SELECT 'olist_sellers_dataset.csv' AS file, count(*) AS row_count FROM staging.sellers
UNION ALL
SELECT 'olist_geolocation_dataset.csv' AS file, count(*) AS row_count FROM staging.geolocation
UNION ALL
SELECT 'product_category_name_translation.csv' AS file, count(*) AS row_count FROM staging.category_translation
ORDER BY file;
