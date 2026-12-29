-- Builds the star schema from staging. Safe to re-run. Staging is never changed.
\set ON_ERROR_STOP on
\pset pager off
BEGIN;

DROP TABLE IF EXISTS analytics.fact_sales, analytics.fact_orders, analytics.dim_date,
  analytics.dim_customer, analytics.dim_product, analytics.dim_geography,
  exceptions.order_reviews, exceptions.order_flags CASCADE;

-- Typed, trimmed working copies
CREATE TEMP TABLE t_orders ON COMMIT DROP AS
SELECT o.order_id, o.customer_id,
  lower(trim(o.order_status)) AS order_status,
  lower(trim(o.order_status)) NOT IN ('canceled','unavailable') AS is_valid_sale,
  to_timestamp(o.order_purchase_timestamp,'YYYY-MM-DD HH24:MI:SS')::timestamp AS purchase_ts,
  to_timestamp(nullif(o.order_approved_at,''),'YYYY-MM-DD HH24:MI:SS')::timestamp AS approved_ts,
  to_timestamp(nullif(o.order_delivered_carrier_date,''),'YYYY-MM-DD HH24:MI:SS')::timestamp AS carrier_ts,
  to_timestamp(nullif(o.order_delivered_customer_date,''),'YYYY-MM-DD HH24:MI:SS')::timestamp AS delivered_ts,
  to_timestamp(o.order_estimated_delivery_date,'YYYY-MM-DD HH24:MI:SS')::date AS estimated_date,
  c.customer_unique_id,
  lower(trim(c.customer_city)) AS city,
  upper(trim(c.customer_state)) AS state
FROM staging.orders o
JOIN staging.customers c USING (customer_id);

CREATE TEMP TABLE t_items ON COMMIT DROP AS
SELECT order_id, order_item_id::int AS order_item_id, product_id, seller_id,
  price::numeric(12,2) AS price, freight_value::numeric(12,2) AS freight_value
FROM staging.order_items;

-- One review per order: the most recently answered
CREATE TEMP TABLE t_reviews ON COMMIT DROP AS
SELECT order_id, review_id, review_score::int AS review_score,
  row_number() OVER (PARTITION BY order_id
    ORDER BY review_answer_timestamp DESC, review_id) AS rn
FROM staging.order_reviews;

CREATE TABLE exceptions.order_reviews AS
SELECT order_id, review_id, review_score, 'superseded by a later review' AS reason
FROM t_reviews WHERE rn > 1;

-- Dimensions
CREATE TABLE analytics.dim_date AS
SELECT d::date AS date,
  extract(year FROM d)::int AS year,
  extract(quarter FROM d)::int AS quarter,
  extract(month FROM d)::int AS month_number,
  to_char(d,'Mon') AS month_name,
  to_char(d,'YYYY-MM') AS year_month
FROM (SELECT date_trunc('year', min(purchase_ts)) AS first_day,
             date_trunc('year', max(purchase_ts)) + interval '1 year - 1 day' AS last_day
      FROM t_orders) r,
     generate_series(r.first_day, r.last_day, interval '1 day') d;
ALTER TABLE analytics.dim_date ADD PRIMARY KEY (date);

CREATE TABLE analytics.dim_geography AS
SELECT row_number() OVER (ORDER BY state, city)::int AS geography_key, state, city
FROM (SELECT DISTINCT state, city FROM t_orders) g;
ALTER TABLE analytics.dim_geography ADD PRIMARY KEY (geography_key);

CREATE TABLE analytics.dim_customer AS
SELECT row_number() OVER (ORDER BY customer_unique_id)::int AS customer_key,
  customer_unique_id,
  min(purchase_ts) FILTER (WHERE is_valid_sale)::date AS first_purchase_date,
  count(*) FILTER (WHERE is_valid_sale)::int AS valid_orders
FROM t_orders GROUP BY customer_unique_id;
ALTER TABLE analytics.dim_customer ADD PRIMARY KEY (customer_key);

CREATE TABLE analytics.dim_product AS
SELECT row_number() OVER (ORDER BY p.product_id)::int AS product_key,
  p.product_id,
  coalesce(t.product_category_name_english, nullif(p.product_category_name,''), 'unknown') AS category
FROM staging.products p
LEFT JOIN staging.category_translation t
  ON t.product_category_name = p.product_category_name;
ALTER TABLE analytics.dim_product ADD PRIMARY KEY (product_key);

