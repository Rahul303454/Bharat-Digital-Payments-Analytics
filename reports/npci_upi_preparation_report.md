# NPCI UPI Monthly Dataset Preparation & Validation Report

**Project:** Bharat Digital Payments Analytics (2019–2026)  
**Phase:** Phase 5 — Data Preparation Implementation, Step 4  
**Input:** `data/raw/Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx` (Sheet: `Product Statistics`, read-only)  
**Output:** `data/processed/npci_upi_monthly.csv` (`12` rows × `25` columns, `5,304` bytes, UTF-8)  
**Baseline Hash:** `29EB9036EED9275C4EB8BD079299E68AF84BCB4EFAFB30671DA3B78E22AAB3EE`

---

## 1. Transformation & Cleaning Summary

1. **Chronological Ordering & Date Standardization:** Converted `Month` (`April-2025` – `March-2026`, stored reverse-chronologically in rows `2`–`13`) to ISO `YYYY-MM-DD` (`report_month` from `2025-04-01` to `2026-03-01`) with `fiscal_year = 'FY 2025-26'`, sorted ascending.
2. **Whitespace & Indian Number Parsing:**
   - Stripped trailing `\t` tab characters identified in rows `11`–`13` (`June-2025`, `May-2025`, `April-2025`) for `No. of Banks live on UPI` and `Volume (In Mn.)` without altering numeric values (`had_trailing_whitespace = True`, `trailing_whitespace_fields = 'Banks|Volume'`).
   - Parsed Indian comma-grouped numeric strings (`29,52,542.05`) via `decimal.Decimal` with regex validation before typing.
3. **Data Types & Precision:**
   - `live_banks_count`: nullable `Int64` (`668` to `705`).
   - `volume_mn`, `volume_lakh` (`volume_mn * 10`), and `value_crore`: `float64` with zero unnecessary rounding (`0.0` max error vs `Decimal`).
4. **Traceability & Caveats:**
   - Preserved `original_month_label`, `raw_banks_text`, `raw_volume_text`, `raw_value_text`, original header strings, `source_sheet = 'Product Statistics'`, and `source_row`.
   - **Currency Unit Assumption:** Explicitly flagged `value_currency_assumed = True` and `value_unit = 'INR crore (assumed)'` with `value_unit_note` noting that the source header prints `'Value (In Cr.)'` without an explicit currency symbol.
   - **Interpretation Note:** `live_banks_count` represents participating banks live on the UPI platform and must **not** be treated as unique users or consumer adoption counts.
   - **Source Separation:** NPCI data is stored separately and was **not** merged with RBI or third-party CSV data.

---

## 2. Schema Overview (`25` Columns)

| Column(s) | Type | Purpose |
| :--- | :--- | :--- |
| `report_month`, `fiscal_year`, `original_month_label` | `string` | Standardized `YYYY-MM-DD`, `'FY 2025-26'`, verbatim `Month-YYYY` |
| `live_banks_count` | `Int64` | Count of banks live on UPI (`668` – `705`) |
| `volume_mn`, `volume_lakh`, `value_crore` | `float64` | Monthly UPI volume (`Mn` and `lakh = Mn × 10`) and value (`Cr`) |
| `banks_unit`, `volume_unit`, `value_unit`, `value_currency_assumed`, `value_unit_note` | `string` / `bool` | Explicit units and `INR crore` currency assumption flag |
| `raw_banks_text`, `raw_volume_text`, `raw_value_text` | `string` | Trimmed Indian-formatted source strings preserved for traceability |
| `had_trailing_whitespace`, `trailing_whitespace_fields` | `bool` / `string` | Audit flags for trailing `\t` tabs on Apr–Jun 2025 (`3` rows) |
| `original_*_header`, `source_sheet`, `source_row`, `source_name`, `source_file` | `string` / `Int64` | Full column-header and workbook location provenance |

---

## 3. Validation Results (All Passed)

| Check | Measured Result | Status |
| :--- | :--- | :---: |
| Dimensions & coverage | `12` rows × `25` cols (`5,304` B); `2025-04-01` to `2026-03-01` | **PASS** |
| Missing & duplicate months | `0` missing months, `0` duplicate `report_month`, sorted ascending | **PASS** |
| Unexpected missing values | `0` nulls in all numeric, date, and provenance columns (`9` nulls only in `trailing_whitespace_fields` where no whitespace existed) | **PASS** |
| Trailing `\t` handling | `3` rows (`source_row` `13`, `12`, `11` for Apr–Jun 2025) flagged and cleaned cleanly | **PASS** |
| Precision vs `Decimal` | `live_banks_count` exact (`True`); `max_abs_err = 0.0` for `volume_mn`, `volume_lakh`, `value_crore` | **PASS** |
| Raw workbook SHA-256 | `29EB9036EED9275C4EB8BD079299E68AF84BCB4EFAFB30671DA3B78E22AAB3EE` (`Match = True`) | **PASS** |

---

## 4. Read-Only Cross-Source Comparison (FY 2025–26: NPCI vs. CSV / RBI)

Without combining the datasets, `npci_upi_monthly.csv` was compared read-only against `csv_monthly_payments.csv` (`upi`) and RBI `FY 2025-26` (`2,416,168.86` lakh, `31,423,249.74` ₹ crore):
- **Volume:** Matches within 2-decimal `Mn` rounding (`-0.05` to `+0.04` lakh per month); 12-month sum = `2,416,168.80` lakh (NPCI) vs. `2,416,168.86` lakh (CSV/RBI).
- **Value:** Differs by `-0.04` to `+0.02` ₹ crore across 9 of 12 months (`Sep 2025`: `24,89,736.54` vs `24,89,736.52`; `Oct 2025`: `27,27,790.68` vs `27,27,790.71`; `Mar 2026`: `29,52,542.05` vs `29,52,542.03`); 12-month sum = `31,423,249.71` Cr (NPCI) vs. `31,423,249.74` Cr (CSV/RBI).

