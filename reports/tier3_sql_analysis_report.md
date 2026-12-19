# Tier 3 SQL Business Analysis Report — Bharat Digital Payments Analytics (2019–2026)

**Project:** Bharat Digital Payments Analytics  
**Phase:** Phase 7 — Step 4: Tier 3 SQL Business Analysis  
**Database:** `data/database/bharat_digital_payments.db` (read-only execution)  
**SQL Script:** `sql/06_tier3_analysis.sql` (`8` SQL query blocks covering all `6` Tier 3 questions: `Q2.2`, `Q4.4`, `Q5.3`, `Q7.1`, `Q7.2`, `Q7.3`)  

---

## Executive Summary of Validation Outcomes

All `6` Tier 3 questions (`8` query blocks) were executed read-only and verified independently using exact `Decimal` arithmetic:

| Check | Scope | Outcome | Measured Result |
|---|---|---|---|
| Query execution | `8` SQL blocks in `sql/06_tier3_analysis.sql` | **PASS** | `0` errors; row counts `[40, 45, 5, 12, 1, 3, 23, 22]` |
| `Q2.2` Exact integer paise vs `Decimal` | All `40` `(fiscal_year, metric_code)` rows in `csv_monthly_payments` | **PASS** | `sql_sum_type = 'integer'`, `0` paise nulls, `0` mismatches against `Decimal` (`float` drift up to `-0.000000060` Cr isolated) |
| `Q4.4` International leaf-to-total parity | All `3` monthly snapshots (`Aug–Oct 2026`) | **PASS** | Leaf sums equal `TOTAL_INTERNATIONAL` within `<= 2.01e-12` (cached Excel float parity) |
| `Q7.1` NPCI vs CSV/RBI Decimal diff | `12` months (`FY 2025-26`) + published `FY 2025-26` RBI row | **PASS** | Exact cumulative difference `-0.06` lakh (`-0.03` Cr assumed); monthly bounds `-0.05` to `+0.04` lakh & `-0.04` to `+0.02` Cr |
| `Q7.2` Sep-to-Oct revision audit | All `5` unified RBI tables (`'2026-09'` vs `'2026-10'`) | **PASS** | Exactly `3` value revisions (`Part II` `Sep 2026` items `1`, `1.1`, `1.2`: `+32.8581009003`, `+1.1224652`, `+31.7356357` Cr); `0` silent overwrites |
| `Q7.3` Governance & `NULL` integrity | All `7` base tables + `v_monthly_payments_extended` | **PASS** | `125`/`122` CSV nulls, `1` derived PPI row, `84` alias rows, `81` subset rows, `162` legacy ECS rows, `0` missing cached formulas |
| Strict isolation | Tier 1/2 scripts/reports, DB schema, CSVs, raw hashes, Git | **PASS** | Completely unmodified; `4` raw SHA-256 hashes match backup |

---

## Tier 3 Findings by Business Question

### Q2.2 — Exact Integer-Paise Monetary Totals & YoY Growth (`Nov 2019` – `Jul 2026`)

- **Business Question:** Using exact 64-bit integer `value_paise` arithmetic rather than floating-point `REAL`, what are the exact INR and INR crore totals across fiscal years in the CSV window (`Nov 2019` – `Jul 2026`), and how much float drift does SQLite `REAL` introduce?
- **SQL Query Reference:** `Q2.2` in `sql/06_tier3_analysis.sql` (`csv_monthly_payments`, `40` rows = `5` metrics × `8` CSV fiscal-year slices).
- **Actual Result — Complete 12-Month Fiscal Years (`FY 2020-21` – `FY 2025-26`) Exact Totals:**

