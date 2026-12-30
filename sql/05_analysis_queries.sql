-- Analysis. Run after 03_transform.sql. Definitions: docs/kpi_catalog.md
\set ON_ERROR_STOP on
\pset pager off

CREATE OR REPLACE VIEW analytics.vw_sales_line AS
SELECT f.order_id, f.order_item_id, f.order_date, date_trunc('month',f.order_date)::date AS month,
       f.customer_key, p.product_key, p.category, g.state, f.price, f.freight_value
FROM analytics.fact_sales f
JOIN analytics.dim_product p USING (product_key)
JOIN analytics.dim_geography g USING (geography_key)
WHERE f.is_valid_sale;

CREATE OR REPLACE VIEW analytics.vw_delivery AS
SELECT o.order_id, o.order_date, g.state, o.delivery_days, o.delay_days, o.is_late, o.review_score
FROM analytics.fact_orders o
JOIN analytics.dim_geography g USING (geography_key)
WHERE o.order_status='delivered' AND o.delivered_date IS NOT NULL;

\qecho Q1. How big is the business overall?
SELECT sum(price) AS sales, count(DISTINCT order_id) AS orders, count(*) AS units,
  round(sum(price)/nullif(count(DISTINCT order_id),0),2) AS aov,
  round(100*sum(freight_value)/nullif(sum(price),0),2) AS freight_pct
FROM analytics.vw_sales_line;

\qecho Q2. Which months are complete enough for trends?
SELECT to_char(month,'YYYY-MM') AS month, count(DISTINCT order_id) AS orders, sum(price) AS sales,
  count(DISTINCT order_date) AS active_days
FROM analytics.vw_sales_line GROUP BY 1 ORDER BY 1;

\qecho Q3. Month-on-month growth, Jan 2017 to Aug 2018
WITH m AS (SELECT month, sum(price) AS sales FROM analytics.vw_sales_line
  WHERE order_date >= '2017-01-01' AND order_date < '2018-09-01' GROUP BY month)
SELECT to_char(month,'YYYY-MM') AS month, sales,
  round(100*(sales-lag(sales) OVER w)/nullif(lag(sales) OVER w,0),1) AS mom_pct
FROM m WINDOW w AS (ORDER BY month) ORDER BY 1;

\qecho Q4. Same period year on year (Jan-Aug)
SELECT extract(year FROM order_date) AS year, sum(price) AS sales,
  count(DISTINCT order_id) AS orders,
  round(sum(price)/count(DISTINCT order_id),2) AS aov
FROM analytics.vw_sales_line
WHERE extract(month FROM order_date)<=8 AND extract(year FROM order_date) IN (2017,2018)
GROUP BY 1 ORDER BY 1;

\qecho Q5. Top 10 categories
SELECT category, sum(price) AS sales, count(*) AS units,
  round(100*sum(price)/sum(sum(price)) OVER (),2) AS share_pct
FROM analytics.vw_sales_line GROUP BY category ORDER BY sales DESC LIMIT 10;

\qecho Q6. Bottom 10 categories
SELECT category, sum(price) AS sales, count(*) AS units
FROM analytics.vw_sales_line GROUP BY category ORDER BY sales LIMIT 10;

\qecho Q7. Which large categories are growing or shrinking? (May-Aug, 2018 against 2017)
SELECT category,
  sum(price) FILTER (WHERE extract(year FROM order_date)=2017) AS sales_2017,
  sum(price) FILTER (WHERE extract(year FROM order_date)=2018) AS sales_2018,
  round(100*(sum(price) FILTER (WHERE extract(year FROM order_date)=2018)
    / nullif(sum(price) FILTER (WHERE extract(year FROM order_date)=2017),0) - 1),1) AS growth_pct
FROM analytics.vw_sales_line
WHERE extract(month FROM order_date) BETWEEN 5 AND 8 AND extract(year FROM order_date) IN (2017,2018)
GROUP BY category ORDER BY sum(price) DESC LIMIT 10;

\qecho Q8. Sales, AOV and freight burden by state
SELECT state, sum(price) AS sales, count(DISTINCT order_id) AS orders,
  round(sum(price)/count(DISTINCT order_id),2) AS aov,
  round(100*sum(freight_value)/sum(price),1) AS freight_pct
FROM analytics.vw_sales_line GROUP BY state ORDER BY sales DESC;

\qecho Q9. Overall delivery performance
SELECT count(*) AS delivered, round(avg(delivery_days),1) AS avg_days,
  count(*) FILTER (WHERE is_late) AS late,
  round(100.0*count(*) FILTER (WHERE is_late)/count(*),2) AS late_pct
FROM analytics.vw_delivery;

