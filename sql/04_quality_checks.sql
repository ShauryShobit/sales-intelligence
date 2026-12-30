-- Data quality checks. One row per check.
\set ON_ERROR_STOP on
\pset pager off

SELECT * FROM (VALUES
 (1,'duplicate order_id', (SELECT count(*)-count(DISTINCT order_id) FROM staging.orders), 'High','none expected'),
 (2,'duplicate order line key', (SELECT count(*)-count(DISTINCT (order_id,order_item_id)) FROM staging.order_items), 'High','none expected'),
 (3,'order lines without an order', (SELECT count(*) FROM staging.order_items i WHERE NOT EXISTS (SELECT 1 FROM staging.orders o WHERE o.order_id=i.order_id)), 'High','excluded by join'),
 (4,'order lines with unknown product', (SELECT count(*) FROM staging.order_items i WHERE NOT EXISTS (SELECT 1 FROM staging.products p WHERE p.product_id=i.product_id)), 'High','excluded by join'),
 (5,'orders with unknown customer', (SELECT count(*) FROM staging.orders o WHERE NOT EXISTS (SELECT 1 FROM staging.customers c WHERE c.customer_id=o.customer_id)), 'High','excluded by join'),
 (6,'price zero or below', (SELECT count(*) FROM staging.order_items WHERE price::numeric<=0), 'High','none expected'),
 (7,'negative freight', (SELECT count(*) FROM staging.order_items WHERE freight_value::numeric<0), 'Medium','none expected'),
 (8,'review score outside 1-5', (SELECT count(*) FROM staging.order_reviews WHERE review_score::int NOT BETWEEN 1 AND 5), 'Medium','none expected'),
 (9,'superseded reviews', (SELECT count(*) FROM exceptions.order_reviews), 'Low','latest review kept'),
 (10,'products without category', (SELECT count(*) FROM staging.products WHERE coalesce(product_category_name,'')=''), 'Medium','labelled unknown'),
 (11,'products with untranslated category', (SELECT count(*) FROM staging.products p WHERE coalesce(p.product_category_name,'')<>'' AND NOT EXISTS (SELECT 1 FROM staging.category_translation t WHERE t.product_category_name=p.product_category_name)), 'Low','Portuguese name kept'),
 (12,'products with zero weight', (SELECT count(*) FROM staging.products WHERE product_weight_g='0'), 'Low','weight not used'),
 (13,'payment differs from items + freight by over R$1', (SELECT count(*) FROM analytics.fact_orders WHERE item_count>0 AND abs(payment_value-items_value-freight_value)>1), 'Medium','sales use item price'),
 (14,'orders without items', (SELECT count(*) FROM exceptions.order_flags WHERE reason='no order items'), 'Medium','kept, flagged'),
 (15,'orders without payment', (SELECT count(*) FROM exceptions.order_flags WHERE reason='no payment record'), 'Low','kept, flagged'),
 (16,'carrier date before approval', (SELECT count(*) FROM exceptions.order_flags WHERE reason='carrier date before approval'), 'Low','approval date not used in KPIs'),
 (17,'delivered before carrier pickup', (SELECT count(*) FROM exceptions.order_flags WHERE reason='delivered before carrier pickup'), 'Low','kept, flagged'),
 (18,'delivered status without delivery date', (SELECT count(*) FROM exceptions.order_flags WHERE reason='delivered status without delivery date'), 'Low','excluded from delivery KPIs'),
 (19,'delivery date on non-delivered order', (SELECT count(*) FROM exceptions.order_flags WHERE reason='delivery date on a non-delivered order'), 'Low','excluded from delivery KPIs')
) q(id, issue, issue_count, severity, treatment) ORDER BY id;
