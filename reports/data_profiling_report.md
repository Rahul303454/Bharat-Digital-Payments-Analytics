# Data Profiling & Quality Assessment Report — Bharat Digital Payments Analytics

**Project:** Bharat Digital Payments Analytics (2019–2026)  
**Assessment Scope:** Strictly read-only profiling of all four raw files in `data/raw/`  
**Verification Baseline:** `G:\Data Analytics\Bharat-Digital-Payments-Analytics_backup_2026-12-18\data\raw\`

---

## 1. Dataset Inventory

All four datasets in `data/raw/` are readable, unmodified, and match the verified backup byte-for-byte (SHA-256 verified before and after profiling).

| # | Filename | Format | Size (Bytes) | Source Classification | Primary Content |
| :-: | :--- | :---: | ---: | :--- | :--- |
| 1 | `payments-monthly.csv` | CSV (UTF-8) | 111,642 | Third-party compiled time series (RBI indicators) | 81 monthly records across 114 payment system volume/value metrics (`2019-11-01` – `2026-07-01`) |
| 2 | `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` | Excel (`.XLSX`) | 505,609 | Official RBI report (`September 2026`) | 5-part report: Payment & settlement systems, channels, infrastructures, international cards/PPIs, and domestic payment frauds |
| 3 | `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` | Excel (`.XLSX`) | 505,897 | Official RBI report (`October 2026`) | 5-part report mirroring the September 2026 structure, shifted forward 1 month (`October 2026`) |
| 4 | `Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx` | Excel (`.xlsx`) | 18,173 | Official NPCI-format UPI statistics (`SheetJS` export) | 12 monthly UPI records for FY 2025–26 (`April-2025` – `March-2026`), including live banks |

**SHA-256 Checksums (verified against backup):**
- `payments-monthly.csv`: `E0CBEA505FDAD683D1B0A6BA813ABDD870802A0D34C7AEA2B06088D1C37F5BA6`
- `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX`: `95DF8E48EE77C979CC73A2EA9762713DBD1FD1DE51F36AFEE322F5B11CD5A1E7`
- `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX`: `2F1A8B11F0618858E7F639DF9CA1E1509D4593EE2D3653740D5314811566230A`
- `Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx`: `29EB9036EED9275C4EB8BD079299E68AF84BCB4EFAFB30671DA3B78E22AAB3EE`

---

## 2. Dataset-Wise Profiling Results

### 2.1 `payments-monthly.csv`
- **Structure & Dimensions:** Flat tabular CSV with **81 rows** × **115 columns** (`1` date column + `57` paired `number of transactions` and `value` columns).
- **Pandas Data Types:** `int64` (`61` columns), `float64` (`53` columns, including nullable integer-valued columns containing `NaN` and decimal value columns), `str` (`1` column: `date`).
- **Granularity:** Aggregate system-wide monthly statistics (not transaction-level records).
- **Numeric Characteristics:**
  - **Negative values:** `0` across all 114 numeric columns.
  - **Zero values:** Present in 6 columns: `ECS credit, number of transactions` (`31`), `ECS credit, value` (`31`), `ECS debit, number of transactions` (`4`), `ECS debit, value` (`4`), `Paper instruments, other, number of transactions` (`70`), and `Paper instruments, other, value` (`70`).
  - **Key Observed Ranges (81 months):**
    - `CCIL-operated systems`: `134,274` txns (`2020-04-01`) to `583,792` txns (`2026-07-01`); value `₹98.09 lakh Cr` to `₹362.65 lakh Cr`.
    - `RTGS, all`: `5,434,644` txns (`2020-04-01`) to `36,745,300` txns (`2026-03-01`); value `₹64.44 lakh Cr` to `₹237.59 lakh Cr`.
    - `UPI`: `999,574,376` txns (`2020-04-01`) to `23,658,353,000` txns (`2026-07-01`); value `₹1.51 lakh Cr` (`2020-04-01`) to `₹29.90 lakh Cr` (`2026-05-01`), median `14.05 lakh Cr`.
    - `NEFT`: `175,979,263` txns (`2020-04-01`) to `939,043,100` txns (`2026-03-01`); value `₹13.06 lakh Cr` to `₹56.62 lakh Cr`.
    - `IMPS`: `122,474,581` txns (`2020-04-01`) to `580,636,000` txns (`2024-03-01`); value `₹1.21 lakh Cr` to `₹7.40 lakh Cr` (`2026-03-01`).
    - `Credit card payments`: `76,853,233` txns (`2020-04-01`) to `605,266,680` txns (`2026-07-01`); value `₹0.21 lakh Cr` to `₹2.19 lakh Cr` (`2026-03-01`).
    - `Debit card payments`: `91,712,200` txns (`2026-02-01`) to `450,084,588` txns (`2020-01-01`); value `₹0.23 lakh Cr` (`2020-04-01`) to `₹0.76 lakh Cr` (`2021-10-01`).
    - `Paper instruments, all`: `17,681,646` txns (`2020-04-01`) to `88,716,518` txns (`2020-01-01`); value `₹1.64 lakh Cr` to `₹7.22 lakh Cr` (`2021-03-01`).
    - `Total payments (RTGS and retail)`: `2,378,150,196` txns (`2020-04-01`) to `27,226,357,625` txns (`2026-07-01`); value `₹84.05 lakh Cr` (`2020-04-01`) to `₹346.14 lakh Cr` (`2026-03-01`).
    - `Total digital payments (everything but paper)`: `2,360,468,550` txns (`2020-04-01`) to `27,181,679,625` txns (`2026-07-01`); value `₹82.41 lakh Cr` (`2020-04-01`) to `₹339.22 lakh Cr` (`2026-03-01`).

---

### 2.2 `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` (RBI September 2026 Report)
- **Sheet & Metadata:** `1` visible sheet (`September 2026`), `lastModifiedBy: RBIWebsite Support, Shraddha`, `modified: 2026-10-26T11:29:13Z`.
- **Dimensions:** Declared `B1:O392` (`392` rows × `15` cols); populated cells span `B2:J172` (`164` non-empty rows, `965` non-empty cells: `420` `str`, `43` `int`, `502` `float`), `36` merged cell ranges, `188` formula cells (with cached values).
- **Table Structure (5 Stacked Sections + Footnotes):**
  - **Part I (`R2:J52`):** Payment & Settlement System Statistics (`43` rows, `R10`–`R52`) across `Volume (lakh)` (`C`–`F`) and `Value (₹ crore)` (`G`–`J`) for `FY 2025-26`, `2025 September`, `2026 August`, `2026 September`.
  - **Part II (`R54:J75`):** Payment Modes and Channels (`16` rows, `R60`–`R75`) across the same 4 periods and 2 metrics.
  - **Part III (`R77:F94`):** Payment Infrastructures (lakh) (`13` rows, `R82`–`R94`) for `As on March 2026`, `2025 September`, `2026 August`, `2026 September`.
  - **Part IV (`R96:F115`):** Payment Modes and Channels (International) (`15` rows, `R101`–`R115`) across `Volume (lakh)` and `Value (₹ crore)` for `August 2026` and `September 2026`.
  - **Part V (`R117:F167`):** Domestic Payment Frauds (`49` monthly rows, `R119`–`R167`) with `Volume (Lakh)`, `Value (Crore)`, `One in every X payment transaction fraudulent`, and `FTS (Fraud / Payment Value * 10000)`.
  - **Notes (`R168`, `R172`):** Symbol legends (`@`, `#`, `$`, `*`) and 6 official explanatory notes.

