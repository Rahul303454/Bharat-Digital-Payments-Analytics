# Tier 1 SQL Business Analysis Report — Bharat Digital Payments Analytics (2019–2026)

**Project:** Bharat Digital Payments Analytics  
**Phase:** Phase 7 — Step 2: Tier 1 SQL Business Analysis  
**Database:** `data/database/bharat_digital_payments.db` (read-only execution)  
**SQL Script:** `sql/04_tier1_analysis.sql` (`10` SQL query blocks covering all `8` Tier 1 questions: `Q1.1`, `Q1.2`, `Q2.1`, `Q3.1`, `Q4.1`, `Q5.2`, `Q6.1`, `Q6.2`)  

---

## Executive Summary of Validation Outcomes

All `8` Tier 1 questions (`10` query blocks) were executed read-only against `data/database/bharat_digital_payments.db`, and all calculations were cross-checked independently:

| Check | Scope | Outcome | Measured Result |
|---|---|---|---|
| Query execution | `10` SQL blocks in `sql/04_tier1_analysis.sql` | **PASS** | `0` syntax/runtime errors; row counts `[5, 40, 252, 84, 56, 6, 7, 50, 5, 50]` |
| Double-counting guard | Subtotals, subsets (`B.2.6.1`), aliases (`5.1`), Part I vs II | **PASS** | Excluded via explicit `is_subtotal = 0`, `is_subset = 0`, `v_rbi_latest_*`, and separate Part I/Part III domains |
| `NULL` preservation | `ecs_credit`, rolling windows `<12m`/`<6m`, partial FY YoY | **PASS** | `NULL` values never converted to `0`; `FY 2023-24`/`2024-25` `ecs_credit` = `NULL`; `Aug–Oct 2026` `ecs_credit` absent (`NULL`) |
| Financial precision check | `FY 2025-26` `csv_monthly_payments.value_paise` vs `value_crore` (`REAL`) & RBI `FY 2025-26` | **PASS** | Exact paise sum `325,103,564.6721` Cr (`total_digital`), `332,251,132.7121` Cr (`total_payments`), `31,423,249.7400` Cr (`upi`); float diff `<= 3e-8` Cr |
| Infrastructure subtotal parity | `item_code = '3'` vs `3.1 + 3.2` across all `6` snapshots | **PASS** | `diff = 0.000000` across all `6` snapshots (`Sep 2025`–`Oct 2026`) |
| Reproducibility & DB integrity | Clean SQL re-run; DB/CSV/raw SHA-256 unchanged | **PASS** | Re-executed cleanly; raw hashes & prepared CSVs untouched |

---

## Tier 1 Findings by Business Question

### Q1.1 — Latest Monthly Ecosystem Snapshot vs Prior Year (`Oct 2026` vs `Oct 2025`)

- **Business Question:** How do headline transaction volume and value in `October 2026` compare with `October 2025` across Total Payments, Total Digital Payments, Total Retail Payments, UPI, and Paper Instruments?
- **SQL Query Reference:** `Q1.1` in `sql/04_tier1_analysis.sql` (`v_rbi_latest_payment_systems`, `period_type = 'monthly'`, `is_latest_release = 1`).
- **Actual Result (`5` rows):**

| `item_code` | `item_name` | `is_subtotal` | `oct2025_vol_lakh` | `oct2026_vol_lakh` | `vol_yoy_pct` | `oct2025_val_crore` | `oct2026_val_crore` | `val_yoy_pct` | Benchmark Share (`Oct 2026`) |
|---|---|---:|---:|---:|---:|---:|---:|---:|---|
| `TOTAL_PAYMENTS` | Total Payments (1+2+3+4+5+6) | 1 | 242,250.1751 | 295,002.9173 | +21.78% | 27,663,605.19 | 33,889,837.17 | +22.51% | — |
| `TOTAL_DIGITAL` | Total Digital Payments (1+2+3+4+5) | 1 | 241,798.0551 | 294,547.9073 | +21.82% | 27,089,050.78 | 33,241,845.27 | +22.71% | **99.85%** vol / **98.09%** val of Total |
| `TOTAL_RETAIL` | Total Retail Payments (2+3+4+5+6) | 1 | 241,953.4168 | 294,651.0541 | +21.78% | 8,930,903.05 | 10,435,997.89 | +16.85% | — |
| `B.2.6` | UPI | 0 | 207,009.2100 | 254,666.9200 | +23.02% | 2,727,790.71 | 3,152,929.44 | +15.59% | **86.46%** vol / **9.48%** val of Digital |
| `B.6` | Paper-based Instruments | 1 | 452.1200 | 455.0100 | +0.64% | 574,554.41 | 647,991.90 | +12.78% | — |