| `metric_code` | `fiscal_year` | `sum_paise_int` (`INTEGER`) | `exact_sum_crore` (`10^9` paise = 1 Cr) | `float_drift_crore` (`exact - REAL`) | `exact_full_fy_yoy_delta_crore` | `full_fy_yoy_val_pct` |
|---|---|---:|---:|---:|---:|---:|
| `total_payments` | `FY 2020-21` | 147,085,595,712,134,280 | 147,085,595.712134280 | 0.000000000 | NULL | NULL |
| `total_payments` | `FY 2021-22` | 181,051,565,484,064,400 | 181,051,565.484064400 | -0.000000030 | +33,965,969.771930120 | +23.0927% |
| `total_payments` | `FY 2022-23` | 215,858,792,838,540,800 | 215,858,792.838540800 | 0.000000000 | +34,807,227.354476400 | +19.2250% |
| `total_payments` | `FY 2023-24` | 250,036,131,236,109,500 | 250,036,131.236109500 | 0.000000000 | +34,177,338.397568700 | +15.8332% |
| `total_payments` | `FY 2024-25` | 293,413,452,901,646,100 | 293,413,452.901646100 | 0.000000000 | +43,377,321.665536600 | +17.3484% |
| `total_payments` | `FY 2025-26` | 332,251,132,712,086,800 | 332,251,132.712086800 | 0.000000000 | +38,837,679.810440700 | +13.2365% |
| `total_digital_payments` | `FY 2025-26` | 325,103,564,672,086,800 | 325,103,564.672086800 | **-0.000000060** | +38,803,461.510440700 | +13.5534% |
| `total_retail_payments` | `FY 2025-26` | 104,878,484,433,630,280 | 104,878,484.433630280 | -0.000000015 | +12,852,713.797059690 | +13.9664% |
| `upi` | `FY 2025-26` | 31,423,249,740,000,000 | 31,423,249.740000000 | 0.000000000 | +5,366,295.070000000 | +20.5945% |
| `paper_instruments_all` | `FY 2025-26` | 7,147,568,040,000,000 | 7,147,568.040000000 | 0.000000000 | +34,218.300000000 | +0.4810% |

*(Partial CSV slices also included cleanly: `FY 2019-20` `5m` = `₹66,370,894.702624100` Cr total; `FY 2026-27` `4m Apr–Jul 2026` = `₹121,004,103.367712300` Cr total.)*

- **Metric & Unit:** `value_paise` (`1 INR = 100 paise`, `1 INR crore = 10^9 paise`) formatted directly via SQLite integer quotient `/` and remainder `%`.
- **Supported Observation:** Every `SUM(value_paise)` remained strictly within signed 64-bit `INTEGER` bounds (`sql_sum_type = 'integer'`, max `3.32e17` vs `9.22e18`), reproducing Python `Decimal` totals identically across all `40` rows (`0` drift). Meanwhile, `REAL` summation showed small IEEE-754 drift up to `-0.000000060` Cr (`-₹0.60`, or `-60` paise) on `FY 2025-26` `total_digital_payments`.
- **Business Interpretation:** Storing integer paise alongside `_exact TEXT` lets SQLite deliver penny-accurate financial ledger totals (`0` truncation/rounding) while verifying that `REAL` columns remain analytically safe (`<1 rupee` drift on `₹325 lakh crore`).
- **Data Limitation / Caution:** `value_paise` exists only for `csv_monthly_payments` (`Nov 2019–Jul 2026`, `<=2` decimal INR precision verified); `Aug–Oct 2026` RBI values reside in `value_crore_exact` TEXT (`<=17` significant digits).

---

### Q4.4 — International / Cross-Border Payment Modes (`Aug–Oct 2026`)

- **Business Question:** Across the `3` available international payment months (`August–October 2026`), how are cross-border transactions distributed across Credit Cards, Debit Cards (`PoS` vs `Online`), PPIs, and ATM Cash Withdrawals?
- **SQL Query Reference:** `Q4.4` in `sql/06_tier3_analysis.sql` (`v_rbi_latest_international`, `45` rows = `3` months × `15` items).
- **Actual Result (Hierarchy Totals & Leaf Breakdown for `Oct 2026`, plus `Aug–Sep 2026` Totals):**