---

### 2.3 `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` (RBI October 2026 Report)
- **Sheet & Metadata:** `1` visible sheet (`October 2026`), `lastModifiedBy: RBIWebsite Support, Shraddha`, `modified: 2026-11-20T10:36:33Z`.
- **Dimensions:** Declared `B2:N394` (`394` rows × `14` cols); populated cells span `B2:J174` (`163` non-empty rows, `970` non-empty cells: `422` `str`, `42` `int`, `506` `float`), `36` merged cell ranges, `188` formula cells (with cached values).
- **Table Structure (5 Stacked Sections + Footnotes):**
  - **Parts I–III:** Identical line-item structure to September 2026, with reporting columns `FY 2025-26` (or `As on March 2026`), `2025 October`, `2026 September`, `2026 October`.
  - **Part IV:** International transactions for `September 2026` and `October 2026`.
  - **Part V (`R119:F168`):** Domestic Payment Frauds (`50` monthly rows, `September 2022` – `October 2026`):
    - Fraud Volume (`Lakh`): min `1.5362` (`December 2022`), max `4.1300` (`October 2026`), median `2.3989`.
    - Fraud Value (`Crore`): min `194.9630` (`January 2023`), max `599.2500` (`October 2026`), median `384.0500`.
    - `One in every X payment transaction fraudulent`: min `47,018.00` (`February 2023`), max `121,303.33` (`March 2025`), median `76,759.02`.
    - `FTS` (parsed numeric `bps`): min `0.0940 bps` (`March 2025`), max `0.2400 bps` (`May 2024`), median `0.1485 bps`.
  - **Notes (`R170`, `R174`):** Identical symbol legends and 6 explanatory notes.

