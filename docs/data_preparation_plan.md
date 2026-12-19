# Data Preparation Strategy & Plan — Bharat Digital Payments Analytics

**Project:** Bharat Digital Payments Analytics (2019–2026)  
**Phase:** Phase 5 — Data Preparation Strategy (Updated with Approved Decisions; No Transformations Implemented Yet)  
**Basis:** [reports/data_profiling_report.md](../reports/data_profiling_report.md) and [README.md](../README.md)

---

## 1. Guiding Principles & Preservation Rules

1. **Raw Data Immutability:** Files in `data/raw/` are strictly read-only. They will never be modified, renamed, overwritten, or deleted.
2. **Source Separation:** Official RBI workbooks, official NPCI UPI statistics, and the third-party compiled CSV (`payments-monthly.csv`) will be cleaned into **separate processed outputs** with explicit provenance metadata (`source_name`, `source_file`, `source_type`). Overlapping periods will not be silently merged or overwritten.
3. **Honest Missingness:** Missing values (`NaN`/`NULL`) will never be automatically filled with `0` or interpolated.
4. **Reproducible Outputs in `data/processed/`:** All processed tables will be exported as UTF-8 CSV files (requiring no extra dependencies beyond `pandas`, `numpy`, and `openpyxl` in `requirements.txt`) by modular Python scripts in `src/`.

---

## 2. Dataset-by-Dataset Preparation Plan

### 2.1 `payments-monthly.csv` (Third-Party Compiled RBI Time Series)
- **Raw State:** `81` monthly rows (`2019-11-01` to `2026-07-01`) × `115` columns (`date` + `57` volume/value pairs); units unlabelled in headers (empirically verified as `1` transaction and `₹1`); `5` columns with nulls; `2` identical micro-ATM column pairs; minor subtotal discrepancies in `2023-09-01`–`2023-12-01`.
- **Preparation Steps:**
  1. Parse `date` explicitly as ISO-8601 `YYYY-MM-DD` and derive `year`, `month`, and Indian fiscal year (`fiscal_year`, e.g., `FY 2025-26` for Apr 2025–Mar 2026).
  2. Map all `57` paired metrics using a declarative metric catalog (`metric_code`, `category`, `instrument_name`, `channel`, `is_total`, `is_subset`, `parent_metric`, `unit_note`).
  3. Preserve original values (`volume_txns` as nullable `Int64`, `value_inr` as precision-preserving `float64`), and compute RBI-compatible analytical scale columns using exact conversion formulas (`volume_lakh = volume_txns / 100_000`, `value_crore = value_inr / 10_000_000`) without rounding.
  4. Produce **long/tidy normalized records** (`csv_monthly_payments.csv`) for SQL/Power BI slicing, and optionally a clean wide-column extract if needed for notebook EDA.
  5. Tag `source_type = 'third_party_compiled_rbi'` and `is_provisional = NULL` (provenance metadata unverified in raw CSV).

### 2.2 `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` (Official RBI — September 2026)
- **Raw State:** Single sheet `September 2026` (`B2:J172` populated) containing 5 stacked report tables, 36 merged ranges, 188 formula cells, footnote symbols (`@`, `#`, `$`, `*`), trailing spaces, `'Jauuary 2025'` typo (`B147`), and text-encoded `' bps'` in Part V.
- **Preparation Steps:**
  1. Load the workbook in **two read-only passes**: `openpyxl(..., data_only=True)` to extract cached evaluated formula values and `openpyxl(..., data_only=False)` to identify formula cells (`188` cells). Flag any formula cell whose cached value is `None` (`missing_cached_formula`) rather than silently treating it as `0`, and verify cached totals against Python-recomputed component sums.
  2. Extract each of the **5 Parts** by explicit row/column coordinates and label matching (never relying on hard-coded blank-row guesses alone):
     - **Part I** (`R10:J52`): Payment & Settlement Systems (`FY 2025-26`, `2025-09`, `2026-08`, `2026-09`)
     - **Part II** (`R60:J75`): Payment Modes & Channels (`FY 2025-26`, `2025-09`, `2026-08`, `2026-09`)
     - **Part III** (`R82:F94`): Payment Infrastructures (`As on 2026-03`, `2025-09`, `2026-08`, `2026-09`)
     - **Part IV** (`R101:F115`): International Card/PPI/ATM Payments (`2026-08`, `2026-09`)
     - **Part V** (`R119:F167`): Domestic Payment Frauds (`2022-09-01` to `2026-09-01`, `49` months)
  3. Strip trailing spaces and extract footnote markers (`@`, `#`, `$`, `*`) into a separate `footnote_flags` column while keeping clean `item_code` and `item_name`.
  4. Exclude non-data section headers (`A. Settlement Systems`, `B. Payment Systems`, `I Financial Market Infrastructures`, `II Retail`, etc.) from numeric rows while preserving `section` / `subsection` hierarchy attributes.
  5. Attach `report_release = '2026-09'` and `is_provisional = True` (per RBI Note 1).