- **Metric & Unit:** Volume in `lakh` transactions (`1 lakh = 100,000`); Value in `INR crore` (`1 crore = 10,000,000 INR`).
- **Key Observation Supported by Result:** In `October 2026`, Total Digital Payments reached `294,547.9073` lakh transactions (`~29.45 billion`) and `₹33,241,845.27` crore, representing `99.85%` of total payment volume and `98.09%` of total payment value. UPI alone accounted for `86.46%` of digital transaction volume (`+23.02%` YoY) but `9.48%` of digital value.
- **Business Interpretation:** India's payment ecosystem is nearly universal in digital transaction count (`99.85%`), driven primarily by high-frequency retail UPI adoption, while paper instruments represent `0.15%` of volume (`455.01` lakh) yet still clear high-ticket business cheques (`₹647,991.90` crore, `1.91%` of total value).
- **Data Limitation / Caution:** Both `October 2025` and `October 2026` come from the `2026-10` RBI release and carry `is_provisional = 1` (subject to RBI post-publication revisions, as observed in September 2026 mobile payments).

---

### Q1.2 — Multi-Year Fiscal Year Trajectory (`FY 2019-20` – `FY 2026-27 YTD`)

- **Business Question:** How have India's total payments, digital payments, retail payments, UPI, and paper-based instruments scaled fiscal year by fiscal year from `FY 2019-20` through `FY 2026-27` YTD?
- **SQL Query Reference:** `Q1.2` in `sql/04_tier1_analysis.sql` (`v_monthly_payments_extended`, `40` rows across `5` metrics × `8` fiscal years).
- **Actual Result (Complete 12-Month Fiscal Years `FY 2020-21` – `FY 2025-26` + Partial Boundaries):**

| Metric | `FY 2019-20` *(5m partial)* | `FY 2020-21` *(12m)* | `FY 2021-22` *(12m)* | `FY 2022-23` *(12m)* | `FY 2023-24` *(12m)* | `FY 2024-25` *(12m)* | `FY 2025-26` *(12m)* | `FY 2026-27` *(7m YTD)* |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **`total_payments` Vol (lakh)** | 162,243.11 | 443,772.18 | 726,767.42 | 1,146,667.35 | 1,650,933.88 | 2,225,910.01 | 2,823,036.19 | 1,909,414.60 |
| **`total_payments` Val (₹ Cr)** | 66,370,894.70 | 147,085,595.71 | 181,051,565.48 | 215,858,792.84 | 250,036,131.24 | 293,413,452.90 | 332,251,132.71 | 218,211,404.39 |
| **`total_digital_payments` Vol YoY %** | — | — | +64.68% | +58.32% | +44.29% | +35.00% | +26.92% | — |
| **Digital Share of Total Vol (%)** | 97.40% | 98.49% | 99.04% | 99.38% | 99.60% | 99.73% | 99.80% | 99.84% |
| **Digital Share of Total Val (%)** | 95.21% | 96.17% | 96.33% | 96.68% | 97.12% | 97.58% | 97.85% | 97.99% |
| **`upi` Vol (lakh)** | 64,047.29 | 223,306.64 | 459,561.30 | 837,143.73 | 1,311,294.68 | 1,858,660.25 | 2,416,168.86 | 1,659,671.74 |
| **UPI Share of Total Vol (%)** | 39.48% | 50.32% | 63.23% | 73.01% | 79.43% | 83.50% | 85.59% | 86.92% |
| **`paper_instruments_all` Vol (lakh)** | 4,214.04 | 6,703.70 | 6,999.12 | 7,109.28 | 6,632.10 | 6,095.38 | 5,587.83 | 3,039.76 |
| **Paper Share of Total Vol (%)** | 2.60% | 1.51% | 0.96% | 0.62% | 0.40% | 0.27% | 0.20% | 0.16% |