---

### 2.4 `Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx` (NPCI UPI Monthly)
- **Sheet & Metadata:** `1` visible sheet (`Product Statistics`), `Application: SheetJS`, empty `docProps/core.xml`.
- **Dimensions:** `A1:D13` (`13` rows × `4` cols: `1` header + `12` monthly rows), `0` merged cells, `0` formulas.
- **Data Types:** All `52` cells are stored as **strings (`str`)**, using Indian-style comma formatting (`29,52,542.05`).
- **Columns & Observed Ranges (12 months, `April-2025` – `March-2026`):**
  - `Month`: `March-2026` down to `April-2025` (reverse chronological).
  - `No. of Banks live on UPI`: `668` (`April-2025`) to `705` (`March-2026`).
  - `Volume (In Mn.)`: `17,893.42` (`April-2025`) to `22,641.11` (`March-2026`); 12-month sum = `241,616.88 Mn`.
  - `Value (In Cr.)`: `23,94,925.87` (`April-2025`) to `29,52,542.05` (`March-2026`); 12-month sum = `3,14,23,249.71 Cr`.

---

## 3. Date Coverage & Continuity

| Dataset / Section | Start | End | Count & Frequency | Continuity / Order |
| :--- | :--- | :--- | :--- | :--- |
| `payments-monthly.csv` | `2019-11-01` | `2026-07-01` | 81 months (Monthly) | Strictly ascending, `1`-month steps, `0` gaps |
| `PSI092026...` Parts I–III | `FY 2025-26` / `Sep 2025` / `Mar 2026` | `Sep 2026` | 4 comparison columns | Snapshots / selected months (`Aug 2026` fills CSV→Sep gap) |
| `PSI092026...` Part IV | `August 2026` | `September 2026` | 2 months | Consecutive |
| `PSI092026...` Part V (Frauds) | `September 2022` | `September 2026` | 49 months (Monthly) | Strictly ascending, consecutive (`Jauuary 2025` typo) |
| `PSI102026...` Parts I–III | `FY 2025-26` / `Oct 2025` / `Mar 2026` | `Oct 2026` | 4 comparison columns | Snapshots / selected months |
| `PSI102026...` Part IV | `September 2026` | `October 2026` | 2 months | Consecutive |
| `PSI102026...` Part V (Frauds) | `September 2022` | `October 2026` | 50 months (Monthly) | Strictly ascending, consecutive (`Jauuary 2025` typo) |
| `Product-Statistics-UPI...` | `April-2025` | `March-2026` | 12 months (FY 2025–26) | Reverse-chronological, consecutive, `0` gaps |

---

## 4. Missing-Value Analysis

### `payments-monthly.csv`
`110` of `115` columns have **0 missing values**. `5` columns contain missing values:

| Column | Null Count | Null % | Missing Range | Non-Null Behavior |
| :--- | ---: | ---: | :--- | :--- |
| `ECS credit, number of transactions` | 47 | 58.02% | `2022-05-01` – `2026-04-01` | 34 non-null (31 zeros; values only in late 2019/early 2020) |
| `ECS credit, value` | 46 | 56.79% | `2022-05-01` – `2026-04-01` | 35 non-null (31 zeros; 1 extra non-null row vs txns) |
| `ECS debit, number of transactions` | 77 | 95.06% | `2019-11-01` – `2026-04-01` | 4 non-null (all `0`: `2025-12-01`, `2026-05`–`07`) |
| `ECS debit, value` | 76 | 93.83% | `2019-11-01` – `2026-04-01` | 5 non-null (4 zeros; `2020-03-01` = `1,000,000`) |
| `Prepaid payment instruments (wallets and prepaid cards), all, number of transactions` | 1 | 1.23% | `2023-09-01` only | 80 non-null (`0` zeros); component `wallets` (`492,709,723`) + `cards` (`121,606,515`) = `614,316,238` are present |