### 2.3 `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` (Official RBI — October 2026)
- **Raw State:** Single sheet `October 2026` (`B2:J174` populated) mirroring the 5-part structure, shifted 1 month forward (`FY 2025-26`, `2025-10`, `2026-09`, `2026-10`; Part IV `2026-09`–`2026-10`; Part V `50` months `2022-09-01`–`2026-10-01`).
- **Preparation Steps:**
  1. Apply the exact same Part I–V parser as the September 2026 workbook, parameterized by sheet name and reporting-period mapping.
  2. Attach `report_release = '2026-10'` and `is_provisional = True`.
  3. Retain both `2026-09` and `2026-10` releases cleanly so the `+32.8581 ₹ crore` Mobile Payments revision between September and October reports is traceable (see Section 7).

### 2.4 `Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx` (Official NPCI-Format UPI)
- **Raw State:** Sheet `Product Statistics` (`A1:D13`), `12` rows (`March-2026` down to `April-2025`), all `52` cells stored as `str`, Indian comma formatting (`29,52,542.05`), trailing `\t` tabs in Apr–Jun 2025.
- **Preparation Steps:**
  1. Strip whitespace and `\t` from all cells.
  2. Parse `Month` (`Month-YYYY`) to `YYYY-MM-01` (`report_month`) and sort **chronologically ascending** (`2025-04-01` to `2026-03-01`).
  3. Strip Indian commas and cast `No. of Banks live on UPI` → nullable `Int64`, `Volume (In Mn.)` → `float64`, `Value (In Cr.)` → `float64`.
  4. Preserve exact original `volume_mn` and `value_crore`, and compute the RBI-compatible analytical measure `volume_lakh = volume_mn * 10` without unnecessary rounding.

---

## 3. Columns & Metrics Retained

- **`payments-monthly.csv`:** Retain `date` and all `57` volume/value metric pairs across CCIL, RTGS, Retail Credit Transfers (`AePS`, `APBS`, `ECS credit`, `IMPS`, `NACH credit`, `NEFT`, `UPI`, `UPI over USSD`), Debit Transfers (`BHIM Aadhaar Pay`, `ECS debit`, `NACH debit`, `NETC`), Card Payments (`Credit`, `Debit` by `PoS` vs `Other`), PPIs (`Wallets`, `Cards` by `PoS` vs `Other`), Paper (`CTS`, `Other`), Aggregate Totals (`Total retail`, `Total payments`, `Total digital`), Channels (`Mobile`, `Internet` by intra-bank vs inter-bank), and Cash Withdrawals (`ATMs`, `PoS`, `Micro ATMs`).
- **RBI PSI Parts I–II:** Retain all `43` Part I rows (excluding section banners, retaining hierarchical items + totals) and all `16` Part II rows, keeping `is_subtotal` and `is_subset` flags (`2.6.1 of which USSD` flagged `is_subset = True` under `2.6 UPI` so it is never double-counted).
- **RBI PSI Part III:** Retain all `13` infrastructure rows (`Cards` total/credit/debit, `PPIs` total/wallets/cards, `ATMs & CRMs` bank-owned/white-label, `Micro ATMs`, `PoS Terminals`, `Bharat QR`, `UPI QR`).
- **RBI PSI Part IV:** Retain all `15` international transaction rows (`Card Payments`, `PPIs`, `Cash Withdrawal at ATMs` and breakdowns).
- **RBI PSI Part V:** Retain all `4` fraud indicators (`fraud_volume_lakh`, `fraud_value_crore`, `one_in_x_fraudulent`, `fts_bps`) across all `50` months (`2022-09-01` – `2026-10-01`).
- **NPCI UPI Monthly:** Retain all `4` columns (`report_month`, `live_banks_count`, `volume_mn`, `value_inr_crore`).

