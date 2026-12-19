# SQLite Database Design Blueprint — Bharat Digital Payments Analytics

**Project:** Bharat Digital Payments Analytics (2019–2026)  
**Phase:** Phase 6 — Step 1: SQLite Database Design Blueprint (**Design Only — No Database Created Yet**)  
**Target Database Path:** `data/database/bharat_digital_payments.db`  
**Inputs:** All 12 validated UTF-8 CSV files in `data/processed/`

---

## 1. Architecture & Design Principles

1. **Release-Aware, Source-Separated Storage:** Seven normalized base tables store the third-party CSV compilation (`1` table), official RBI Payment System Indicators across both September (`2026-09`) and October (`2026-10`) releases (`5` tables), and official NPCI UPI monthly data (`1` table). Overlapping sources are never overwritten.
2. **SQLite Financial Precision Strategy (Dual Representation):**
   - Profiling of `data/processed/*.csv` showed `value_inr` reaches `16` significant digits (`2` decimal places) and RBI `volume_lakh` / `value_crore` reach `17` significant digits. Because SQLite `REAL` is 64-bit IEEE-754 floating-point (approximate binary representation after ~15 decimal digits), monetary and scaled values **must not** rely solely on `REAL` for exact decimal storage.
   - **Chosen Approach — Dual Representation (`_exact TEXT` + Analytical `REAL`, plus `INTEGER` where exact):**
     1. **Exact Decimal Preservation (`TEXT`):** Store exact decimal strings in `*_exact TEXT` columns (e.g., `value_inr_exact`, `volume_lakh_exact`, `value_crore_exact`, `infra_count_lakh_exact`, `fraud_volume_lakh_exact`, `fraud_value_crore_exact`, `one_in_x_exact`, `fts_bps_exact`, `volume_mn_exact`) loaded directly from the validated CSV strings without float conversion—guaranteeing **zero decimal precision loss**.
     2. **Exact Integer Counts & Scaled Paise (`INTEGER`):** Store genuinely integer counts (`volume_txns`, `derived_volume_txns`, `live_banks_count`, `source_row`, and boolean flags `0`/`1`) as 64-bit signed `INTEGER`. In `csv_monthly_payments`, additionally store `value_paise INTEGER` (`value_inr * 100`, max `~3.63e16` vs SQLite `INTEGER` max `9,223,372,036,854,775,807` / `~9.22e18`) for exact integer SQL monetary sums without floating-point drift, subject to strict validation:
        - Verify every non-`NULL` source value has at most `2` decimal places.
        - Convert using exact decimal arithmetic (`decimal.Decimal`), never floating-point arithmetic.
        - Never round or silently truncate any value.
        - Verify the scaled result lies within SQLite signed 64-bit integer bounds (`-2^63` to `2^63 - 1`).
        - If any value cannot be represented exactly in paise (more than `2` decimal places or out of signed 64-bit integer range), preserve its exact decimal string in `value_inr_exact`, leave `value_paise` as `NULL`, and document the reason in the build/validation output.
     3. **Analytical Numeric (`REAL`):** Store `REAL` alongside `*_exact` for fast SQL arithmetic, `ROUND()`, ratios, and Power BI / ODBC compatibility, validated to stay within `1e-12` relative tolerance of `*_exact`.
3. **Strict `NULL` & Flag Semantics:** Missing values (`ECS credit/debit`, `2023-09-01` `ppi_all`, and `period_date` on `FY 2025-26` rows) remain SQL `NULL`—never `0`. Subset (`is_subset`), subtotal (`is_subtotal`), alias (`is_alias_duplicate`), derivation (`is_derived_value`), provisional (`is_provisional`), and NPCI currency assumption (`value_currency_assumed`) flags are enforced via `CHECK` constraints.
4. **No Unnecessary Foreign Keys:** Because the 7 base tables represent independent reporting series with differing periodicities (`monthly`, `fiscal_year`, `as_on_date`) and intentionally separate overlapping sources, strict cross-source foreign keys are not enforced on base tables. Referential consistency in `v_monthly_payments_extended` is controlled via an explicit, verified mapping table/rule.

---

## 2. Base Table Schemas, Keys & Indexes (`7` Tables)

*(Recommended SQLite `PRAGMA` settings on build/read: `PRAGMA encoding = 'UTF-8';`, `PRAGMA foreign_keys = ON;`)*

