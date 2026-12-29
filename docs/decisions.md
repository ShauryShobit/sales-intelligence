# Decisions

| # | Decision | Reason |
|---|---|---|
| 1 | Dataset: Olist, not UCI Online Retail II | Related tables suit a star schema; has delivery dates and reviews |
| 2 | No synthetic cost table | Revenue is never presented as profit |
| 3 | Raw CSVs not committed | Kept local; download from the source |