| `item_code` | Payment Mode (`is_subtotal`) | `Oct 2026` Vol (lakh) | `Oct 2026` Val (₹ Cr) | `%` Intl Vol | `%` Intl Val | Avg Ticket (INR) |
|---|---|---:|---:|---:|---:|---:|
| `1` | **Card Payments** (`1`) | **188.1094** | **12,659.10** | **80.94%** | **80.85%** | 6,729.65 |
| `1.1` | Credit Cards (`1`) | 122.6175 | 9,952.81 | 52.76% | 63.56% | 8,116.96 |
| `1.1.1` | — PoS based (`0`) | 53.8982 | 3,639.15 | 23.19% | 23.24% | 6,751.90 |
| `1.1.2` | — Online (`0`) | **68.7193** | **6,313.66** | **29.57%** | **40.32%** | 9,187.60 |
| `1.2` | Debit Cards (`1`) | 65.4919 | 2,706.29 | 28.18% | 17.28% | 4,132.26 |
| `1.2.1` | — PoS based (`0`) | 33.8920 | 1,003.20 | 14.58% | 6.41% | 2,959.99 |
| `1.2.2` | — Online (`0`) | 31.5999 | 1,703.09 | 13.60% | 10.88% | 5,389.56 |
| `2` | **Prepaid Payment Instruments** (`1`) | **38.5352** | **1,533.70** | **16.58%** | **9.80%** | 3,979.99 |
| `2.1` | — PoS based (`0`) | 33.2966 | 1,258.94 | 14.33% | 8.04% | 3,780.98 |
| `2.2` | — Online (`0`) | 5.2386 | 274.76 | 2.25% | 1.75% | 5,244.88 |
| `3` | **Cash Withdrawal at ATMs** (`1`) | **5.7654** | **1,465.12** | **2.48%** | **9.36%** | **25,412.32** |
| `3.1`/`3.2`/`3.3` | — CC / DC / PPI ATM (`0`) | `0.3874` / `3.8379` / `1.5401` | `68.11` / `840.15` / `556.86` | 2.48% | 9.36% | 17,579 / 21,891 / 36,158 |
| `TOTAL_INTERNATIONAL` | **Total International Payments** (`1`) | **232.4100** | **15,657.92** | **100.00%** | **100.00%** | 6,737.20 |

*(Monthly Totals Progression: `Aug 2026` = `171.4906` lakh / `₹12,762.82` Cr -> `Sep 2026` = `203.5597` lakh / `₹14,632.57` Cr -> `Oct 2026` = `232.4100` lakh / `₹15,657.92` Cr.)*

- **Metric & Unit:** Volume in `lakh` transactions; Value in `INR crore`; Ticket Size in `INR`.
- **Supported Observation:** International payments expanded `+35.5%` in volume from `Aug` to `Oct 2026`. `Card Payments` represent `80.85%` of cross-border value (`Oct 2026`), led by `Credit Card Online` (`40.32%` of all international value = `₹6,313.66` Cr). Unlike domestic PPIs (heavy online/wallets), international `PPI` volume is `86.4%` PoS-based (`33.2966` of `38.5352` lakh, typical of travel/forex prepaid cards), and international `ATM withdrawals` carry a large `₹25,412.32` average ticket (`9.36%` of value on `2.48%` of volume).
- **Business Interpretation:** Cross-border spend remains card- and forex-PPI-centric (`Credit Card Online` + `PoS travel cards`), contrasting sharply with domestic UPI dominance.
- **Data Limitation / Caution:** Strictly `3` provisional months (`Aug–Oct 2026`; `Aug` from `'2026-09'`, `Sep–Oct` from `'2026-10'`); insufficient duration for seasonality or YoY claims. Never sum `is_subtotal = 1` with `is_subtotal = 0`.

---

### Q5.3 — Infrastructure Stock vs Monthly Flow Contextual Ratios (`5` Monthly Snapshots)