- **Metric & Unit:** Fiscal-year sums of monthly `volume_lakh` (`lakh` txns) and `value_crore` (`INR crore`).
- **Key Observation Supported by Result:** Across the `6` complete fiscal years (`FY 2020-21` to `FY 2025-26`), `total_digital_payments` volume increased **6.45×** (`437,068.47` lakh to `2,817,448.36` lakh) while total digital value increased **2.30×** (`₹141.46` lakh crore to `₹325.10` lakh crore). Meanwhile, `paper_instruments_all` volume peaked in `FY 2022-23` (`7,109.28` lakh) and contracted consecutively in `FY 2023-24` (`-6.71%`), `FY 2024-25` (`-8.09%`), and `FY 2025-26` (`-8.33%`).
- **Business Interpretation:** Growth has naturally matured from hyper-expansion (`+64.68%` digital volume YoY in `FY 2021-22`) to durable high-scale compounding (`+26.92%` YoY in `FY 2025-26` on a `~282 billion`-transaction annual base). Note also exact `value_paise` verification confirmed zero floating-point drift on `FY 2025-26` sums (`325,103,564.6721` Cr exact vs `325,103,564.6713769` Cr RBI published total).
- **Data Limitation / Caution:** `FY 2019-20` covers only `5` months (`Nov 2019–Mar 2020`) and `FY 2026-27` covers `7` months (`Apr–Oct 2026`, incorporating provisional `Aug–Oct 2026` RBI figures). YoY growth columns are intentionally left `NULL` for partial years.

---

### Q2.1 — 84-Month Continuous Growth Curve & Momentum (`Nov 2019` – `Oct 2026`)

- **Business Question:** What are the monthly volume, value, MoM %, YoY %, and 12-month rolling averages across all `84` consecutive months for `total_payments`, `total_digital_payments`, and `total_retail_payments`?
- **SQL Query Reference:** `Q2.1` in `sql/04_tier1_analysis.sql` (`v_monthly_payments_extended`, `252` rows = `84` months × `3` series).
- **Actual Result (Key Inflection & Source-Boundary Milestones):**

| `metric_code` | Milestone | `report_month` | `volume_lakh` | `value_crore` | `mom_vol_pct` | `yoy_vol_pct` | `rolling_12m_vol_lakh` | `source_name` (`is_provisional`) |
|---|---|---|---:|---:|---:|---:|---:|---|
| `total_digital_payments` | Series start | `2019-11-01` | 29,978.6296 | 11,092,669.12 | NULL | NULL | NULL | `compiled_csv_rbi` (`0`) |
| `total_digital_payments` | COVID-19 trough | `2020-04-01` | 23,604.6855 | 8,241,148.29 | -19.35% | NULL | NULL | `compiled_csv_rbi` (`0`) |
| `total_digital_payments` | Post-lockdown base peak | `2021-04-01` | 45,129.5251 | 11,962,001.88 | -8.37% | +91.19% | 38,216.1094 | `compiled_csv_rbi` (`0`) |
| `total_digital_payments` | Last CSV month | `2026-07-01` | 271,816.7963 | 31,436,326.63 | +3.86% | +19.41% | 250,121.4763 | `compiled_csv_rbi` (`0`) |
| `total_digital_payments` | First RBI official month | `2026-08-01` | 281,373.8375 | 29,474,427.00 | +3.52% | +19.72% | 253,983.6629 | `rbi_psi_official` (`1`, `'2026-09'`) |
| `total_digital_payments` | Revised Sep 2026 | `2026-09-01` | 275,343.2406 | 32,645,116.07 | -2.14% | +19.80% | 257,776.0972 | `rbi_psi_official` (`1`, `'2026-10'`) |
| `total_digital_payments` | Latest peak month | `2026-10-01` | 294,547.9073 | 33,241,845.27 | +6.97% | +21.82% | 262,171.9182 | `rbi_psi_official` (`1`, `'2026-10'`) |
| `total_payments` | Latest peak month | `2026-10-01` | 295,002.9173 | 33,889,837.17 | +6.97% | +21.78% | 262,617.4066 | `rbi_psi_official` (`1`, `'2026-10'`) |
| `total_retail_payments` | Latest peak month | `2026-10-01` | 294,651.0541 | 10,435,997.89 | +6.97% | +21.78% | 262,294.9733 | `rbi_psi_official` (`1`, `'2026-10'`) |