\qecho Q10. Delivery delay by state
SELECT state, count(*) AS delivered, round(avg(delivery_days),1) AS avg_days,
  round(100.0*count(*) FILTER (WHERE is_late)/count(*),1) AS late_pct,
  round(avg(review_score),2) AS avg_score
FROM analytics.vw_delivery GROUP BY state ORDER BY late_pct DESC;

\qecho Q11. Do later orders get lower review scores?
SELECT CASE WHEN delay_days<=0 THEN '1. on time or early' WHEN delay_days<=3 THEN '2. 1-3 days late'
  WHEN delay_days<=7 THEN '3. 4-7 days late' ELSE '4. 8+ days late' END AS delay_band,
  count(review_score) AS reviewed, round(avg(review_score),2) AS avg_score,
  round(100.0*count(*) FILTER (WHERE review_score<=2)/nullif(count(review_score),0),1) AS low_score_pct
FROM analytics.vw_delivery GROUP BY 1 ORDER BY 1;

\qecho Q12. Late delivery rate by month
SELECT to_char(order_date,'YYYY-MM') AS month, count(*) AS delivered,
  round(100.0*count(*) FILTER (WHERE is_late)/count(*),1) AS late_pct
FROM analytics.vw_delivery GROUP BY 1 HAVING count(*)>=100 ORDER BY 1;

\qecho Q13. How many customers buy again?
WITH c AS (SELECT customer_key, count(DISTINCT order_id) AS orders, sum(price) AS sales
  FROM analytics.vw_sales_line GROUP BY customer_key)
SELECT count(*) AS customers, count(*) FILTER (WHERE orders>=2) AS repeat_customers,
  round(100.0*count(*) FILTER (WHERE orders>=2)/count(*),2) AS repeat_pct,
  round(100*sum(sales) FILTER (WHERE orders>=2)/sum(sales),2) AS repeat_sales_pct
FROM c;

\qecho Q14. Leakage: orders that did not become sales
SELECT order_status, count(*) AS orders, sum(payment_value) AS payment_value,
  round(100.0*count(*)/(SELECT count(*) FROM analytics.fact_orders),2) AS pct_of_all_orders
FROM analytics.fact_orders WHERE NOT is_valid_sale GROUP BY order_status;

\qecho Q15. Categories where freight is high against price (R$50,000+ sales)
SELECT category, sum(price) AS sales, round(100*sum(freight_value)/sum(price),1) AS freight_pct
FROM analytics.vw_sales_line GROUP BY category HAVING sum(price)>=50000
ORDER BY freight_pct DESC LIMIT 10;

\qecho Q16. Pareto: share of sales from the top 20 percent of products
WITH p AS (SELECT product_key, sum(price) AS sales FROM analytics.vw_sales_line GROUP BY product_key),
r AS (SELECT sales, row_number() OVER (ORDER BY sales DESC, product_key) AS rn, count(*) OVER () AS n FROM p)
SELECT max(n) AS products_sold, count(*) FILTER (WHERE rn<=ceil(n*0.2)) AS top_products,
  round(100*sum(sales) FILTER (WHERE rn<=ceil(n*0.2))/sum(sales),2) AS top_20pct_share
FROM r;

\qecho Q17. Cohort retention: percent of each first-purchase month buying again (blank = not yet observable)
WITH a AS (SELECT DISTINCT customer_key, month FROM analytics.vw_sales_line WHERE month < '2018-09-01'),
f AS (SELECT customer_key, min(month) AS cohort FROM a GROUP BY customer_key),
x AS (SELECT f.cohort, a.customer_key,
  (extract(year FROM a.month)-extract(year FROM f.cohort))*12
  + extract(month FROM a.month)-extract(month FROM f.cohort) AS n
  FROM a JOIN f USING (customer_key) WHERE f.cohort >= '2017-01-01'),
k(n) AS (VALUES (1),(2),(3),(6)),
s AS (SELECT cohort, count(DISTINCT customer_key) AS size FROM x GROUP BY cohort),
r AS (SELECT s.cohort, s.size, k.n,
  CASE WHEN s.cohort + make_interval(months => k.n) < date '2018-09-01'
    THEN round(100.0*count(x.customer_key)/s.size,2) END AS pct
  FROM s CROSS JOIN k LEFT JOIN x ON x.cohort=s.cohort AND x.n=k.n
  GROUP BY s.cohort, s.size, k.n)
SELECT to_char(cohort,'YYYY-MM') AS cohort, size,
  max(pct) FILTER (WHERE n=1) AS month_1, max(pct) FILTER (WHERE n=2) AS month_2,
  max(pct) FILTER (WHERE n=3) AS month_3, max(pct) FILTER (WHERE n=6) AS month_6
FROM r GROUP BY cohort, size ORDER BY 1;