### Table 1: `csv_monthly_payments` (`4,617` rows)
*Source:* `data/processed/csv_monthly_payments.csv` (`81` months × `57` metrics)

| Column | SQLite Type | Constraints / Key | Notes |
| :--- | :--- | :--- | :--- |
| `report_month` | `TEXT` | `NOT NULL` (PK 1/2) | ISO `YYYY-MM-DD` (`2019-11-01` – `2026-07-01`) |
| `fiscal_year` | `TEXT` | `NOT NULL` | `FY 2019-20` – `FY 2026-27` |
| `metric_code` | `TEXT` | `NOT NULL` (PK 2/2) | Canonical identifier (`57` unique codes) |
| `category` | `TEXT` | `NOT NULL` | Payment domain group |
| `instrument_name` | `TEXT` | `NOT NULL` | Clean instrument/channel name |
| `original_column_base` | `TEXT` | `NOT NULL` | Raw CSV header prefix |
| `original_volume_column` | `TEXT` | `NOT NULL` | Raw transaction-count column header |
| `original_value_column` | `TEXT` | `NOT NULL` | Raw value column header |
| `original_volume_unit` | `TEXT` | `NOT NULL` | `'transactions'` |
| `original_value_unit` | `TEXT` | `NOT NULL` | `'INR'` |
| `is_subtotal` | `INTEGER` | `NOT NULL CHECK (is_subtotal IN (0,1))` | `1` for parent/aggregate metrics (`17` metrics) |
| `is_subset` | `INTEGER` | `NOT NULL CHECK (is_subset IN (0,1))` | `1` only for `upi_ussd` |
| `is_alias_duplicate` | `INTEGER` | `NOT NULL CHECK (is_alias_duplicate IN (0,1))` | `1` only for `micro_atm_aeps_cash_withdrawals` |
| `volume_txns` | `INTEGER` | `NULL` (`CHECK (volume_txns >= 0)`) | Exact integer count; `NULL` preserved (`125` rows) |
| `value_inr` | `REAL` | `NULL` (`CHECK (value_inr >= 0)`) | Analytical float INR (`122` nulls) |
| `value_inr_exact` | `TEXT` | `NULL` | Exact decimal string from CSV |
| `value_paise` | `INTEGER` | `NULL` (`CHECK (value_paise >= 0)`) | Exact `Decimal(value_inr_exact) * 100`; strict validation (`<= 2` decimals, 64-bit int range, no rounding/truncation; if unrepresentable, leave `NULL` and document reason) |
| `volume_lakh` | `REAL` | `NULL` | `volume_txns / 100000` |
| `volume_lakh_exact` | `TEXT` | `NULL` | Exact decimal string |
| `value_crore` | `REAL` | `NULL` | `value_inr / 10000000` |
| `value_crore_exact` | `TEXT` | `NULL` | Exact decimal string |
| `derived_volume_txns` | `INTEGER` | `NULL` | `614316238` only for `2023-09-01` `ppi_all` |
| `is_derived_value` | `INTEGER` | `NOT NULL CHECK (is_derived_value IN (0,1))` | `1` only on `2023-09-01` `ppi_all` |
| `derivation_note` | `TEXT` | `NULL` | Derivation explanation |
| `source_name` | `TEXT` | `NOT NULL` | `'compiled_csv_rbi'` |
| `source_file` | `TEXT` | `NOT NULL` | `'payments-monthly.csv'` |

- **Primary Key:** `PRIMARY KEY (report_month, metric_code)`
- **Indexes:** `idx_csv_metric_month (metric_code, report_month)`, `idx_csv_fy (fiscal_year)`

---

### Table 2: `rbi_psi_payment_systems` (`320` rows = `160` Sep + `160` Oct)
*Sources:* `rbi_psi_sep2026_payment_systems.csv`, `rbi_psi_oct2026_payment_systems.csv`