- **Business Question:** Across the `5` snapshots where both monthly infrastructure stock and monthly transaction flows exist, what are the contextual transactions-per-device ratios for `UPI QR`, `PoS Terminals`, and `ATMs/CRMs`?
- **SQL Query Reference:** `Q5.3` in `sql/06_tier3_analysis.sql` (`5` monthly rows; `As on March 2026` `period_type = 'as_on_date'` explicitly excluded).
- **Actual Result (`5` monthly matched snapshots):**

| `snapshot_date` | `snapshot_label` | `upi_qr_stock_lakh` | `upi_flow_vol_lakh` | **`contextual_upi_txns_per_qr`** | `pos_stock_lakh` | `card_pos_flow_vol_lakh` | **`contextual_card_txns_per_pos`** | `atm_stock_lakh` | `atm_cash_flow_lakh` | **`contextual_withdrawals_per_atm`** |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `2025-09-01` | `September 2025` | 7,089.7474 | 196,334.33 | **27.69** | 121.1610 | 3,193.7045 | **26.36** | 2.4868 | 4,395.4752 | **1,767.53** |
| `2025-10-01` | `October 2025` | 7,174.3387 | 207,009.21 | **28.85** | 123.0824 | 3,438.2036 | **27.93** | 2.4961 | 4,661.9808 | **1,867.71** |
| `2026-08-01` | `August 2026` | 8,130.3247 | 245,089.58 | **30.15** | 102.0764 | 3,849.7036 | **37.71** | 2.5260 | 4,144.6182 | **1,640.78** |
| `2026-09-01` | `September 2026` | 8,855.0497 | 240,683.80 | **27.18** | 104.1921 | 3,689.0786 | **35.41** | 2.5241 | 4,006.5864 | **1,587.30** |
| `2026-10-01` | `October 2026` | 10,086.9444 | 254,666.92 | **25.25** | 107.1210 | 4,019.5167 | **37.52** | 2.5229 | 4,228.7750 | **1,676.16** |

- **Metric & Unit:** Stock (`lakh devices/QRs`) vs Monthly Flow (`lakh txns`) yielding **macro contextual ratios** (`monthly transactions / installed unit stock`).
- **Supported Observation:** Between `Oct 2025` and `Oct 2026`, `UPI QR` deployment grew faster (`+40.60%` to `10,086.94` lakh) than UPI transaction volume (`+23.02%`), nudging `contextual_upi_txns_per_qr` from `28.85` to `25.25`. Conversely, `contextual_card_txns_per_pos` rose `+34.3%` (`27.93` -> `37.52`) because physical `PoS` terminal stock fell (`-12.97%` to `107.12` lakh) while card-at-PoS transactions increased (`+16.9%` to `4,019.52` lakh). Monthly `withdrawals per ATM` edged down `-10.3%` YoY (`1,867.71` -> `1,676.16`).
- **Business Interpretation:** Indicates denser PoS terminal consolidation around active merchants and moderating cash load per ATM, while QR expansion outpaced per-QR density as long-tail micro-merchants onboarded.
- **Data Limitation / Caution:** **Strictly contextual macro indicators — NOT direct hardware utilization or efficiency rates.** Headline UPI includes P2P transfers, P2M collect/intent, and Dynamic QRs that do not map `1:1` to static printed UPI QRs; likewise one merchant may hold multiple QRs or PoS terminals, and RBI does not publish monthly flow for `March 2026` alongside the `As on March 2026` stock snapshot.

---

### Q7.1 — Three-Way RBI / NPCI / Compiled CSV UPI Reconciliation (`FY 2025-26`)

