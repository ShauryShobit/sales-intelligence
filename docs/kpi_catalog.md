# KPI catalogue

A **valid sale** is any order whose status is not canceled or unavailable. Sales KPIs count only order lines of valid sales. Values are in R$. Tax is not available as a separate field. Returns and discounts are unavailable.

| KPI | Definition |
|---|---|
| Sales | Sum of item price. Freight excluded. With no discount field, gross and net sales are the same |
| Orders | Distinct valid orders with at least one line |
| Units | Count of valid order lines |
| AOV | Sales / Orders |
| Freight % | Freight value / Sales |
| MoM growth | (This month - last month) / last month; blank if last month is 0 |
| Repeat customer rate | Customers with 2+ orders / customers with 1+ order |
| Delivery days | Delivered date - purchase date (delivered orders) |
| Late delivery rate | Delivered after the estimated date / delivered orders with a delivery date |
| Average review score | Mean of the latest review per delivered order |
| Non-sale order rate | Canceled and unavailable orders / all orders |

Trends use January 2017 to August 2018; earlier and later months are treated as incomplete (check with query Q2).