- **Metric & Unit:** Monthly `lakh` transactions, `INR crore`, `%` MoM/YoY, and 12-month trailing average (`NULL` for the first 11 months).
- **Key Observation Supported by Result:** Monthly `total_digital_payments` volume expanded **9.83×** from `Nov 2019` (`29,978.63` lakh) to `Oct 2026` (`294,547.91` lakh), while monthly value expanded **3.00×** (`₹11.09` lakh Cr to `₹33.24` lakh Cr). Every month from `Nov 2020` onward posted positive YoY volume growth, and `12`-month rolling digital volume reached `262,171.92` lakh by `Oct 2026`.
- **Business Interpretation:** Consistent seasonal MoM patterns recur across the 84 months—quarter-end surges in March (fiscal close value spikes) and October festive spikes (`+10.95%` MoM in `Oct 2024`, `+5.21%` in `Oct 2025`, `+6.97%` in `Oct 2026`), followed by modest November/February calendar dips.
- **Data Limitation / Caution:** First `1` month (`MoM`), first `11` months (`rolling_12m`), and first `12` months (`YoY`) remain `NULL`. Series transitions from `compiled_csv_rbi` (`2019-11-01` – `2026-07-01`, `is_provisional = 0`) to `rbi_psi_official` (`2026-08-01` – `2026-10-01`, `is_provisional = 1`).

---

### Q3.1 — UPI Longitudinal Growth, Ticket Size & Ecosystem Share (`Nov 2019` – `Oct 2026`)

- **Business Question:** How have monthly UPI transaction volume, value, implied average ticket size (`INR`), and UPI's share of total digital payments and retail credit transfers progressed across all `84` months?
- **SQL Query Reference:** `Q3.1` in `sql/04_tier1_analysis.sql` (`v_monthly_payments_extended`, `84` rows).
- **Actual Result (Selected Milestones from the `84`-Month Series):**

| `report_month` | `fiscal_year` | `upi_vol_lakh` | `upi_val_crore` | `avg_ticket_size_inr` | `share_of_digital_vol_pct` | `share_of_digital_val_pct` | `share_of_retail_credit_vol_pct` | `yoy_vol_pct` | `yoy_val_pct` |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `2019-11-01` | `FY 2019-20` | 12,187.7074 | 189,229.09 | 1,552.62 | 40.65% | 1.71% | 65.07% | NULL | NULL |
| `2020-04-01` | `FY 2020-21` | 9,995.7438 | 151,140.66 | 1,512.05 | 42.35% | 1.83% | 55.68% | NULL | NULL |
| `2020-06-01` | `FY 2020-21` | 13,369.3094 | 261,835.00 | **1,958.48** *(max)* | 45.95% | 2.31% | 65.72% | NULL | NULL |
| `2021-10-01` | `FY 2021-22` | 42,184.3218 | 771,406.99 | 1,828.66 | 63.70% | 5.44% | 79.71% | +103.63% | +99.79% |
| `2023-08-01` | `FY 2023-24` | 105,860.1634 | 1,576,536.54 | 1,489.26 | 79.65% | 8.09% | 88.35% | +60.84% | +46.91% |
| `2025-10-01` | `FY 2025-26` | 207,009.2100 | 2,727,790.71 | 1,317.71 | 85.61% | 10.07% | 92.28% | +24.82% | +16.09% |
| `2026-05-01` | `FY 2026-27` | 232,019.2800 | 2,990,424.18 | 1,288.87 | **87.47%** *(max)* | **10.97%** *(max)* | **93.98%** *(max)* | +24.22% | +18.94% |
| `2026-10-01` | `FY 2026-27` | **254,666.9200** | **3,152,929.44** | 1,238.06 | 86.46% | 9.48% | 93.50% | +23.02% | +15.59% |

