# Data quality report

Source: `sql/04_quality_checks.sql` on the full dataset. All reconciliations in `03_transform.sql` matched: 112,650 order lines, 99,441 orders, item value R$13,591,643.70, payment value R$16,008,872.12, 99,224 reviews.

No duplicate order or line keys, orphan lines, unknown products or customers, non-positive prices, negative freight or out-of-range review scores were found.

| Issue | Count | Severity | Treatment | Residual risk |
|---|---|---|---|---|
| Superseded reviews | 551 | Low | Latest review kept | An earlier opinion is ignored |
| Products without category | 610 | Medium | Labelled `unknown` | Category totals miss these products |
| Products with untranslated category | 13 | Low | Portuguese name kept | Mixed-language labels |
| Products with zero weight | 4 | Low | Weight not used | None for current KPIs |
| Payment differs from items + freight by over R$1 | 249 | Medium | Sales use item price | Cause not established |
| Orders without items | 775 | Medium | Kept and flagged; not counted in Orders | Their value is missing from Sales |
| Orders without payment | 1 | Low | Kept and flagged | Negligible |
| Carrier date before approval | 1,359 | Low | Approval date not used in KPIs | Timestamps may be unreliable |
| Delivered before carrier pickup | 23 | Low | Kept and flagged | Slight effect on delivery days |
| Delivered status without delivery date | 8 | Low | Excluded from delivery KPIs | Negligible |
| Delivery date on non-delivered order | 6 | Low | Excluded from delivery KPIs | Negligible |
