# Test log: SQL against Power BI

| ID | Filter and measure | Expected (SQL) | Power BI | Pass/Fail | Screenshot |
|---|---|---|---|---|---|
| T1 | No filter: Sales / Orders / AOV | 13,494,400.74 / 98,199 / 137.42 | | | |
| T2 | Month boundary, Nov 2017: Sales / Orders | 1,003,862.14 / 7,421 | | | |
| T3 | Year boundary, Jan 2018: MoM % | 27.4% | | | |
| T4 | SP, 2018: Sales / Orders / AOV | from 06 | | | |
| T5 | health_beauty, Nov 2017: Sales / Orders / AOV | from 06 | | | |
| T6 | RJ, 2018: Late % | from 06 | | | |
| T7 | No filter: Repeat Rate / Late % | 3.04% / 6.77% | | | |
| T8 | Zero denominator: year 2016, month Nov | AOV blank, no error | | | |
| T9 | Slicers change only the intended visuals (cohort matrix stays fixed) | pass | | | |