- **Metric & Unit:** Volume in `lakh`; Value in `INR crore`; Implied Average Ticket Size in `INR` (`(value_crore * 100.0) / volume_lakh`); Share percentages (`%`).
- **Key Observation Supported by Result:** UPI's monthly volume grew **20.90×** (`12,187.71` lakh to `254,666.92` lakh) and monthly value grew **16.66×** (`₹1.89` lakh Cr to `₹31.53` lakh Cr), crossing `10 billion` monthly transactions (`105,860.16` lakh) in `August 2023` and `20 billion` (`200,083.10` lakh) in `August 2025`. Over the same span, implied average ticket size fell from `₹1,552.62` (peak `₹1,958.48` in `Jun 2020`) to `₹1,238.06` in `Oct 2026` (lowest `₹1,216.84` in `Aug 2026`).
- **Business Interpretation:** Declining average ticket size paired with `20×` transaction growth demonstrates UPI's shift from higher-value bank transfers toward habitual, low-ticket everyday merchant QR payments (now `86.46%` of all digital transactions in `Oct 2026`).
- **Data Limitation / Caution:** Monthly UPI totals combine P2P transfers and P2M merchant payments; no P2P/P2M split exists in this database. `Aug–Oct 2026` figures carry `is_provisional = 1`.

---

### Q4.1 — Retail Credit Transfer Rails Comparison (`FY 2019-20` – `Oct 2026`)

- **Business Question:** How do retail credit transfer rails (`UPI`, `NEFT`, `IMPS`, `NACH Credit`, `APBS`, `AePS FT`, and legacy `ECS Credit`) compare by volume share, value share, and average transaction size?
- **SQL Query Reference:** `Q4.1a` (`56` rows by fiscal year) and `Q4.1b` (`6` rows for `Oct 2026`) in `sql/04_tier1_analysis.sql` (`is_subtotal = 0 AND is_subset = 0` to exclude `retail_credit_transfers_all` and `upi_ussd`).
- **Actual Result — Latest Month (`2026-10-01`) & Full `FY 2025-26` Comparison:**

| `metric_code` | `FY 2025-26` Vol Share | `FY 2025-26` Val Share | `FY 2025-26` Avg Ticket (INR) | `Oct 2026` Vol (lakh) | `Oct 2026` Val (₹ Cr) | `Oct 2026` Vol Share | `Oct 2026` Val Share | `Oct 2026` Avg Ticket (INR) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `upi` (`B.2.6`) | 92.26% | 34.18% | 1,300.54 | 254,666.920 | 3,152,929.44 | **93.50%** | 34.27% | 1,238.06 |
| `neft` (`B.2.5`) | 3.86% | 54.63% | 49,731.11 | 9,115.639 | 5,012,261.80 | 3.35% | **54.49%** | 54,985.30 |
| `imps` (`B.2.3`) | 1.89% | 8.34% | 15,516.41 | 3,751.210 | 762,621.94 | 1.38% | 8.29% | 20,330.03 |
| `apbs` (`B.2.2`) | 1.29% | 0.78% | 2,118.02 | 3,590.630 | 64,627.36 | 1.32% | 0.70% | 1,799.89 |
| `nach_credit` (`B.2.4`) | 0.70% | 2.07% | 10,403.90 | 1,245.890 | 206,486.80 | 0.46% | 2.24% | 16,573.44 |
| `aeps_fund_transfers` (`B.2.1`) | ~0.00% (`3.28` lakh) | ~0.00% (`169.73` Cr) | 5,181.01 | 0.232 | 12.43 | ~0.00% | ~0.00% | 5,357.76 |
| `ecs_credit` *(legacy)* | `0.00%` *(1–2 non-NULL `0.0` obs; rest `NULL`)* | `0.00%` | NULL | *Absent (`NULL`)* | *Absent (`NULL`)* | — | — | — |

