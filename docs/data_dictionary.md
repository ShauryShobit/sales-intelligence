# Data dictionary (analytics schema)

## Grain
- `fact_sales`: one row per order line (one unit).
- `fact_orders`: one row per order, including orders with no lines. Delivery, review and payment values live here so they are not repeated per line.

## Fields
S = source, D = derived.

| Table | Field | Type | Rule |
|---|---|---|---|
| both facts | order_id (S), order_status (S) | text | trimmed, lower-case status |
| both facts | order_date (D) | date | date of purchase timestamp |
| both facts | is_valid_sale (D) | boolean | status is not canceled or unavailable |
| both facts | customer_key, geography_key (D) | int | surrogate keys |
| fact_sales | order_item_id (S) | int | line number within the order |
| fact_sales | product_key (D) | int | surrogate key |
| fact_sales | price, freight_value (S) | numeric | R$ |
| fact_orders | customer_order_number (D) | int | 1 = first valid order; blank if not valid |
| fact_orders | item_count, items_value, freight_value (D) | numeric | sum of lines; 0 if none |
| fact_orders | payment_value (D) | numeric | sum of payments; blank if none |
| fact_orders | delivered_date, estimated_date (S) | date | time removed |
| fact_orders | delivery_days (D) | int | delivered minus purchase date |
| fact_orders | delay_days (D) | int | delivered minus estimated; positive = late |
| fact_orders | is_late (D) | boolean | blank if not delivered |
| fact_orders | review_score (S) | int | latest answered review |
| dim_date | date, year, quarter, month_number, month_name, year_month (D) | | full calendar years |
| dim_customer | customer_unique_id (S), first_purchase_date, valid_orders (D) | | one row per person |
| dim_product | product_id (S), category (D) | text | English name, else Portuguese, else unknown |
| dim_geography | state, city (S) | text | trimmed; state upper, city lower |

## Not modelled
Geolocation and sellers are loaded to staging only; no business question needs them. Review comment text is not used.