### Excel Workbooks
- **`PSI092026...` & `PSI102026...`:** `0` missing values inside populated data cells of Parts I–V. Trailing styled/empty rows and columns (`K`–`O`/`N` and below footnotes) contain no data.
- **`Product-Statistics-UPI...`:** `0` missing values (`12/12` rows populated across all 4 columns).

---

## 5. Duplicate Analysis

- **`payments-monthly.csv`:**
  - **Duplicate rows:** `0`.
  - **Duplicate dates:** `0` (`81` unique dates).
  - **Duplicate / Identical Columns (2 exact pairs):**
    - `Cash withdrawals at micro ATMs (banking correspondents), number of transactions` == `Cash withdrawals at micro ATMs, using AePS, number of transactions` (100% identical across all 81 rows).
    - `Cash withdrawals at micro ATMs (banking correspondents), value` == `Cash withdrawals at micro ATMs, using AePS, value` (100% identical across all 81 rows).
- **`PSI092026...` & `PSI102026...`:** `0` duplicate line items within any Part; `0` duplicate months in Part V.
- **`Product-Statistics-UPI...`:** `0` duplicate rows; `0` duplicate months.

---

## 6. Units & Metric Definitions

- **CSV (`payments-monthly.csv`):** Headers do **not** explicitly state units (`number of transactions`, `value`). Empirical cross-verification against official RBI PSI sheets proves counts are in **single transactions (`1` unit)** and values are in **single Indian Rupees (`₹1`)**.
- **RBI PSI Workbooks (`PSI092026...`, `PSI102026...`):** Units are explicitly labeled:
  - Volume: **`lakh`** ($10^5$ transactions)
  - Value: **`₹ crore`** ($10^7$ INR)
  - Infrastructure: **`lakh`** ($10^5$ units)
  - Fraud `One in every X payment transaction fraudulent`: ratio (total transactions per 1 fraudulent transaction)
  - Fraud `FTS`: `(Fraud / Payment Value * 10000)` in **`bps`** (basis points; text-encoded `'0.127 bps'`)
- **NPCI UPI Workbook (`Product-Statistics-UPI...`):**
  - `No. of Banks live on UPI`: integer count
  - `Volume (In Mn.)`: **millions** ($10^6$ transactions)
  - `Value (In Cr.)`: **crores** ($10^7$, INR implied; `₹` symbol omitted from header)
- **Key Footnote & Scope Definitions (from RBI Notes):**
  - RBI figures are explicitly **provisional**.
  - `ECS` merged into `NACH` w.e.f. `January 31, 2020`.
  - Card & PPI series definitions were revised w.e.f. `November 2019` (Parts I–II cover **domestic financial transactions only**, excluding failed transactions, chargebacks, reversals, and expired cards/wallets).
  - `2.6.1 of which USSD` is an *included subset* of `2.6 UPI` (must not be double-counted).
  - `Part V` fraud statistics reflect **CPFIR** domestic reports (SCBs excluding RRBs, non-bank PPI issuers, non-bank credit card issuers) and exclude attempted frauds.

---

## 7. Cross-Source Comparison

> **Provenance Distinction:** `PSI092026...` and `PSI102026...` are official RBI workbooks, and `Product-Statistics-UPI...` reflects official NPCI monthly UPI statistics. `payments-monthly.csv` is a third-party compiled time series whose provenance is tracked separately.

### 7.1 Official RBI September 2026 vs. October 2026 Reports
- **`FY 2025-26` (Parts I–II) & `As on March 2026` (Part III):** **100% identical** across all cells.
- **`September 2026` Overlap (Parts I–IV):** All cells match **100% identically except 3 cells in Part II (`Mobile Payments` Value)**, which were revised upward by **`+32.8581 ₹ crore`** in the October 2026 release:
  - `1 Mobile Payments (mobile app based)` Value: `3,977,993.5488 Cr` → `3,978,026.4069 Cr` (`+32.8581 Cr`)
  - `1.1 Intra-bank $` Value: `744,123.8748 Cr` → `744,124.9973 Cr` (`+1.1225 Cr`)
  - `1.2 Inter-bank $` Value: `3,233,869.6739 Cr` → `3,233,901.4096 Cr` (`+31.7356 Cr`)