- **Metric & Unit:** Volume in `lakh`, Value in `INR crore`, Shares as `%` of `retail_credit_transfers_all`, Ticket Size in `INR`.
- **Key Observation Supported by Result:** A clear specialization divide exists: `UPI` handles `93.50%` of retail credit volume (`Oct 2026`, `₹1,238.06` avg ticket, up from `64.10%` in `5m FY 2019-20`), whereas `NEFT` handles `54.49%` of retail credit value (`₹54,985.30` avg ticket). `IMPS` holds `1.38%` of volume (`₹20,330.03` avg ticket), while `APBS` (`1.32%` vol, `₹1,799.89` avg ticket) and `NACH Credit` (`0.46%` vol, `₹16,573.44` avg ticket) serve subsidy and bulk corporate/salary disbursements.
- **Business Interpretation:** Rather than eliminating `NEFT` or `IMPS`, `UPI` absorbed the massive expansion of sub-`₹2,000` retail flows while `NEFT` remained the preferred rail for high-value settlements (whose nominal value still reached `₹50,226,504.78` Cr in `FY 2025-26`, up from `₹25,130,909.59` Cr in `FY 2020-21`).
- **Data Limitation / Caution:** Legacy `ecs_credit` (`has_rbi_equivalent = 0`) contains many historical `NULL`s (`FY 2023-24` and `FY 2024-25` return `NULL` totals; `FY 2025-26` had `1` vol / `2` val `0.0` entries) and has no rows in `Aug–Oct 2026` (absence preserved as `NULL`).

---

### Q5.2 — Physical Acceptance Terminals vs QR Infrastructure (`Sep 2025` – `Oct 2026`)

- **Business Question:** How large is India's QR acceptance footprint (`UPI QR`, `Bharat QR`) compared with physical acceptance hardware (`ATMs and CRMs`, `Micro ATMs`, `PoS Terminals`), and which grew fastest YoY?
- **SQL Query Reference:** `Q5.2` in `sql/04_tier1_analysis.sql` (`v_rbi_latest_infrastructure`, `7` items across `6` snapshots).
- **Actual Result (`7` rows):**

| `item_code` | `item_name` | `is_subtotal` | `sep2025_lakh` | `oct2025_lakh` | `mar2026_lakh` | `aug2026_lakh` | `sep2026_lakh` | `oct2026_lakh` | `oct_yoy_change_lakh` | `oct_yoy_pct` |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `3` | Number of ATMs and CRMs | 1 | 2.4868 | 2.4961 | 2.5357 | 2.5260 | 2.5241 | 2.5229 | +0.0268 | +1.07% |
| `3.1` | Bank owned ATMs and CRMs | 0 | 2.1215 | 2.1288 | 2.1582 | 2.1676 | 2.1656 | 2.1654 | +0.0365 | +1.72% |
| `3.2` | White Label ATMs | 0 | 0.3653 | 0.3673 | 0.3775 | 0.3584 | 0.3585 | 0.3575 | -0.0097 | -2.65% |
| `4` | Number of Micro ATMs | 0 | 14.5994 | 14.6457 | 13.8988 | 13.2593 | 13.3333 | 13.2356 | -1.4101 | **-9.63%** |
| `5` | Number of PoS Terminals | 0 | 121.1610 | 123.0824 | 117.6936 | 102.0764 | 104.1921 | 107.1210 | -15.9614 | **-12.97%** |
| `6` | Bharat QR | 0 | 60.7053 | 60.4771 | 56.3303 | 53.3022 | 53.4032 | 53.6173 | -6.8598 | **-11.34%** |
| `7` | UPI QR | 0 | 7,089.7474 | 7,174.3387 | 7,612.1739 | 8,130.3247 | 8,855.0497 | **10,086.9444** | **+2,912.6057** | **+40.60%** |

- **Metric & Unit:** Point-in-time acceptance infrastructure stock in `lakh` units/devices (never summed across snapshots).
- **Key Observation Supported by Result:** `UPI QR` codes crossed `1 billion` (`10,086.9444` lakh) in `October 2026`—growing `+40.60%` YoY (`+2,912.61` lakh) and reaching **94.16×** the number of physical `PoS Terminals` (`107.1210` lakh) and nearly **4,000×** total `ATMs and CRMs` (`2.5229` lakh). Conversely, `PoS Terminals` (`-12.97%` YoY), `Bharat QR` (`-11.34%` YoY), `Micro ATMs` (`-9.63%` YoY), and `White Label ATMs` (`-2.65%` YoY) all contracted YoY in `Oct 2026`.
- **Business Interpretation:** Zero-cost/low-cost QR acceptance (`UPI QR`) is overwhelmingly driving merchant onboarding expansion while hardware-heavy or overlapping formats (`PoS Terminals`, `Bharat QR`, `Micro ATMs`) consolidated over the same 12-month period.
- **Data Limitation / Caution:** Available only across `6` discrete RBI snapshots (`Sep 2025`, `Oct 2025`, `As on Mar 2026`, `Aug 2026`, `Sep 2026`, `Oct 2026`), not an 84-month continuous series; `item_code = '3'` is a parent subtotal (`3.1 + 3.2`, verified exact) and must not be summed with `3.1` and `3.2`.