---

## 4. Standard Date Formats & Numeric Data Types

| Field Category | Standard Format / Type | Example | Notes |
| :--- | :--- | :--- | :--- |
| Monthly date key (`report_month`) | `YYYY-MM-DD` (ISO text in CSV, `DATE` in SQLite/Power BI) | `2025-10-01` | Always 1st of calendar month |
| Fiscal year label (`fiscal_year`) | `FY YYYY-YY` (`str`) | `FY 2025-26` | Indian Apr–Mar fiscal year |
| Period granularity (`period_type`) | Controlled enum (`str`) | `monthly`, `fiscal_year`, `as_on_date` | Prevents mixing FY totals with monthly rows |
| Genuinely integer counts (`volume_txns`, `live_banks_count`, `derived_volume_txns`) | `Int64` (pandas nullable int) | `1218770742`, `705` | Used **only** for genuinely integer-valued counts; preserves `NaN` without float coercion |
| Scaled volumes (`volume_lakh`, `volume_mn`) | `float64` (validated via `Decimal`/round-trip check) | `207009.21`, `22641.11` | Precision-preserving type; never cast to `Int64` and never pre-rounded |
| Monetary values (`value_inr`, `value_crore`) | `float64` (validated via `Decimal`/round-trip check) | `2727790.71` | Full precision preserved; exact conversion `value_crore = value_inr / 10_000_000` |
| Ratios & Basis Points (`one_in_x`, `fts_bps`) | `float64` | `78408.1365`, `0.147` | Stripped of `' bps'` text suffix |
| Boolean flags | `bool` (`0`/`1` in SQLite) | `True` / `False` | `is_provisional`, `is_subtotal`, `is_subset`, `is_alias_duplicate`, `is_derived_value` |

### Reporting Units & Conversion Formulas
- **Original units preserved:** CSV (`1` transaction, `₹1`), RBI (`lakh` = $10^5$, `₹ crore` = $10^7$ INR), NPCI (`Mn` = $10^6$, `₹ crore` = $10^7$ INR).
- **Standardized RBI-compatible conversion formulas (full precision, no intermediate rounding):**
  - `volume_lakh = volume_txns / 100_000` *(CSV `transactions` → `lakh`)*
  - `value_crore = value_inr / 10_000_000` *(CSV `₹1` → `₹ crore`)*
  - `volume_lakh = volume_mn * 10` *(NPCI `Mn` → `lakh`)*
- **Precision-loss validation:** During preparation, compare converted values against `decimal.Decimal` arithmetic (and integer round-trips for `Int64` columns) to verify no unexpected truncation or precision loss occurs.

---

## 5. Parsing Indian Number Formatting & Excel String Values

1. **Trailing Tabs & Whitespace:** Apply `.strip()` (removing `\t`, `\n`, leading/trailing spaces) to every cell string before regex/numeric parsing.
2. **Indian Comma Grouping (`NPCI`):** Strings such as `'29,52,542.05'` use `2,2,3` Indian comma grouping. Because commas are strictly thousands/lakh/crore separators and `.` is the decimal point, parsing will:
   - Validate against regex `^\d{1,3}(,\d{2,3})*(\.\d+)?$` (after `.strip()`).
   - Remove `,` via `.replace(',', '')` and convert to `int` or `float`.
   - Fail loudly if any unexpected characters remain.
3. **Part V `FTS` Text Strings (`RBI`):** Validate against `^\d+(\.\d+)?\s*bps$`, strip `'bps'`, `.strip()`, and parse as `float64` (`fts_bps`).
4. **Part V Month Typo (`'Jauuary 2025'`):** Apply an explicit, logged string correction dictionary `{'Jauuary': 'January'}` before `datetime.strptime(val, '%B %Y')` and record the normalization in the preparation log.
5. **Multi-Row RBI Headers:** Combine stacked header rows (`Row 5` + `Row 6` in Parts I–II, `Row 78` + `Row 79` in Part III, `Row 99` + `Row 100` in Part IV) explicitly rather than using `pandas.read_excel(..., header=...)` blindly.
6. **Excel Formula & Cached Value Extraction (`RBI`):**
   - Inspect formula syntax with `data_only=False` and read cached values with `data_only=True`.
   - Assert every formula cell returns a non-null cached numeric result; if any formula cell has `cached_value is None`, flag it explicitly (`missing_cached_formula = True`) and halt/report rather than silently treating `None` as `0`.
   - Recompute formula sums in Python from leaf cells and log any deviation beyond floating-point tolerance (`1e-6`).

