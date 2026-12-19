# RBI September 2026 Workbook Preparation & Validation Report

**Project:** Bharat Digital Payments Analytics (2019–2026)  
**Phase:** Phase 5 — Data Preparation Implementation, Step 2  
**Input:** `data/raw/PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` (Sheet: `September 2026`, read-only)  
**Baseline Hash:** `95DF8E48EE77C979CC73A2EA9762713DBD1FD1DE51F36AFEE322F5B11CD5A1E7`

---

## 1. Output Files & Dimensions

All five sections of the RBI September 2026 report were extracted into separate UTF-8 CSV files in `data/processed/` without combining unrelated sections or merging with `payments-monthly.csv`:

| Output File | Source Section | Rows | Cols | Size (Bytes) | Reporting Periods Covered |
| :--- | :--- | ---: | ---: | ---: | :--- |
| `rbi_psi_sep2026_payment_systems.csv` | Part I (`R10`–`R52`, `40` items) | 160 | 29 | 54,248 | `FY 2025-26`, `September 2025`, `August 2026`, `September 2026` |
| `rbi_psi_sep2026_channels.csv` | Part II (`R60`–`R75`, `15` items) | 60 | 29 | 22,516 | `FY 2025-26`, `September 2025`, `August 2026`, `September 2026` |
| `rbi_psi_sep2026_infrastructure.csv` | Part III (`R82`–`R94`, `13` items) | 52 | 21 | 13,769 | `As on March 2026` (`2026-03-31`), `September 2025`, `August 2026`, `September 2026` |
| `rbi_psi_sep2026_international.csv` | Part IV (`R101`–`R115`, `15` items) | 30 | 23 | 7,972 | `August 2026` (`2026-08-01`), `September 2026` (`2026-09-01`) |
| `rbi_psi_sep2026_frauds.csv` | Part V (`R119`–`R167`) | 49 | 20 | 11,473 | `September 2022` – `September 2026` (`49` consecutive months) |

---

## 2. Key Preparation & Traceability Rules Applied

1. **Two-Pass Excel Formula Handling (`openpyxl`):**
   - Pass 1 (`data_only=False`) identified **`188` formula cells** across the workbook (`=C11+C15+C16`, `=SUM(C24:C29)`, etc.) and recorded `volume_is_formula` / `value_is_formula` / `is_formula` boolean flags.
   - Pass 2 (`data_only=True`) extracted cached numeric results and confirmed **`0` missing cached formula results** (`missing_cached_formula = False` on every row).
   - Independent Python recomputation of all `188` formulas and all parent-child subtotal rows across Parts I–IV showed **`0` mismatches** (`> 1e-6`).
2. **Source Provenance, Provisional Status & Footnotes:**
   - Every row records `report_release = '2026-09'`, `is_provisional = True` (per RBI Note 1), `source_name = 'rbi_psi_official'`, `source_file = 'PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX'`, `source_part`, `source_sheet = 'September 2026'`, `source_row`, and exact cell coordinates (`source_volume_cell`, `source_value_cell`, or `source_cell`).
   - Original labels (`original_label`) are preserved verbatim alongside cleaned `item_name`, extracted `footnote_flags` (`@`, `#`, `$`, `*`), and mapped `footnote_notes` from `R168`.
   - `2.6.1 of which USSD @` (`item_code = 'B.2.6.1'`) is flagged `is_subset = True` to prevent double-counting.
   - Section A (`CCIL`) and Section B (`RTGS` & Retail) item codes in Part I are explicitly prefixed (`A.*`, `B.*`) to prevent code collisions on `1`, `1.1`, `1.2`.
3. **Part V (`Jauuary 2025` & `FTS` `bps`) Handling:**
   - `raw_month_label` preserves `'Jauuary 2025'` verbatim at `source_row = 147`, alongside `month_label_corrected = 'January 2025'`, `label_was_corrected = True`, and `report_month = '2025-01-01'` (all other `48` rows have `label_was_corrected = False`).
   - `fts_raw` preserves the verbatim `'0.127 bps'` notation while `fts_bps` stores the parsed numeric float (`0.127`) with `fts_unit = 'bps'`.
4. **Published Values Preserved:** All September 2026 values (including `Mobile Payments` value `3,977,993.5487568` crore prior to the October release revision) are preserved strictly as published in the September 2026 workbook.

---

## 3. Validation Results (All Passed)

| Check | Scope | Result | Status |
| :--- | :--- | :--- | :---: |
| Section separation & row counts | Parts I–V | `160`, `60`, `52`, `30`, `49` rows across 5 files | **PASS** |
| Composite key uniqueness | All 5 files | `0` duplicate keys (`item_code` + period in Parts I–IV; `report_month` in Part V) | **PASS** |
| Missing numeric values | Quantitative columns | `0` missing `volume_lakh`, `value_crore`, `infra_count_lakh`, or fraud metrics | **PASS** |
| Part V fraud coverage & continuity | `R119`–`R167` | `49` consecutive monthly records (`2022-09-01` to `2026-09-01`), `1`-month step = `48` | **PASS** |
| Formula & cached-value check | `188` formula cells | `0` missing cached values; `0` formula or parent-child sum mismatches (`> 1e-6`) | **PASS** |
| `Jauuary 2025` & `FTS` verification | Part V | `1` row (`2025-01-01`) flagged `label_was_corrected = True`; `49/49` `fts_bps` parsed cleanly | **PASS** |
| Raw workbook SHA-256 parity | Input `.XLSX` vs backup | `95DF8E48EE77C979CC73A2EA9762713DBD1FD1DE51F36AFEE322F5B11CD5A1E7` (`Match = True`) | **PASS** |

---

## 4. Issues / Notes Found
- **Resolved during preparation:** Part I `1`, `1.1`, and `1.2` labels appear under both `A. Settlement Systems` (`CCIL`) and `B. Payment Systems` (`RTGS`); resolved by prefixing `item_code` with `A.` and `B.` while preserving `original_label` verbatim.
- **No errors encountered:** All `188` formula cells had valid cached numbers, and no raw files, backup files, `csv_monthly_payments.csv`, or October 2026 files were modified or created.

