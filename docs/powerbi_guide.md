# Power BI build guide

## 1. Load
First run `sql/06_powerbi_support.sql`.
Power BI Desktop > Get data > PostgreSQL database. Server `localhost`, database `sales_intelligence`, Import. Sign in under **Database** with `postgres`. If asked about an unencrypted connection, accept (local machine).
Select from `analytics`: dim_date, dim_customer, dim_product, dim_geography, fact_sales, fact_orders, vw_cohort. Rename each to remove the `analytics ` prefix.

## 2. Model
- File > Options > Current file > Data load: turn off Auto date/time.
- Relationships (one-to-many, single direction, dimension filters fact):
  dim_date[date] to fact_sales[order_date] and fact_orders[order_date];
  dim_customer[customer_key], dim_geography[geography_key] to both facts;
  dim_product[product_key] to fact_sales. vw_cohort stays unrelated.
- Mark dim_date as date table. Sort month_name by month_number.
- Hide key columns.

## 3. Measures (New measure, one at a time)
```DAX
Sales = CALCULATE(SUM(fact_sales[price]), fact_sales[is_valid_sale] = TRUE())
Orders = CALCULATE(DISTINCTCOUNT(fact_sales[order_id]), fact_sales[is_valid_sale] = TRUE())
Units = CALCULATE(COUNTROWS(fact_sales), fact_sales[is_valid_sale] = TRUE())
AOV = DIVIDE([Sales], [Orders])
Freight % = DIVIDE(CALCULATE(SUM(fact_sales[freight_value]), fact_sales[is_valid_sale] = TRUE()), [Sales])
Sales PM = CALCULATE([Sales], DATEADD(dim_date[date], -1, MONTH))
MoM % = IF(HASONEVALUE(dim_date[year_month]), DIVIDE([Sales] - [Sales PM], [Sales PM]))
Customers = CALCULATE(DISTINCTCOUNT(fact_sales[customer_key]), fact_sales[is_valid_sale] = TRUE())
Repeat Customers = COUNTROWS(FILTER(VALUES(fact_sales[customer_key]), [Orders] >= 2))
Repeat Rate = DIVIDE([Repeat Customers], [Customers])
Delivered Orders = CALCULATE(COUNTROWS(fact_orders), fact_orders[order_status] = "delivered", NOT ISBLANK(fact_orders[delivered_date]))
Late Orders = CALCULATE([Delivered Orders], fact_orders[is_late] = TRUE())
Late % = DIVIDE([Late Orders], [Delivered Orders])
Avg Delivery Days = CALCULATE(AVERAGE(fact_orders[delivery_days]), fact_orders[order_status] = "delivered", NOT ISBLANK(fact_orders[delivered_date]))
Avg Review = CALCULATE(AVERAGE(fact_orders[review_score]), fact_orders[order_status] = "delivered", NOT ISBLANK(fact_orders[delivered_date]))
Non-sale Orders = CALCULATE(COUNTROWS(fact_orders), fact_orders[is_valid_sale] = FALSE())
```
Calculated columns on fact_orders (New column):
```DAX
Delay Band = SWITCH(TRUE(), ISBLANK(fact_orders[delay_days]), BLANK(), fact_orders[delay_days] <= 0, "1. On time or early", fact_orders[delay_days] <= 3, "2. 1-3 days late", fact_orders[delay_days] <= 7, "3. 4-7 days late", "4. 8+ days late")
Customer Type = SWITCH(TRUE(), ISBLANK(fact_orders[customer_order_number]), BLANK(), fact_orders[customer_order_number] = 1, "New", "Repeat")
```
Format money as R$, rates as %.

## 4. Pages
| Page | Visuals | Slicers |
|---|---|---|
| A. Executive overview | Cards: Sales, Orders, AOV, MoM %. Line: Sales by year_month. Bar: Sales by state. Bar: Sales by category (top 10). Text: "Data as of Aug 2018" | year, state |
| B. Product and freight | Matrix: category by Sales, Units, Freight %. Bar: bottom 10 categories. Scatter: category Sales vs Freight % | year, category |
| C. Customers | Cards: Customers, Repeat Rate. Column: Count of order_id by Customer Type. Matrix from vw_cohort: cohort (rows), months_after (columns), retention_pct (values, average) | year, state |
| D. Operations | Cards: Late %, Avg Delivery Days, Avg Review, Non-sale Orders. Bar: Late % by state. Column: Avg Review by Delay Band. Line: Late % by year_month | year, state |

- On page A add a visual-level filter to the line chart: date from 1 Jan 2017 to 31 Aug 2018. Do the same on page D's line.
- No category slicer on pages C or D: product does not filter fact_orders.
- Title the cohort matrix "All customers, Jan 2017 to Aug 2018 (slicers do not apply)".
- One accent colour, descriptive titles, alt text, a reset button (bookmark), no 3D.

Save as `powerbi/sales_intelligence.pbix`.