| Column | SQLite Type | Constraints / Key | Notes |
| :--- | :--- | :--- | :--- |
| `report_release` | `TEXT` | `NOT NULL` (PK 1/3) | `'2026-09'` or `'2026-10'` |
| `is_latest_release` | `INTEGER` | `NOT NULL CHECK (is_latest_release IN (0,1))` | `1` for latest release covering that `(period_label, item_code)` |
| `is_provisional` | `INTEGER` | `NOT NULL CHECK (is_provisional IN (0,1))` | Always `1` (RBI Note 1) |
| `period_type` | `TEXT` | `NOT NULL CHECK (period_type IN ('fiscal_year','monthly'))` | Separates `FY 2025-26` from monthly rows |
| `period_label` | `TEXT` | `NOT NULL` (PK 2/3) | `'FY 2025-26'`, `'September 2025'`, `'October 2025'`, `'August 2026'`, `'September 2026'`, `'October 2026'` |
| `period_date` | `TEXT` | `NULL` | ISO `YYYY-MM-DD`; **`NULL` for `FY 2025-26`** |
| `fiscal_year` | `TEXT` | `NOT NULL` | `'FY 2025-26'` or `'FY 2026-27'` |
| `section` | `TEXT` | `NOT NULL` | `'A. Settlement Systems'` / `'B. Payment Systems'` |
| `subsection` | `TEXT` | `NOT NULL` | FMI / Retail subsection |
| `item_code` | `TEXT` | `NOT NULL` (PK 3/3) | `A.*`, `B.*`, `TOTAL_*` (`40` unique codes) |
| `item_name` | `TEXT` | `NOT NULL` | Clean label |
| `original_label` | `TEXT` | `NOT NULL` | Verbatim workbook label |
| `is_subtotal` | `INTEGER` | `NOT NULL CHECK (is_subtotal IN (0,1))` | Subtotal / total indicator |
| `is_subset` | `INTEGER` | `NOT NULL CHECK (is_subset IN (0,1))` | `1` only for `B.2.6.1` (`of which USSD`) |
| `footnote_flags` | `TEXT` | `NULL` | Extracted `@`, `#`, `$`, `*` |
| `footnote_notes` | `TEXT` | `NULL` | Official RBI symbol definitions |
| `volume_lakh` | `REAL` | `NOT NULL CHECK (volume_lakh >= 0)` | Analytical float |
| `volume_lakh_exact` | `TEXT` | `NOT NULL` | Exact decimal string |
| `value_crore` | `REAL` | `NOT NULL CHECK (value_crore >= 0)` | Analytical float |
| `value_crore_exact` | `TEXT` | `NOT NULL` | Exact decimal string |
| `volume_unit`, `value_unit` | `TEXT` | `NOT NULL` | `'lakh'`, `'INR crore'` |
| `source_part`, `source_sheet` | `TEXT` | `NOT NULL` | `'Part I'`, sheet name |
| `source_row` | `INTEGER` | `NOT NULL` | Excel row (`10`–`52`) |
| `source_volume_cell`, `source_value_cell` | `TEXT` | `NOT NULL` | Exact cell coordinates |
| `volume_is_formula`, `value_is_formula`, `missing_cached_formula` | `INTEGER` | `NOT NULL CHECK (... IN (0,1))` | Two-pass formula audit flags |
| `source_name`, `source_file` | `TEXT` | `NOT NULL` | `'rbi_psi_official'`, source `.XLSX` |

- **Primary Key:** `PRIMARY KEY (report_release, period_label, item_code)` *(uses `period_label` instead of `period_date` because `FY 2025-26` has `period_date IS NULL`)*
- **Indexes:** `idx_rbi_ps_latest (is_latest_release, period_type, period_date)`, `idx_rbi_ps_item (item_code, period_label)`

---

### Table 3: `rbi_psi_channels` (`120` rows = `60` Sep + `60` Oct)
*Sources:* `rbi_psi_sep2026_channels.csv`, `rbi_psi_oct2026_channels.csv`
- **Columns:** Identical schema to `rbi_psi_payment_systems`, except `subsection` is `NULL` (`''` in CSV → `NULL` in SQLite), `source_part = 'Part II'`, `source_row` `60`–`75`, and `item_code` covers `15` channel items (`1`, `1.1`, `1.2`, `2`, ..., `5.1`).
- **Primary Key:** `PRIMARY KEY (report_release, period_label, item_code)`
- **Indexes:** `idx_rbi_ch_latest (is_latest_release, period_type, period_date)`, `idx_rbi_ch_item (item_code, period_label)`

---

