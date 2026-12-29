# Data

- Dataset: Brazilian E-Commerce Public Dataset by Olist
- Source: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
- Licence: CC BY-NC-SA 4.0 (attribution, non-commercial, share-alike)
- Retrieval date: 29/12/2026
- Put the unzipped CSVs in `data/raw/` and never edit them.

## Column dictionary
All columns below are **source** fields. Headers will be checked against the files during profiling.

| File | Columns |
|---|---|
| olist_orders_dataset.csv | order_id, customer_id, order_status, order_purchase_timestamp, order_approved_at, order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date |
| olist_order_items_dataset.csv | order_id, order_item_id, product_id, seller_id, shipping_limit_date, price, freight_value |
| olist_order_payments_dataset.csv | order_id, payment_sequential, payment_type, payment_installments, payment_value |
| olist_order_reviews_dataset.csv | review_id, order_id, review_score, review_comment_title, review_comment_message, review_creation_date, review_answer_timestamp |
| olist_customers_dataset.csv | customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state |
| olist_products_dataset.csv | product_id, product_category_name, product_name_lenght, product_description_lenght, product_photos_qty, product_weight_g, product_length_cm, product_height_cm, product_width_cm |
| olist_sellers_dataset.csv | seller_id, seller_zip_code_prefix, seller_city, seller_state |
| olist_geolocation_dataset.csv | geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state |
| product_category_name_translation.csv | product_category_name, product_category_name_english |

## Derived, synthetic, unavailable
- Derived: listed in `docs/data_dictionary.md` once the model is built.
- Synthetic: none.
- Unavailable: cost, profit, discount, returns.

## Known limitations
- `customer_id` changes with each order. Use `customer_unique_id` to count repeat customers.
- Each order item row is one unit; there is no quantity column.
- Historical Brazilian data (2016-2018), so it says nothing about current performance.