---

## 6. Missing Values Policy (No Automatic Zero-Filling)

- **Strict Rule:** `NaN` / blank cells mean *"not reported / missing"* and will **never** be coerced to `0`.
- **CSV `ECS credit` & `ECS debit`:** Preserve all `47`/`46` and `77`/`76` `NaN` entries as `NULL`. Preserve genuine `0` entries (e.g., `2026-05-01`–`2026-07-01`) as `0`. Flag `2020-03-01` `ECS debit` (`txns = NaN`, `value = 1,000,000`) in the data quality log without fabricating a transaction count.
- **CSV `2023-09-01` `PPI all, number of transactions` (`NaN`):**
  - Keep base observed columns strictly **`NULL`** (`volume_txns = NULL`, `volume_lakh = NULL`) for September 2023—never overwrite them or present a calculated number as an observed source value.
  - Populate separate, explicitly labeled derivation fields: `derived_volume_txns = 614316238` (`Int64`), `is_derived_value = True`, and `derivation_note = 'Derived from PPI wallets (492,709,723) + PPI cards (121,606,515) for 2023-09-01; base source value is NULL'`. All other rows keep `derived_volume_txns = NULL` and `is_derived_value = False`.
- **RBI & NPCI Excel Files:** `0` missing values in populated data rows; verify `0` unexpected `NaN`s after parsing.

---

## 7. Treatment of Duplicate Micro-ATM Series, Subtotal Discrepancies & RBI Revisions

### 7.1 Duplicate Micro-ATM Columns (`payments-monthly.csv`)
- Profiling proved `Cash withdrawals at micro ATMs (banking correspondents)` and `Cash withdrawals at micro ATMs, using AePS` are 100% identical across all 81 rows (consistent with RBI Part II `5. Cash Withdrawal at Micro ATMs` having single sub-item `5.1 AePS`).
- **Treatment:**
  - Retain **both** original series and their original definitions in `csv_monthly_payments.csv` for complete source traceability.
  - Mark `Cash withdrawals at micro ATMs (banking correspondents)` with `is_alias_duplicate = False` (canonical in aggregates) and `Cash withdrawals at micro ATMs, using AePS` with `is_alias_duplicate = True` (excluded from aggregate sums), ensuring only one series is ever counted in aggregate calculations.

### 7.2 Subtotal Discrepancies (`2023-09-01` – `2023-12-01`)
- Do **not** alter published values to force totals to equal component sums (e.g., `Debit card txns` `-29,805` in Sep 2023; `Mobile val` `-2,571.10` in Oct 2023; `Total retail val` `+7.52` in Nov 2023 and `+33.47` in Dec 2023).
- Emit a dedicated `reconciliation_audit` report/table logging `expected_sum`, `reported_total`, and `delta` for every parent-child group across all 81 months.

### 7.3 Non-Additive Subset (`2.6.1 of which USSD`)
- Mark `is_subset = True`, `parent_item_code = '2.6'` (`UPI`) so SQL/DAX aggregations always exclude it when summing retail credit transfers.

### 7.4 RBI Provisional Status & Revisions
- Preserve `is_provisional = True` on all RBI tables.
- Preserve both `report_release = '2026-09'` and `report_release = '2026-10'` in the RBI processed tables (with `is_latest_release` boolean flag: `True` for `2026-10` on overlapping `September 2026`, `FY 2025-26`, `As on March 2026`, and `Part V` rows, `False` for superseded `2026-09` rows).
- Explicitly document the verified `September 2026` **Mobile Payments Value** upward revision (`+32.8581 ₹ crore`) in `cross_source_reconciliation.csv`.

---

## 8. Keeping Overlapping RBI, NPCI & CSV Data Separate

