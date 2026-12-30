-- Cohort view for Power BI, then expected values for the test log.
\set ON_ERROR_STOP on
\pset pager off

CREATE OR REPLACE VIEW analytics.vw_cohort AS
WITH a AS (SELECT DISTINCT customer_key, month FROM analytics.vw_sales_line
           WHERE month BETWEEN '2017-01-01' AND '2018-08-01'),
f AS (SELECT customer_key, min(order_date) AS first_date FROM analytics.vw_sales_line GROUP BY customer_key),
c AS (SELECT customer_key, date_trunc('month',first_date)::date AS cohort FROM f
      WHERE first_date >= '2017-01-01' AND first_date < '2018-09-01'),
s AS (SELECT cohort, count(*) AS size FROM c GROUP BY cohort),
k AS (SELECT s.cohort, s.size, n FROM s CROSS JOIN generate_series(1,6) n
      WHERE s.cohort + make_interval(months => n) < date '2018-09-01')
SELECT to_char(k.cohort,'YYYY-MM') AS cohort, k.n AS months_after, k.size,
  round(100.0*count(a.customer_key)/k.size,2) AS retention_pct
FROM k
LEFT JOIN c ON c.cohort = k.cohort
LEFT JOIN a ON a.customer_key = c.customer_key AND a.month = (k.cohort + make_interval(months => k.n))::date
GROUP BY k.cohort, k.n, k.size;

\qecho T4. State SP, year 2018
SELECT sum(price) AS sales, count(DISTINCT order_id) AS orders,
  round(sum(price)/nullif(count(DISTINCT order_id),0),2) AS aov
FROM analytics.vw_sales_line WHERE state='SP' AND order_date BETWEEN '2018-01-01' AND '2018-12-31';

\qecho T5. Category health_beauty, November 2017
SELECT sum(price) AS sales, count(DISTINCT order_id) AS orders,
  round(sum(price)/nullif(count(DISTINCT order_id),0),2) AS aov
FROM analytics.vw_sales_line WHERE category='health_beauty' AND month='2017-11-01';

\qecho T6. State RJ, year 2018: late delivery rate
SELECT round(100.0*count(*) FILTER (WHERE is_late)/nullif(count(*),0),2) AS late_pct
FROM analytics.vw_delivery WHERE state='RJ' AND order_date BETWEEN '2018-01-01' AND '2018-12-31';