-- Facts
CREATE TABLE analytics.fact_sales AS
SELECT i.order_id, i.order_item_id, o.purchase_ts::date AS order_date,
  c.customer_key, p.product_key, g.geography_key,
  o.order_status, o.is_valid_sale, i.price, i.freight_value
FROM t_items i
JOIN t_orders o USING (order_id)
JOIN analytics.dim_customer c USING (customer_unique_id)
JOIN analytics.dim_product p USING (product_id)
JOIN analytics.dim_geography g ON g.state = o.state AND g.city = o.city;
ALTER TABLE analytics.fact_sales ADD PRIMARY KEY (order_id, order_item_id);

CREATE TABLE analytics.fact_orders AS
WITH items AS (
  SELECT order_id, count(*)::int AS item_count, sum(price) AS items_value,
         sum(freight_value) AS freight_value
  FROM t_items GROUP BY order_id),
payments AS (
  SELECT order_id, sum(payment_value::numeric(12,2)) AS payment_value
  FROM staging.order_payments GROUP BY order_id),
seq AS (
  SELECT order_id, row_number() OVER (PARTITION BY customer_unique_id
           ORDER BY purchase_ts, order_id)::int AS customer_order_number
  FROM t_orders WHERE is_valid_sale)
SELECT o.order_id, o.purchase_ts::date AS order_date, c.customer_key, g.geography_key,
  o.order_status, o.is_valid_sale, s.customer_order_number,
  coalesce(i.item_count,0) AS item_count,
  coalesce(i.items_value,0) AS items_value,
  coalesce(i.freight_value,0) AS freight_value,
  p.payment_value,
  o.delivered_ts::date AS delivered_date,
  o.estimated_date,
  o.delivered_ts::date - o.purchase_ts::date AS delivery_days,
  o.delivered_ts::date - o.estimated_date AS delay_days,
  o.delivered_ts::date > o.estimated_date AS is_late,
  r.review_score
FROM t_orders o
JOIN analytics.dim_customer c USING (customer_unique_id)
JOIN analytics.dim_geography g ON g.state = o.state AND g.city = o.city
LEFT JOIN items i USING (order_id)
LEFT JOIN payments p USING (order_id)
LEFT JOIN seq s USING (order_id)
LEFT JOIN t_reviews r ON r.order_id = o.order_id AND r.rn = 1;
ALTER TABLE analytics.fact_orders ADD PRIMARY KEY (order_id);

-- Suspicious orders are flagged, not removed
CREATE TABLE exceptions.order_flags AS
SELECT o.order_id, f.reason
FROM t_orders o
LEFT JOIN (SELECT DISTINCT order_id FROM t_items) i USING (order_id)
CROSS JOIN LATERAL (VALUES
  ('no order items', i.order_id IS NULL),
  ('no payment record', NOT EXISTS (SELECT 1 FROM staging.order_payments p WHERE p.order_id = o.order_id)),
  ('delivered status without delivery date', o.order_status = 'delivered' AND o.delivered_ts IS NULL),
  ('delivery date on a non-delivered order', o.order_status <> 'delivered' AND o.delivered_ts IS NOT NULL),
  ('carrier date before approval', o.carrier_ts < o.approved_ts),
  ('delivered before carrier pickup', o.delivered_ts < o.carrier_ts)
) f(reason, hit)
WHERE f.hit;

COMMIT;

-- Reconciliation: each pair must match
SELECT 'order lines' AS check_name,
  (SELECT count(*) FROM staging.order_items)::numeric AS source,
  (SELECT count(*) FROM analytics.fact_sales)::numeric AS target
UNION ALL SELECT 'orders',
  (SELECT count(*) FROM staging.orders), (SELECT count(*) FROM analytics.fact_orders)
UNION ALL SELECT 'item value',
  (SELECT sum(price::numeric) FROM staging.order_items), (SELECT sum(price) FROM analytics.fact_sales)
UNION ALL SELECT 'payment value',
  (SELECT sum(payment_value::numeric) FROM staging.order_payments), (SELECT sum(payment_value) FROM analytics.fact_orders)
UNION ALL SELECT 'reviews (kept + superseded)',
  (SELECT count(*) FROM staging.order_reviews),
  (SELECT count(review_score) FROM analytics.fact_orders) + (SELECT count(*) FROM exceptions.order_reviews);

SELECT reason, count(*) AS orders FROM exceptions.order_flags GROUP BY reason ORDER BY 2 DESC;