- **Part V (Domestic Frauds, `September 2022` – `September 2026`, 49 months):** **100% identical** across all 4 metrics; October 2026 appends `October 2026`.

### 7.2 Official RBI Reports vs. Third-Party `payments-monthly.csv`
Comparing all **38 matched payment series** across Parts I & II (converting CSV counts `/ 1e5` to `lakh` and values `/ 1e7` to `₹ crore`):
- **`September 2025` (`PSI092026...` vs. CSV `2025-09-01`):** **0 discrepancies** (`|Δvol| ≤ 1e-4 lakh`, `|Δval| ≤ 1e-3 Cr`).
- **`October 2025` (`PSI102026...` vs. CSV `2025-10-01`):** **0 discrepancies** (`|Δvol| ≤ 1e-4 lakh`, `|Δval| ≤ 1e-3 Cr`).
- **`FY 2025-26` (`PSI` vs. 12-month CSV sum `2025-04-01`–`2026-03-01`):** **0 material discrepancies** across all 38 series (only `Total Retail Payments` shows a negligible `0.001084 lakh` = `108` txns out of `281.95 billion`, and `-0.000505 Cr` out of `104.88 million Cr`, consistent with floating-point/rounding differences).

### 7.3 NPCI UPI Monthly (`FY 2025-26`) vs. RBI / CSV
- **Volume:** Matches RBI/CSV to 2 decimal places in `Mn` across all 12 months (`±0.005 Mn` rounding difference; 12-month sum `241,616.88 Mn` = `2,416,168.80 lakh` vs. `2,416,168.86 lakh` in RBI `C29` and CSV).
- **Value:** Exhibits minor reporting/revision differences of **`-0.04` to `+0.02 ₹ crore`** in 9 of 12 months:
  - Example: `October 2025` is `27,27,790.68 Cr` (NPCI) vs. `27,27,790.71 Cr` (RBI `H29` and CSV).
  - Example: `March 2026` is `29,52,542.05 Cr` (NPCI) vs. `29,52,542.03 Cr` (CSV).
  - FY 2025–26 total: `3,14,23,249.71 Cr` (NPCI) vs. `3,14,23,249.74 Cr` (RBI `G29` and CSV).

---

## 8. Data Quality Issues Summary

1. **CSV Subtotal Reconciliation Gaps (clustered in `2023-09-01` to `2023-12-01`):**
   - `2023-09-01`: `PPI all, txns` is `NaN` even though `wallets + cards = 614,316,238` and `Total retail, txns` exceeds the sum of non-null components by that exact `614,316,238`. Also `Debit card, txns` differs from `PoS + other` by `-29,805`.
   - `2023-10-01`: `Mobile payments, value` differs from `same bank + between banks` by `-2,571.10`; `ATM cash withdrawals, value` differs from `credit + debit + prepaid` by `-98.99`.
   - `2023-11-01`: `PPI all, value` differs from `wallets + cards` by `-10.03`; `PPI cards, value` differs from `PoS + other` by `+2.54`; `Total retail, value` differs from component sum by `+7.52`.
   - `2023-12-01`: `Mobile payments, txns` differs by `+4`; `Debit card, value` differs by `+11.05`; `PPI all, value` differs by `-8.40`; `Total retail, value` differs by `+33.47`.
2. **CSV ECS Sparse Blanks & `2020-03-01` Anomaly:** `ECS debit` has `value = 1,000,000` on `2020-03-01` while `number of transactions` is `NaN`; both ECS credit and debit switch from `NaN` to `0` in `2026-05-01`.
3. **CSV Redundant Column Pair:** `micro ATMs (banking correspondents)` and `micro ATMs, using AePS` are 100% identical.
4. **RBI Workbooks Formatting & Typo:**
   - Month typo `'Jauuary 2025'` at `B147` in **both** RBI Excel files.
   - `FTS` column stored as strings (`'0.127 bps'`).
   - Non-tabular 5-part stacked report layout with 36 merged ranges, mixed header types (`'2025\nOctober'` vs `2026`), trailing spaces in labels, footnote symbols (`@`, `#`, `$`, `*`), inconsistent formula vs hardcoded totals, and empty formatted ranges extending to row `392`/`394`.