| Source Dataset | Processed Table(s) | Overlap Handling Rule |
| :--- | :--- | :--- |
| `payments-monthly.csv` | `csv_monthly_payments.csv` | Kept separate (`source_name = 'compiled_csv_rbi'`, `2019-11-01` – `2026-07-01`). Never overwritten with RBI Excel values. |
| `PSI092026...` & `PSI102026...` | `rbi_psi_payment_systems.csv`, `rbi_psi_channels.csv`, `rbi_psi_infrastructure.csv`, `rbi_psi_international.csv`, `rbi_psi_frauds.csv` | Kept separate (`source_name = 'rbi_psi_official'`), tagged with `report_release` (`2026-09` / `2026-10`) and `is_latest_release`. |
| `Product-Statistics-UPI...` | `npci_upi_monthly.csv` | Kept separate (`source_name = 'npci_upi_official'`, `2025-04-01` – `2026-03-01`). Never merged into RBI UPI rows. |
| All 3 sources (audit output) | `cross_source_reconciliation.csv` | Dedicated comparison table documenting exact deltas (`RBI Sep vs Oct 2026`, `RBI vs CSV`, `NPCI vs RBI/CSV`). |

> **Source-Aware Extended Analytical View (`v_monthly_payments_extended`):** A read-only SQL/reporting view will be planned for long-term comparable trends **without** merging or overwriting processed CSV files:
> - **Coverage:** Uses `csv_monthly_payments.csv` for `2019-11-01` – `2026-07-01`, `PSI092026...` for `2026-08-01`, and `PSI102026...` for `2026-09-01` and `2026-10-01` (using the October 2026 release for `September 2026` so the `+32.8581 Cr` Mobile Payments revision is reflected).
> - **Scope Guardrail:** Include **only explicitly mapped comparable metrics** (`metric_mapping` verified against RBI Parts I–II). Do **not** assume every CSV metric has an RBI equivalent (for example, legacy `ECS credit` and `ECS debit` columns have no standalone rows in 2026 RBI Part I after the Jan 2020 NACH merger).
> - **Traceability:** Every row in the view must retain `source_name`, `source_file`, `report_release`, and `is_provisional`, and overlapping `Sep 2025` / `Oct 2025` CSV records will never be overwritten in the underlying tables.

---

## 9. Proposed Processed Output Files & Schemas (`data/processed/`)

1. **`csv_monthly_payments.csv`** *(tidy long format: 81 months × 57 metric pairs = 4,617 rows)*
   - `report_month` (`YYYY-MM-DD`, not null), `fiscal_year` (`str`), `metric_code` (`str`), `category` (`str`), `instrument_name` (`str`), `original_column_base` (`str`), `is_subtotal` (`bool`), `is_subset` (`bool`), `is_alias_duplicate` (`bool`), `volume_txns` (`Int64`, nullable), `value_inr` (`float64`, nullable), `volume_lakh` (`float64`, nullable), `value_crore` (`float64`, nullable), `derived_volume_txns` (`Int64`, nullable), `is_derived_value` (`bool`), `derivation_note` (`str`, nullable), `source_name` (`str`), `source_file` (`str`).
2. **`rbi_psi_payment_systems.csv`** *(Parts I from both RBI releases)*
   - `report_release` (`'2026-09'`/`'2026-10'`), `is_latest_release` (`bool`), `is_provisional` (`bool`), `period_type` (`'fiscal_year'`/`'monthly'`), `period_label` (`str`), `period_date` (`YYYY-MM-DD`, nullable for FY), `section` (`str`), `subsection` (`str`), `item_code` (`str`), `item_name` (`str`), `is_subtotal` (`bool`), `is_subset` (`bool`), `footnote_flags` (`str`, nullable), `volume_lakh` (`float64`), `value_crore` (`float64`), `source_file` (`str`).
3. **`rbi_psi_channels.csv`** *(Part II from both RBI releases — Mobile, Internet, ATMs, PoS, Micro ATMs)*
   - Same schema as `rbi_psi_payment_systems.csv`.
4. **`rbi_psi_infrastructure.csv`** *(Part III from both RBI releases)*
   - `report_release`, `is_latest_release`, `is_provisional`, `snapshot_label`, `snapshot_date` (`YYYY-MM-DD`), `item_code`, `item_name`, `is_subtotal`, `footnote_flags`, `infra_count_lakh` (`float64`), `source_file`.
5. **`rbi_psi_international.csv`** *(Part IV from both RBI releases)*
   - `report_release`, `is_latest_release`, `is_provisional`, `report_month` (`YYYY-MM-DD`), `item_code`, `item_name`, `is_subtotal`, `volume_lakh` (`float64`), `value_crore` (`float64`), `source_file`.
