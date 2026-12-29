# Architecture

CSV files -> staging (text) -> analytics (star schema) -> Power BI

```mermaid
erDiagram
  dim_date ||--o{ fact_sales : order_date
  dim_date ||--o{ fact_orders : order_date
  dim_customer ||--o{ fact_sales : customer_key
  dim_customer ||--o{ fact_orders : customer_key
  dim_geography ||--o{ fact_sales : geography_key
  dim_geography ||--o{ fact_orders : geography_key
  dim_product ||--o{ fact_sales : product_key
```