### Table 4: `rbi_psi_infrastructure` (`104` rows = `52` Sep + `52` Oct)
*Sources:* `rbi_psi_sep2026_infrastructure.csv`, `rbi_psi_oct2026_infrastructure.csv`
- **Columns:** `report_release TEXT NOT NULL`, `is_latest_release INTEGER NOT NULL`, `is_provisional INTEGER NOT NULL`, `period_type TEXT NOT NULL CHECK (period_type IN ('as_on_date','monthly'))`, `snapshot_label TEXT NOT NULL`, `snapshot_date TEXT NOT NULL`, `item_code TEXT NOT NULL`, `item_name TEXT NOT NULL`, `original_label TEXT NOT NULL`, `is_subtotal INTEGER NOT NULL`, `footnote_flags TEXT NULL`, `footnote_notes TEXT NULL`, `infra_count_lakh REAL NOT NULL CHECK (infra_count_lakh >= 0)`, `infra_count_lakh_exact TEXT NOT NULL`, `unit TEXT NOT NULL`, `source_part TEXT NOT NULL`, `source_sheet TEXT NOT NULL`, `source_row INTEGER NOT NULL`, `source_cell TEXT NOT NULL`, `is_formula INTEGER NOT NULL`, `missing_cached_formula INTEGER NOT NULL`, `source_name TEXT NOT NULL`, `source_file TEXT NOT NULL`.
- **Primary Key:** `PRIMARY KEY (report_release, snapshot_label, item_code)`
- **Indexes:** `idx_rbi_inf_latest (is_latest_release, snapshot_date)`, `idx_rbi_inf_item (item_code, snapshot_date)`

---

### Table 5: `rbi_psi_international` (`60` rows = `30` Sep + `30` Oct)
*Sources:* `rbi_psi_sep2026_international.csv`, `rbi_psi_oct2026_international.csv`
- **Columns:** `report_release TEXT NOT NULL`, `is_latest_release INTEGER NOT NULL`, `is_provisional INTEGER NOT NULL`, `report_month TEXT NOT NULL`, `fiscal_year TEXT NOT NULL`, `period_label TEXT NOT NULL`, `item_code TEXT NOT NULL`, `item_name TEXT NOT NULL`, `original_label TEXT NOT NULL`, `is_subtotal INTEGER NOT NULL`, `volume_lakh REAL NOT NULL CHECK (volume_lakh >= 0)`, `volume_lakh_exact TEXT NOT NULL`, `value_crore REAL NOT NULL CHECK (value_crore >= 0)`, `value_crore_exact TEXT NOT NULL`, `volume_unit TEXT NOT NULL`, `value_unit TEXT NOT NULL`, `source_part TEXT NOT NULL`, `source_sheet TEXT NOT NULL`, `source_row INTEGER NOT NULL`, `source_volume_cell TEXT NOT NULL`, `source_value_cell TEXT NOT NULL`, `volume_is_formula INTEGER NOT NULL`, `value_is_formula INTEGER NOT NULL`, `missing_cached_formula INTEGER NOT NULL`, `source_name TEXT NOT NULL`, `source_file TEXT NOT NULL`.
- **Primary Key:** `PRIMARY KEY (report_release, report_month, item_code)`
- **Indexes:** `idx_rbi_intl_latest (is_latest_release, report_month)`

---

### Table 6: `rbi_psi_frauds` (`99` rows = `49` Sep + `50` Oct)
*Sources:* `rbi_psi_sep2026_frauds.csv`, `rbi_psi_oct2026_frauds.csv`
- **Columns:** `report_release TEXT NOT NULL`, `is_latest_release INTEGER NOT NULL`, `is_provisional INTEGER NOT NULL`, `report_month TEXT NOT NULL`, `fiscal_year TEXT NOT NULL`, `raw_month_label TEXT NOT NULL`, `month_label_corrected TEXT NOT NULL`, `label_was_corrected INTEGER NOT NULL`, `fraud_volume_lakh REAL NOT NULL CHECK (fraud_volume_lakh >= 0)`, `fraud_volume_lakh_exact TEXT NOT NULL`, `fraud_value_crore REAL NOT NULL CHECK (fraud_value_crore >= 0)`, `fraud_value_crore_exact TEXT NOT NULL`, `one_in_x_fraudulent REAL NOT NULL CHECK (one_in_x_fraudulent > 0)`, `one_in_x_exact TEXT NOT NULL`, `fts_raw TEXT NOT NULL`, `fts_bps REAL NOT NULL CHECK (fts_bps >= 0)`, `fts_bps_exact TEXT NOT NULL`, `volume_unit TEXT NOT NULL`, `value_unit TEXT NOT NULL`, `fts_unit TEXT NOT NULL`, `source_part TEXT NOT NULL`, `source_sheet TEXT NOT NULL`, `source_row INTEGER NOT NULL`, `source_name TEXT NOT NULL`, `source_file TEXT NOT NULL`.
- **Primary Key:** `PRIMARY KEY (report_release, report_month)`
- **Indexes:** `idx_rbi_fr_latest (is_latest_release, report_month)`