5. **NPCI UPI Workbook String Formatting:**
   - All numeric values stored as text strings (`str`) with Indian comma grouping (`29,52,542.05`).
   - Trailing `\t` tab characters in `April-2025`, `May-2025`, and `June-2025` (`No. of Banks live on UPI` and `Volume (In Mn.)`).
   - Reverse-chronological row ordering.

---

## 9. Known Limitations

- **Third-Party CSV Provenance:** `payments-monthly.csv` has no embedded publisher metadata or unit labels (though cross-checks confirm alignment with RBI PSI series).
- **Incomplete Monthly Coverage Beyond `2026-07-01`:** `August 2026`, `September 2026`, and `October 2026` are available from official RBI Parts I–IV, but earlier months of `2026` before August (besides `FY 2025-26` totals and `Mar 2026` infrastructure) come only from the CSV (`up to 2026-07-01`).
- **Narrower Scope of Infrastructure, International, and Live-Bank Series:**
  - Payment Infrastructure (Part III) covers only 6 discrete snapshots (`Sep 2025`, `Oct 2025`, `Mar 2026`, `Aug 2026`, `Sep 2026`, `Oct 2026`).
  - International card/PPI transactions (Part IV) cover only `Aug 2026`–`Oct 2026`.
  - NPCI UPI live bank counts cover only `April 2025`–`March 2026` (12 months).
- **Provisional Data Status:** RBI notes explicitly state all PSI data is provisional (evidenced by the ₹32.86 Cr September 2026 Mobile Payments revision).
- **Structural Break:** Card and PPI definitions changed in `November 2019` (CSV starts `2019-11-01`, avoiding pre-Nov 2019 breaks, while ECS merged into NACH on `January 31, 2020`).

---

## 10. Recommendations for Data Preparation (Next Phase)

1. **Preserve Raw Files & Build Reproducible Python Parsers in `src/`:** Never edit `data/raw/`; output normalized tables to `data/processed/` and load into SQLite (`data/database/`).
2. **Standardize Units & Schemas Explicitly:**
   - Store clear unit suffixes in column names or normalized long-format tables (e.g., `volume_txns` or `volume_lakh`, `value_inr` or `value_crore`), avoiding silent unit mismatches (`1` vs `lakh` vs `Mn`, `₹1` vs `₹ crore`).
   - Keep `2.6.1 USSD` flagged as an `"of which"` subset of `UPI` so aggregations never double-count it.
3. **Preserve Missingness & Flag Reconciliation Adjustments:**
   - Do **not** blindly impute `NaN` with `0` for `ECS credit`/`ECS debit` or `2023-09-01` PPI transactions.
   - If deriving `2023-09-01` PPI total txns from `wallets + cards` (`614,316,238`) in a cleaned analytical table, log it transparently as a derived reconciliation flag (`is_imputed_from_components`), and preserve raw discrepancies in `2023-09`–`2023-12` in documentation.
4. **Normalize RBI Excel Parsers (Parts I–V Separately):**
   - Split each RBI workbook into 5 clean normalized tables (`settlement_payment_systems`, `payment_channels`, `payment_infrastructure`, `international_payments`, `domestic_payment_frauds`), stripping footnote markers (`@`, `#`, `$`, `*`) and whitespace into separate metadata/note columns.
   - Fix `'Jauuary 2025'` → `2025-01-01` via explicit date parsing, and strip `' bps'` from `FTS` into a `float` column (`fts_bps`).
   - When combining `August 2026`, `September 2026`, and `October 2026` from the two RBI workbooks, prefer the later `October 2026` revision for `September 2026` (capturing the `+32.86 Cr` Mobile Payments revision) and record source provenance (`source_file`, `is_provisional`).
5. **Normalize NPCI UPI Table:** Strip trailing `\t` whitespace and Indian-system commas (`,`), cast `banks` to `int` and `volume_mn`/`value_cr` to `float`, sort chronologically (`April-2025` → `March-2026`), and maintain it separately from RBI UPI series with explicit reconciliation notes.