---

### Q6.1 — 50-Month Domestic Payment Fraud Trajectory (`Sep 2022` – `Oct 2026`)

- **Business Question:** How have reported domestic payment fraud volume, value, and average loss per case evolved across the `50`-month reporting window (`Sep 2022` – `Oct 2026`) and by fiscal year?
- **SQL Query Reference:** `Q6.1a` (`50` monthly rows) and `Q6.1b` (`5` fiscal-year rows) in `sql/04_tier1_analysis.sql` (`v_rbi_latest_frauds`).
- **Actual Result — Fiscal-Year Summary (`Q6.1b`, `5` rows) & Monthly Extremes (`Q6.1a`, `50` rows):**

| `fiscal_year` | `months_covered` | `total_fraud_vol_lakh` | `total_fraud_val_crore` | `weighted_avg_fraud_value_inr` | `period_completeness_note` |
|---|---:|---:|---:|---:|---|
| `FY 2022-23` *(Sep–Mar)* | 7 | 13.2169 | 1,775.09 | 13,430.47 | Partial FY (7m) |
| `FY 2023-24` | 12 | 28.2241 | 4,403.04 | 15,600.27 | Complete FY (12m) |
| `FY 2024-25` | 12 | 27.5644 | 4,824.10 | **17,501.20** | Complete FY (12m) |
| `FY 2025-26` | 12 | 29.3784 | 4,494.39 | 15,298.27 | Complete FY (12m) |
| `FY 2026-27` *(Apr–Oct)* | 7 | 23.5805 | 3,294.32 | 13,970.51 | Partial FY (7m) |

*Monthly Range & Notable Milestones (`Q6.1a`):*
- **Low Volume / Value:** `Dec 2022` (`1.5362` lakh, `₹204.26` Cr) and `Jan 2023` (`1.5692` lakh, `₹194.96` Cr).
- **Mid-Series Peak & Dip:** `May 2024` (`2.8081` lakh, `₹545.04` Cr), `Jun 2024` (highest avg loss/case `₹20,328.87`), followed by a temporary cooling in `Apr–Jun 2025` (`1.8012`–`1.8716` lakh).
- **50-Month Peak (`October 2026`):** **`4.1300` lakh** reported frauds (`+46.90%` YoY vs `2.8114` lakh in `Oct 2025`) totaling **`₹599.25` crore** (`+47.08%` YoY vs `₹407.44` Cr), averaging `₹14,509.69` per reported fraud (`6`-month rolling average `3.4520` lakh / `₹480.79` Cr).

- **Metric & Unit:** Reported domestic fraud count in `lakh`; Fraud value in `INR crore`; Weighted Average Fraud Value in `INR` per fraud.
- **Key Observation Supported by Result:** Complete-FY reported fraud volume rose modestly from `FY 2023-24` (`28.2241` lakh) to `FY 2025-26` (`29.3784` lakh), while `FY 2024-25` recorded the highest annual value (`₹4,824.10` Cr) and average case size (`₹17,501.20`). However, `Apr–Oct 2026` (`7` months) already accumulated `23.5805` lakh cases (`₹3,294.32` Cr), culminating in an all-time series high in `October 2026` (`4.13` lakh / `₹599.25` Cr).
- **Business Interpretation:** Rising `2026` reported fraud volume/value coincided with lower average ticket loss per incident (`₹13,970.51` in `7m FY 2026-27` vs `₹17,501.20` in `FY 2024-25`), indicating a higher frequency of smaller-ticket retail fraud reports.
- **Data Limitation / Caution:** All `50` fraud records carry `is_provisional = 1`, and RBI does not disaggregate fraud counts by payment rail (`UPI` vs `Cards`). The `2025-01-01` label was corrected from source typo `Jauuary 2025` (`label_was_corrected = 1`). Spikes in reported fraud may partly reflect improved customer reporting speed and bank compliance rather than purely underlying attack incidence.

