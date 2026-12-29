# Decisions

| # | Decision | Reason |
|---|---|---|
| 1 | Dataset: Olist, not UCI Online Retail II | Related tables suit a star schema; has delivery dates and reviews |
| 2 | No synthetic cost table | Revenue is never presented as profit |
| 3 | Raw CSVs not committed | Kept local; download from the source |
| 4 | Two fact tables: order line and order | Order-level values would be double counted on lines |
| 5 | Canceled and unavailable orders are not valid sales | They did not become revenue; kept and flagged for leakage analysis |
| 6 | One review per order: latest answered | Some orders have several reviews |
| 7 | Count customers by customer_unique_id | customer_id changes with every order |
| 8 | Geography comes from each order | A customer can order from different places |
| 9 | Type 1 dimensions | A single static extract; no attribute history to track |
| 10 | Suspicious orders are flagged, not deleted | Keeps totals reconcilable |