- **Business Question:** How closely do NPCI monthly UPI statistics (`Apr 2025–Mar 2026`) reconcile against the compiled CSV and official RBI reports (`Sep 2025`, `Oct 2025`, and `FY 2025-26` aggregate)?
- **SQL Query Reference:** `Q7.1a` (`12` monthly rows) and `Q7.1b` (`1` cumulative summary row) in `sql/06_tier3_analysis.sql` (`v_upi_source_reconciliation`).
- **Actual Result (`12`-Month Comparison & Cumulative Reconciliation):**
  - **Monthly Volume Variance (`NPCI - CSV`, `lakh`):** Range **`-0.05` lakh** (`Jan 2026`: `217,034.40` vs `217,034.45`) to **`+0.04` lakh** (`Jun 2025`: `183,950.10` vs `183,950.06`); `0.00` diff in `May 2025` & `Aug 2025`. For RBI monthly overlaps: `-0.03` lakh in `Sep 2025` and `-0.01` lakh in `Oct 2025` (where CSV and RBI match identically to 2 decimal places: `196,334.33` and `207,009.21` lakh).
  - **Monthly Value Variance (`NPCI - CSV/RBI`, `INR crore`):** Range **`-0.04` Cr** (`Jan 2026`: `2,833,481.22` vs `2,833,481.26`) to **`+0.02` Cr** (`Sep 2025`, `Dec 2025`, `Mar 2026`); `0.00` diff in `Apr–Jun 2025`.
  - **Cumulative `FY 2025-26` Totals (`Q7.1b`):**
    - NPCI `12`-month sum: **`2,416,168.80` lakh** (`241,616.88` Mn) and **`₹31,423,249.71` Cr** (`value_currency_assumed = 1`).
    - Compiled CSV `12`-month sum: **`2,416,168.86` lakh** and **`₹31,423,249.74` Cr** (exact match with RBI published `FY 2025-26` row `B.2.6`).
    - Exact Net `FY 2025-26` Delta (`NPCI - CSV/RBI`): **`-0.06` lakh** (`-0.0000025%`) and **`-₹0.03` crore** (`-0.0000001%`).
- **Business Interpretation:** Confirms high institutional fidelity across NPCI, compiled CSV, and official RBI releases, validating that NPCI's unprinted monetary column is `INR crore` (`value_currency_assumed = 1`) and that sub-`0.1` lakh differences stem purely from NPCI publishing rounded `2`-decimal `million` volumes (`±0.005 Mn = ±0.05 lakh`).
- **Data Limitation / Caution:** Official RBI monthly columns overlap only `2` months (`Sep 2025`, `Oct 2025`) of the `12`-month NPCI window (`NULL` in the other `10` months). Overlapping sources are never summed together.

---

### Q7.2 — RBI September-to-October 2026 Release Revision Audit (`Parts I–V`)

- **Business Question:** Across all overlapping records between the September (`2026-09`) and October (`2026-10`) RBI releases, which exact figures were revised versus which represent newly published October periods?
- **SQL Query Reference:** `Q7.2a` (`3` changed records) and `Q7.2b` (`23` release-coverage matrix rows) in `sql/06_tier3_analysis.sql`.
- **Actual Result — `Q7.2a` (Changed Overlapping Records Across All `5` RBI Tables = Exactly `3` Rows):**

| `source_section` | `period_label` | `item_code` | `item_name` | `sep_vol` == `oct_vol` | `sep_val_exact` | `oct_val_exact` | Exact Decimal Delta (`₹ Cr`) |
|---|---|---|---|---|---|---|---:|
| `Part II - Channels` | `September 2026` | `1` | Mobile Payments | `203590.79072` *(unchanged)* | `3977993.5487567997` | `3978026.4068577` | **+32.8581009003** *(+32.858101)* |
| `Part II - Channels` | `September 2026` | `1.1` | Intra-bank | `10924.49154` *(unchanged)* | `744123.8748138` | `744124.997279` | **+1.1224652** *(+1.122465)* |
| `Part II - Channels` | `September 2026` | `1.2` | Inter-bank | `192666.29918` *(unchanged)* | `3233869.673943` | `3233901.4095787` | **+31.7356357** *(+31.735636)* |