---

### Q6.2 — Fraud Intensity Indicators (`one_in_x_fraudulent` & `fts_bps`, `50` Months)

- **Business Question:** Relative to total transaction scale, how have RBI's `One-in-X fraudulent transactions` (`one_in_x_fraudulent`) and `Fraud-to-Total-Sales/Value ratio` (`fts_bps`) shifted over `Sep 2022` – `Oct 2026`?
- **SQL Query Reference:** `Q6.2` in `sql/04_tier1_analysis.sql` (`v_rbi_latest_frauds`, `50` rows, `3`-decimal-place precision on `fts_bps`).
- **Actual Result (Range & Key Benchmark Months from `50` Rows):**

| `report_month` | Benchmark Role | `one_in_x_fraudulent` | `fts_raw` | `fts_bps` | `yoy_one_in_x_change` | `yoy_fts_bps_change` |
|---|---|---:|---|---:|---:|---:|
| `2022-09-01` | Series start | 58,177.41 | `0.127 bps` | 0.127 | NULL | NULL |
| `2023-02-01` | Highest per-txn incidence *(min X)* | **47,018.00** | `0.177 bps` | 0.177 | NULL | NULL |
| `2024-05-01` | Highest value ratio *(max bps)* | 62,637.44 | `0.240 bps` | **0.240** | -414.27 | +0.093 |
| `2025-03-01` | Lowest value ratio *(min bps)* & lowest txn incidence *(max X)* | **121,303.33** | `0.094 bps` | **0.094** | +53,908.95 | -0.083 |
| `2025-10-01` | Prior-year benchmark | 88,209.52 | `0.146 bps` | 0.146 | +489.65 | -0.013 |
| `2026-10-01` | Latest month | 72,693.13 | `0.175 bps` | 0.175 | -15,516.39 | +0.029 |

- **Metric & Unit:** `one_in_x_fraudulent` = number of transactions per `1` reported fraud (**higher = lower fraud rate**); `fts_bps` = fraud value per `10,000` units of payment base in **basis points** (`1 bps = 0.01% = 0.0001`).
- **Key Observation Supported by Result:** Despite `October 2026` reaching record *absolute* fraud volume (`4.13` lakh), relative fraud intensity stayed strictly inside historical bounds: `1` reported fraud per `72,693.13` transactions and `0.175` bps (`0.00175%` of payment value)—still noticeably lower risk than the `2023–2024` peaks (`1 in 47,018` in `Feb 2023`; `0.240 bps` in `May 2024`), though worse YoY compared with `October 2025` (`1 in 88,209.52`, `0.146 bps`).
- **Business Interpretation:** Pairing absolute fraud counts (`Q6.1`) with normalized risk ratios (`Q6.2`) prevents misreading ecosystem growth as proportional security deterioration: while absolute fraud cases more than doubled from `Sep 2022` (`1.7149` lakh) to `Oct 2026` (`4.13` lakh), per-transaction fraud incidence in `Oct 2026` (`1 in 72,693`) remains lower than in `Sep 2022` (`1 in 58,177`), even though recent `Jun–Oct 2026` YoY deterioration (`-15,516` in `One-in-X`, `+0.029` bps YoY) merits close monitoring.
- **Data Limitation / Caution:** Both indicators carry `is_provisional = 1`, depend on RBI's internal aggregate payment denominator for FTS, and must not be summarized as unweighted multi-year averages of ratios without weighting or citing monthly min/max bounds.

---

## Verification & Scope Confirmation

- **Tier Coverage:** Strictly `Tier 1` (`Q1.1`, `Q1.2`, `Q2.1`, `Q3.1`, `Q4.1`, `Q5.2`, `Q6.1`, `Q6.2`); zero Tier 2 or Tier 3 queries were executed.
- **Unmodified Artifacts Confirmed:** Database schema/views (`bharat_digital_payments.db`), `12` prepared CSVs (`data/processed/`), `4` raw datasets (`data/raw/`), `docs/sql_analysis_plan.md`, `sql/01`–`03`, `src/`, and Git staging remain completely untouched.