6. **`rbi_psi_frauds.csv`** *(Part V from both RBI releases; `49` + `50` rows, `is_latest_release` selects the `50` canonical months)*
   - `report_release`, `is_latest_release`, `is_provisional`, `report_month` (`YYYY-MM-DD`), `raw_month_label` (`str`), `fraud_volume_lakh` (`float64`), `fraud_value_crore` (`float64`), `one_in_x_fraudulent` (`float64`), `fts_bps` (`float64`), `source_file`.
7. **`npci_upi_monthly.csv`** *(12 rows, chronologically ascending `2025-04-01` – `2026-03-01`)*
   - `report_month` (`YYYY-MM-DD`), `fiscal_year` (`'FY 2025-26'`), `live_banks_count` (`Int64`), `volume_mn` (`float64`), `volume_lakh` (`float64`), `value_crore` (`float64`), `source_name` (`'npci_upi_official'`), `source_file`.
8. **`cross_source_reconciliation.csv`** *(audit log of overlapping comparisons & subtotal checks)*
   - `check_type`, `period_label`, `metric_name`, `source_a`, `value_a`, `source_b`, `value_b`, `delta`, `notes`.

---

## 10. Post-Preparation Validation Checks

Every preparation script must pass these automated assertions before Phase 5/6 sign-off:
1. **Raw Integrity Check:** Re-compute SHA-256 hashes of all 4 files in `data/raw/` and assert 100% match against `Bharat-Digital-Payments-Analytics_backup_2026-12-18`.
2. **Row & Key Completeness:**
   - `csv_monthly_payments.csv`: `81` unique months (`2019-11-01`–`2026-07-01`), `0` duplicate `(report_month, metric_code)` keys.
   - `rbi_psi_frauds.csv`: `50` unique months (`2022-09-01`–`2026-10-01`) where `is_latest_release = True`.
   - `npci_upi_monthly.csv`: `12` unique months (`2025-04-01`–`2026-03-01`), sorted ascending.
3. **Missingness Preservation:** Assert exact null counts in `csv_monthly_payments.csv` match raw counts (`ECS credit` `47`/`46`, `ECS debit` `77`/`76`, `PPI all txns` `1`)—confirming zero accidental `NaN → 0` conversions.
4. **Parsing, Formula & Precision Validation:**
   - `0` unparsed strings, `\t` tabs, commas, or `'bps'` suffixes in numeric columns; `0` negative values across all volume/value/count/fraud metrics.
   - `0` formula cells with `None` cached values in RBI Excel workbooks (`missing_cached_formula == 0`).
   - Precision-loss checks (`Decimal` / round-trip comparison) confirm integer counts convert cleanly to `Int64` and unit-scaled values (`volume_lakh`, `value_crore`) suffer zero unexpected rounding or precision loss.
5. **Cross-Source & Formula Parity:** Re-verify `Sep 2025`, `Oct 2025`, `FY 2025-26`, and `Sep 2026` reconciliation deltas match the profiling baseline (`+32.8581 Cr` Mobile Payments revision, `±0.04 Cr` NPCI vs RBI differences).

---

## 11. Approved Design Decisions & Governance Summary

All major Phase 5 design decisions are now resolved and locked for implementation:

1. **PPI Missing Value (`2023-09-01`):** Base `volume_txns` / `volume_lakh` remain strictly `NULL`; `614,316,238` is exposed only in `derived_volume_txns` with `is_derived_value = True` and an explicit `derivation_note`.
2. **Micro-ATM Duplicate Series:** Both original series and definitions are retained in `csv_monthly_payments.csv`; `Cash withdrawals at micro ATMs, using AePS` is flagged `is_alias_duplicate = True` so aggregate calculations count only one series.
3. **Extended Reporting View:** Underlying processed files remain strictly separated by source; a source-aware view (`v_monthly_payments_extended`) will map only verified comparable metrics across CSV (`2019-11`–`2026-07`), RBI Sep 2026 (`2026-08`), and RBI Oct 2026 (`2026-09`–`2026-10`), preserving `source_name` and revision metadata.
4. **Reporting Units & Numeric Precision:** Original source values/units are preserved alongside exact RBI-compatible unit conversions (`volume_lakh`, `value_crore`) with no intermediate rounding; `Int64` is restricted strictly to genuinely integer counts, and precision-loss validation is enforced.
5. **Excel Formula Handling:** Formula definitions (`data_only=False`) and cached results (`data_only=True`) are both inspected, and any missing cached formula result is flagged explicitly rather than treated as `0`.

