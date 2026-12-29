# Business requirements

## Scenario
A fictional retailer's management wants to know where revenue grows, where it leaks and what to do next. The scenario is fictional; the data is real and public (Olist).

## Business questions
1. How do sales and orders change month by month?
2. Which product categories contribute most and least to sales?
3. Which customer states perform well or poorly?
4. Where are deliveries late, and do late orders get lower review scores?
5. How many customers buy again, and how much do they contribute?
6. Where does revenue leak: cancelled or unavailable orders, and high freight relative to price?

## Success criteria
- Raw data stays unchanged and every transformation is traceable.
- SQL and Power BI totals match for the same filters.
- 3-4 report pages and at least 5 evidence-based findings with recommendations and limits.

## Scope
In: data quality, star schema, SQL views, analysis queries, Power BI report, findings, demo video, case study.
Out: profit or margin (no cost data), discount analysis (no discount field), returns (no returns data), forecasting.

## Assumptions
- Currency is Brazilian real (R$).
- Sales means item price. Freight is reported separately.
- Which order statuses count as valid sales will be fixed in the KPI catalogue after profiling.
- Incomplete first and last months will be labelled or excluded from trends.