---

### Table 7: `npci_upi_monthly` (`12` rows)
*Source:* `data/processed/npci_upi_monthly.csv`

| Column | SQLite Type | Constraints / Key | Notes |
| :--- | :--- | :--- | :--- |
| `report_month` | `TEXT` | `PRIMARY KEY` | `2025-04-01` – `2026-03-01` |
| `fiscal_year` | `TEXT` | `NOT NULL` | `'FY 2025-26'` |
| `original_month_label` | `TEXT` | `NOT NULL` | `'April-2025'` – `'March-2026'` |
| `live_banks_count` | `INTEGER` | `NOT NULL CHECK (live_banks_count > 0)` | Nullable-capable `INTEGER` (`668` – `705`) |
| `volume_mn` | `REAL` | `NOT NULL CHECK (volume_mn >= 0)` | Analytical float |
| `volume_mn_exact` | `TEXT` | `NOT NULL` | Exact decimal string |
| `volume_lakh` | `REAL` | `NOT NULL` | `volume_mn * 10` |
| `volume_lakh_exact` | `TEXT` | `NOT NULL` | Exact decimal string |
| `value_crore` | `REAL` | `NOT NULL CHECK (value_crore >= 0)` | Analytical float |
| `value_crore_exact` | `TEXT` | `NOT NULL` | Exact decimal string |
| `banks_unit`, `volume_unit`, `value_unit` | `TEXT` | `NOT NULL` | `'banks'`, `'millions'`, `'INR crore (assumed)'` |
| `value_currency_assumed` | `INTEGER` | `NOT NULL CHECK (value_currency_assumed = 1)` | Always `1` (explicit assumption flag) |
| `value_unit_note` | `TEXT` | `NOT NULL` | Explains unprinted currency symbol |
| `raw_banks_text`, `raw_volume_text`, `raw_value_text` | `TEXT` | `NOT NULL` | Trimmed Indian-formatted strings |
| `had_trailing_whitespace` | `INTEGER` | `NOT NULL CHECK (had_trailing_whitespace IN (0,1))` | `1` for Apr–Jun 2025 (`3` rows) |
| `trailing_whitespace_fields` | `TEXT` | `NULL` | `'Banks|Volume'` or `NULL` |
| `original_*_header` (`4` cols) | `TEXT` | `NOT NULL` | Verbatim column headers |
| `source_sheet`, `source_row`, `source_name`, `source_file` | `TEXT` / `INTEGER` | `NOT NULL` | Full workbook provenance |

---

## 3. Analytical SQL Views (`7` Views)

### 3.1 Latest-Release RBI Views (`5` Views)
Each `v_rbi_latest_*` view selects `WHERE is_latest_release = 1` (equivalently `report_release = MAX(report_release)` per business key), preserving both `report_release` and `is_provisional` while preventing duplicate counting across the September and October releases:
1. **`v_rbi_latest_payment_systems`** (`240` rows): `FY 2025-26`, `October 2025`, `September 2026` (revised), `October 2026` from `'2026-10'`; `September 2025`, `August 2026` from `'2026-09'`. Includes `period_type` so SQL/Power BI must filter `period_type = 'monthly'` before monthly summation, and `is_subset = 0` before retail credit summation.
2. **`v_rbi_latest_channels`** (`90` rows): Same period selection; captures the updated September 2026 Mobile Payments values (`+32.858101 Cr`) from `'2026-10'` and `August 2026` from `'2026-09'`.
3. **`v_rbi_latest_infrastructure`** (`78` rows): `As on March 2026`, `October 2025`, `September 2026`, `October 2026` from `'2026-10'`; `September 2025`, `August 2026` from `'2026-09'`.
4. **`v_rbi_latest_international`** (`45` rows): `2026-08-01` from `'2026-09'`; `2026-09-01` and `2026-10-01` from `'2026-10'`.
5. **`v_rbi_latest_frauds`** (`50` rows): All `50` consecutive months (`2022-09-01`–`2026-10-01`) from `'2026-10'`.