- **Actual Result — `Q7.2b` (`23` Period/Part Buckets Separating Revisions vs New Periods):**
  - **Overlapping — Exact Match:** `FY 2025-26` (Parts I & II), `September 2026` (Parts I, III, IV), `As on March 2026` (Part III), and all `49` historical fraud months `2022-09`–`2026-09` (Part V).
  - **Overlapping — Revised:** `Part II` `September 2026` (`3` Mobile Payments value rows above; `12` remaining rows unchanged).
  - **Sep-Only (`Preserved in v_rbi_latest_*`):** `September 2025` (Parts I–III), `August 2026` (Parts I–IV).
  - **Oct-Only New Periods:** `October 2025` (Parts I–III), `October 2026` (Parts I–IV), and `2026-10-01` (Part V fraud).
- **Business Interpretation:** Proves why preserving both `report_release` values in base tables and serving `is_latest_release = 1` via `v_rbi_latest_*` views prevents both stale September figures (`-₹32.86` Cr) and accidental duplicate counting.
- **Data Limitation / Caution:** Both `'2026-09'` and `'2026-10'` remain flagged `is_provisional = 1`; later RBI releases could revise `October 2026` similarly.

---

### Q7.3 — Data Governance & Provenance Audit (`22` Audit Rules)

- **Business Question:** Where do `NULL`s, derived metrics, alias duplicates, subsets, subtotals, provisional rows, formula cells, and cleaning flags occur across the database?
- **SQL Query Reference:** `Q7.3` in `sql/06_tier3_analysis.sql` (`22` rows across all `7` base tables + `v_monthly_payments_extended`).
- **Actual Result Summary:**
  - **`csv_monthly_payments` (`4,617` rows):** `125` `volume_txns IS NULL` (`124` ECS + `1` Sep 2023 `ppi_all`), `122` `value_inr`/`value_paise IS NULL` (`ECS`), `1` `is_derived_value = 1` (`614,316,238`), `81` `is_alias_duplicate = 1` (`Micro-ATM AePS`), `81` `is_subset = 1` (`upi_ussd`), `1,539` `is_subtotal = 1` parent rows.
  - **`v_monthly_payments_extended` (`4,782` rows):** `162` `has_rbi_equivalent = 0` (`ecs_credit`/`ecs_debit` through `2026-07-01`; absent/`NULL` in `Aug–Oct 2026`), `84` `is_alias_duplicate = 1` rows across all `84` months, `165` `is_provisional = 1` RBI extension rows (`Aug–Oct 2026`).
  - **RBI Unified Tables:** `period_date IS NULL` on `80` Part I (`rbi_psi_payment_systems`) and `30` Part II (`rbi_psi_channels`) `FY 2025-26` rows; `26` `as_on_date` rows in Part III (`Mar 2026`); `0` missing cached formula results across all `200` formula-bearing row occurrences (`112` Part I, `40` Part II, `24` Part III, `24` Part IV); `2` `label_was_corrected = 1` rows (`Jauuary 2025` -> `January 2025` across Sep & Oct); `99` `is_provisional = 1` fraud rows (`50` served in `v_rbi_latest_frauds`).
  - **`npci_upi_monthly` (`12` rows):** `12` `value_currency_assumed = 1` rows and `3` `had_trailing_whitespace = 1` rows (`Apr–Jun 2025`, cleaned with raw provenance preserved).
- **Business Interpretation:** Provides a verified rulebook for Power BI DAX filter design (`is_subtotal = 0`, `is_subset = 0`, `is_alias_duplicate = 0`, `period_type = 'monthly'`, `is_latest_release = 1`) and full interview-ready auditability.
- **Data Limitation / Caution:** Zero missing values were coerced to zero; every exception flag remains queryable directly in SQL and Power BI.

---

## Validation & Phase 7 Completion Status

- **All `6` Tier 3 Questions Implemented & Verified:** `Q2.2`, `Q4.4`, `Q5.3`, `Q7.1`, `Q7.2`, `Q7.3`.
- **Unmodified Artifacts:** Tier 1 (`sql/04`, `reports/tier1_*`) and Tier 2 (`sql/05`, `reports/tier2_*`) scripts/reports, `bharat_digital_payments.db`, `docs/sql_analysis_plan.md`, all `12` prepared CSVs, `4` raw datasets, and Git state remain untouched.