### 3.2 `v_monthly_payments_extended` (`4,782` rows across `84` months: `2019-11-01` – `2026-10-01`)
- **Purpose:** Provides a continuous monthly time series in standardized RBI units (`volume_lakh`, `value_crore`, plus `*_exact`) without modifying base tables.
- **Source Selection Rules:**
  - `2019-11-01` – `2026-07-01` (`81` months × `57` metrics = `4,617` rows): From `csv_monthly_payments`.
  - `2026-08-01` (`1` month × `55` mapped metrics = `55` rows): From `rbi_psi_payment_systems` and `rbi_psi_channels` (`report_release = '2026-09'`, `period_type = 'monthly'`, `period_date = '2026-08-01'`).
  - `2026-09-01` – `2026-10-01` (`2` months × `55` mapped metrics = `110` rows): From `rbi_psi_payment_systems` and `rbi_psi_channels` (`report_release = '2026-10'`, `period_type = 'monthly'`, `period_date IN ('2026-09-01', '2026-10-01')`).
- **Metric Mapping & Exclusion Rules (Approved Decisions):**
  - Maps the **`55` comparable metrics** explicitly (`40` Part I + `15` Part II) via a deterministic mapping CTE (`metric_code` ↔ `(source_part, item_code)`), flagged with `has_rbi_equivalent = 1` (`84` months each = `4,620` rows).
  - **Legacy ECS Handling (Approved):** Include `ecs_credit` and `ecs_debit` (`2` CSV metrics) in `v_monthly_payments_extended` through `2026-07-01` (`81` months each = `162` rows) flagged with `has_rbi_equivalent = 0`. Never extrapolate or invent rows/zeros for `2026-08-01` – `2026-10-01`; their absence in August–October 2026 is preserved as `NULL` rather than `0`.
  - **Micro-ATM Alias Handling (Approved):** Preserve the established source mapping (`micro_atm_aeps_cash_withdrawals` ↔ Part II `5.1` `AePS`) and set `is_alias_duplicate = 1` across **all `84` months** (`2019-11-01` – `2026-10-01`) so analytical aggregations exclude `is_alias_duplicate = 1` uniformly and prevent double-counting.
  - Preserves `is_subtotal`, `is_subset` (`upi_ussd` / `B.2.6.1`), `derived_volume_txns` / `is_derived_value` (`2023-09-01` `ppi_all` base `volume_lakh` stays `NULL`), `source_name`, `source_file`, `report_release`, and `is_provisional`.

### 3.3 `v_upi_source_reconciliation` (`12` rows: `2025-04-01` – `2026-03-01`)
- **Purpose:** Side-by-side audit view of FY 2025–26 UPI figures without merging sources.
- **Logic:** Left-joins `npci_upi_monthly` (`report_month`) with `csv_monthly_payments` (`metric_code = 'upi'`) and `v_rbi_latest_payment_systems` (`item_code = 'B.2.6'`, `period_type = 'monthly'`), exposing `npci_volume_lakh`, `csv_volume_lakh`, `rbi_volume_lakh`, `npci_value_crore`, `csv_value_crore`, `rbi_value_crore`, `npci_minus_csv_vol_lakh`, `npci_minus_csv_val_crore`, and `value_currency_assumed`.

---

## 4. Database Validation Plan

After building `data/database/bharat_digital_payments.db`, automated Python + SQL checks must assert:
1. **Row Counts:** `csv_monthly_payments` = `4,617`; `rbi_psi_payment_systems` = `320`; `rbi_psi_channels` = `120`; `rbi_psi_infrastructure` = `104`; `rbi_psi_international` = `60`; `rbi_psi_frauds` = `99`; `npci_upi_monthly` = `12`.
2. **Primary Key & Index Integrity:** `PRAGMA integrity_check` = `'ok'`; `0` duplicate primary keys across all 7 tables.
3. **NULL Preservation:** `csv_monthly_payments` has `125` `NULL`s in `volume_txns`, `122` in `value_inr` / `value_paise`; `rbi_psi_payment_systems` has `80` `NULL`s in `period_date` (`40` per release for `FY 2025-26`); `rbi_psi_channels` has `30` `NULL`s in `period_date` (`15` per release).
4. **Numeric Precision & Paise Parity:**
   - Every `*_exact` `TEXT` value matches the CSV source string 1:1.
   - `csv_monthly_payments` (`value_paise` strict validation):
     - Assert every non-`NULL` `value_inr_exact` has at most `2` decimal places, converts via exact `Decimal(value_inr_exact) * 100` without rounding or silent truncation, and stays within signed 64-bit integer range (`-2^63` to `2^63 - 1`).
     - Assert `0` mismatches across all `4,495` non-`NULL` rows; if any row ever violates the exact-paise condition, confirm `value_inr_exact` is preserved, `value_paise` is `NULL`, and the reason is documented.
   - `REAL` columns match `Decimal(*_exact)` within `1e-12` relative tolerance.
5. **Release-Specific & Revision Verification:**
   - `rbi_psi_channels` contains both `'2026-09'` and `'2026-10'` rows for `September 2026`, with exact deltas (`+32.858101`, `+1.122465`, `+31.735636` ₹ Cr) queryable across releases, while `v_rbi_latest_channels` returns `90` rows with the `'2026-10'` revised values.
6. **View Correctness:**
   - `v_rbi_latest_*` row counts equal `240`, `90`, `78`, `45`, `50`.
   - `v_monthly_payments_extended` returns `4,782` rows (`55` mapped metrics × `84` consecutive months with `has_rbi_equivalent = 1` + `ecs_credit` and `ecs_debit` × `81` months through `2026-07-01` with `has_rbi_equivalent = 0`), with `0` `FY 2025-26` rows mixed in, absence of `ecs_credit`/`ecs_debit` in `Aug–Oct 2026` preserved as `NULL` (never `0`), and `is_alias_duplicate = 1` on `micro_atm_aeps_cash_withdrawals` / Part II `5.1` across all `84` months (`0` double-counted alias or `is_subset` rows).
   - `v_upi_source_reconciliation` returns `12` rows matching the previously audited `-0.04` to `+0.02` Cr NPCI-vs-CSV/RBI differences.
7. **Foreign-Key Integrity:** Base tables intentionally avoid cross-source foreign keys (no orphan risk); if a helper `dim_metric_mapping` table is added during build, assert `PRAGMA foreign_key_check` returns `0` violations.

---

## 5. Key Decisions & Approved Design Sign-Off

### Core Architecture Decisions
1. **Dual Precision Storage (`_exact TEXT` + `REAL` + `INTEGER`):** Prevents SQLite IEEE-754 float drift on 16–17 digit monetary/volume strings while keeping SQL aggregations and Power BI numeric columns fast and ergonomic.
2. **Release-Aware Unified RBI Tables (`report_release` in PK):** Consolidates September and October CSVs cleanly into 5 RBI tables using `period_label` / `snapshot_label` in composite PKs (avoiding `NULL` `period_date` on `FY 2025-26` rows).
3. **Explicit `55`-Metric RBI Mapping:** Maps the `55` comparable CSV metrics (`40` Part I + `15` Part II) cleanly to RBI releases for `Aug–Oct 2026`.

### Approved Review Decisions (Confirmed 2026-12-18)
1. **Legacy `ecs_credit` / `ecs_debit` in `v_monthly_payments_extended`:** Include `ecs_credit` and `ecs_debit` through `2026-07-01` with `has_rbi_equivalent = 0` (`1` for the `55` mapped metrics). For August–October 2026, preserve their absence as `NULL` rather than `0` (no fabricated RBI rows).
2. **Micro-ATM Alias in `v_monthly_payments_extended`:** Set `is_alias_duplicate = 1` for the AePS Micro-ATM alias (`micro_atm_aeps_cash_withdrawals` / RBI Part II `5.1` `AePS`) across **all `84` months**, preserving the established source mapping and preventing double-counting.
3. **`value_paise INTEGER` Inclusion & Strict Precision Condition:** Include `value_paise INTEGER` alongside `value_inr_exact TEXT` and `value_inr REAL` in `csv_monthly_payments`, subject to strict validation:
   - Verify every non-`NULL` source value has at most `2` decimal places.
   - Use exact decimal arithmetic (`decimal.Decimal`) for conversion.
   - Never round or silently truncate.
   - Verify SQLite signed 64-bit integer range (`-9,223,372,036,854,775,808` to `9,223,372,036,854,775,807`).
   - If a value cannot be represented exactly in paise, preserve its exact `TEXT` value (`value_inr_exact`), leave `value_paise` as `NULL`, and document the reason.

**Blueprint Status:** Approved for Phase 6 — Step 2 implementation (`0` unresolved questions remaining).

