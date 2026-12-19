# Tier 2 SQL Business Analysis Report — Bharat Digital Payments Analytics (2019–2026)

**Project:** Bharat Digital Payments Analytics  
**Phase:** Phase 7 — Step 3: Tier 2 SQL Business Analysis  
**Database:** `data/database/bharat_digital_payments.db` (read-only execution)  
**SQL Script:** `sql/05_tier2_analysis.sql` (`11` SQL query blocks covering all `9` Tier 2 questions: `Q1.3`, `Q2.3`, `Q2.4`, `Q3.2`, `Q3.3`, `Q4.2`, `Q4.3`, `Q5.1`, `Q6.3`)  

---

## Executive Summary of Validation Outcomes

All `9` Tier 2 questions (`11` SQL query blocks) were executed read-only and independently verified:

| Check | Scope | Outcome | Measured Result |
|---|---|---|---|
| Query execution | `11` SQL blocks in `sql/05_tier2_analysis.sql` | **PASS** | `0` errors; row counts `[17, 8, 40, 84, 12, 56, 5, 80, 10, 6, 50]` |
| `Q2.3` accounting identity | `TOTAL_PAYMENTS` vs `RTGS + TOTAL_RETAIL` (`8` FYs) | **PASS** | `tp_minus_rtgs_retail_vol = 0.0`, `tp_minus_rtgs_retail_val = 0.0` across all `8` FYs; `CCIL (A.1)` isolated outside `TOTAL_PAYMENTS` |
| `Q4.2b` Sep 2023 PPI check | `ppi_all` base `NULL` vs leaf sum | **PASS** | `observed_volume_lakh IS NULL`, `derived_volume_txns = 614,316,238`, exact sum of `ppi_wallets + ppi_cards_pos + ppi_cards_other` = `614,316,238` |
| `Q4.3` Micro-ATM alias guard | Item `5` vs `5.1` (`is_alias_duplicate = 1`) across `84` months | **PASS** | `0` value mismatches across `84` months; `5.1` excluded from Cash Withdrawal totals |
| `Q5.1` Card & PPI subtotals | `1 == 1.1+1.2` and `2 == 2.1+2.2` across `6` snapshots | **PASS** | `diff1 = 0.000000`, `diff2 = 0.000000` on all `6` snapshots |
| `Q3.3` NPCI Decimal sum | `npci_upi_monthly` (`12` rows, `FY 2025-26`) | **PASS** | Exact totals: `241,616.88` Mn (`2,416,168.80` lakh) & `₹31,423,249.71` Cr (`value_currency_assumed = 1`) |
| `NULL` & source isolation | `ecs_credit`, `ecs_debit`, `FY 2025-26`, `v_rbi_latest_*` | **PASS** | `0` `NULL`s converted to `0`; `0` Tier 1/Tier 3 duplication or modification |

---

## Tier 2 Findings by Business Question

### Q1.3 — Cross-Domain Latest Scorecard (`October 2026`)

- **Business Question:** What are the latest official RBI indicators side by side as of `October 2026` across Payment Volume/Value, Infrastructure Stock, and Domestic Payment Fraud?
- **SQL Query Reference:** `Q1.3` in `sql/05_tier2_analysis.sql` (`17` rows across `v_rbi_latest_payment_systems`, `v_rbi_latest_infrastructure`, `v_rbi_latest_frauds`).
- **Actual Result (`October 2026`, `report_release = '2026-10'`, `is_provisional = 1`):**

| Domain | Indicator (`Code`) | Grain Type | Measure Value | Unit |
|---|---|---|---:|---|
| Payments Vol | Total Payments (`TOTAL_PAYMENTS`) | `monthly_flow` | 295,002.9173 | `lakh transactions` |
| Payments Vol | Total Digital Payments (`TOTAL_DIGITAL`) | `monthly_flow` | 294,547.9073 | `lakh transactions` |
| Payments Vol | Total Retail Payments (`TOTAL_RETAIL`) | `monthly_flow` | 294,651.0541 | `lakh transactions` |
| Payments Vol | UPI (`B.2.6`) | `monthly_flow` | 254,666.9200 | `lakh transactions` |
| Payments Val | Total Payments (`TOTAL_PAYMENTS`) | `monthly_flow` | 33,889,837.17 | `INR crore` |
| Payments Val | Total Digital Payments (`TOTAL_DIGITAL`) | `monthly_flow` | 33,241,845.27 | `INR crore` |
| Payments Val | Total Retail Payments (`TOTAL_RETAIL`) | `monthly_flow` | 10,435,997.89 | `INR crore` |
| Payments Val | UPI (`B.2.6`) | `monthly_flow` | 3,152,929.44 | `INR crore` |
| Infrastructure | Credit Cards (`1.1`) | `point_in_time_stock` | 1,267.1619 | `lakh devices / instruments` |
| Infrastructure | Debit Cards (`1.2`) | `point_in_time_stock` | 10,410.0653 | `lakh devices / instruments` |
| Infrastructure | ATMs and CRMs (`3`, subtotal) | `point_in_time_stock` | 2.5229 | `lakh devices / instruments` |
| Infrastructure | PoS Terminals (`5`) | `point_in_time_stock` | 107.1210 | `lakh devices / instruments` |
| Infrastructure | UPI QR (`7`) | `point_in_time_stock` | 10,086.9444 | `lakh devices / instruments` |
| Fraud | Reported Frauds Vol (`FRAUD_VOL`) | `monthly_flow` | 4.1300 | `lakh frauds` |
| Fraud | Reported Frauds Val (`FRAUD_VAL`) | `monthly_flow` | 599.25 | `INR crore` |
| Fraud Ratio | One-in-X Fraudulent (`ONE_IN_X`) | `monthly_ratio` | 72,693.13 | `transactions per 1 fraud` |
| Fraud Ratio | Fraud-to-Sales (`FTS_BPS`) | `monthly_ratio` | 0.175 | `basis points (1 bps = 0.01%)` |

- **Key Observation:** In `October 2026`, India processed `29.50` billion total payments worth `₹338.90` lakh crore on an acceptance base of `100.87` crore UPI QRs, `1.07` crore PoS terminals, and `1.04` billion debit / `12.67` crore credit cards, while reported frauds represented `1` in `72,693.13` transactions (`0.175 bps` of value).
- **Business Interpretation:** Consolidates flow, stock, and risk KPIs into a single executive snapshot while keeping grain differences explicit for Power BI Page 1 card formatting.
- **Data Limitation / Caution:** All `17` rows are provisional (`is_provisional = 1`); flows must never be summed with point-in-time stock counts.

---

### Q2.3 — Large-Value FMI (`CCIL` & `RTGS`) vs Retail Payments Volume/Value Split

- **Business Question:** Why do `RTGS` and `CCIL` dominate payment *value* while Retail Payments dominate *volume*, and how do they reconcile structurally with `TOTAL_PAYMENTS`?
- **SQL Query Reference:** `Q2.3` in `sql/05_tier2_analysis.sql` (`v_monthly_payments_extended`, `8` rows).
- **Actual Result (`FY 2019-20` – `FY 2026-27 YTD`):**

| `fiscal_year` | Months | `ccil_vol_lakh` | `rtgs_pct_of_tp_vol` | `retail_pct_of_tp_vol` | `ccil_val_crore` | `rtgs_pct_of_tp_val` | `retail_pct_of_tp_val` | `ccil_pct_of_combined_val` | `ccil_avg_ticket_crore` | `tp - (rtgs+retail)` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `FY 2019-20` *(5m)* | 5 | 14.5630 | 0.406% | 99.594% | 60,309,145.13 | 75.21% | 24.79% | 47.61% | ₹41.41 Cr | 0.0 / 0.0 |
| `FY 2020-21` | 12 | 27.9727 | 0.359% | 99.641% | 161,943,140.84 | 71.79% | 28.21% | 52.40% | ₹57.89 Cr | 0.0 / 0.0 |
| `FY 2021-22` | 12 | 33.0114 | 0.286% | 99.714% | 206,873,111.65 | 71.06% | 28.94% | 53.33% | ₹62.67 Cr | 0.0 / 0.0 |
| `FY 2022-23` | 12 | 41.4384 | 0.212% | 99.788% | 258,797,335.58 | 69.46% | 30.54% | 54.52% | ₹62.45 Cr | 0.0 / 0.0 |
| `FY 2023-24` | 12 | 43.0406 | 0.164% | 99.836% | 259,206,893.34 | 68.34% | 31.66% | 50.90% | ₹60.22 Cr | 0.0 / 0.0 |
| `FY 2024-25` | 12 | 47.3967 | 0.136% | 99.864% | 296,218,030.45 | 68.64% | 31.36% | 50.24% | ₹62.50 Cr | 0.0 / 0.0 |
| `FY 2025-26` | 12 | 56.8426 | 0.124% | 99.876% | 367,014,601.66 | 68.43% | 31.57% | 52.49% | ₹64.57 Cr | 0.0 / 0.0 |
| `FY 2026-27` *(7m)* | 7 | 35.7148 | 0.119% | 99.881% | 237,212,233.31 | 69.09% | 30.91% | 52.09% | ₹66.42 Cr | 0.0 / 0.0 |

- **Key Observation:** Residual checks prove `TOTAL_PAYMENTS = RTGS (B.1) + TOTAL_RETAIL (B.2..B.6)` with `0.0` discrepancy across all `8` years. Inside `TOTAL_PAYMENTS`, `RTGS` carries `68.43%` of value (`FY 2025-26`) on just `0.124%` of volume, while `Retail` carries `99.876%` of volume on `31.57%` of value. Separately, `CCIL (Section A.1)` clears `₹367.01` lakh crore (`52.49%` of combined `CCIL + TOTAL_PAYMENTS` clearing value) at an average trade size of **`₹64.57` crore** (`FY 2025-26`).
- **Business Interpretation:** Confirms RBI's official Section A (`CCIL` wholesale market clearing) vs Section B (`RTGS + Retail` = `TOTAL_PAYMENTS`) taxonomy—preventing a `>100%` share error if `CCIL` were mistakenly treated as a component of `TOTAL_PAYMENTS`.
- **Data Limitation / Caution:** Never include `CCIL` inside `TOTAL_PAYMENTS` percentages (`110.46%` ratio in `FY 2025-26` reflects separate Section A scope); `FY 2019-20` and `FY 2026-27` are partial fiscal years.

---

### Q2.4 — Paper Instrument Decline & Legacy ECS Phase-Out

- **Business Question:** How did Paper-based Instruments (`cts_cheques`, `paper_other`) and legacy ECS (`ecs_credit`, `ecs_debit`) change in volume, value, and retail share?
- **SQL Query Reference:** `Q2.4` in `sql/05_tier2_analysis.sql` (`40` rows across `5` metrics × `8` fiscal years).
- **Actual Result (Selected Key Series & Complete `NULL` Audit):**
  - `cts_cheques` tracks `100%` of `paper_instruments_all` from `FY 2021-22` onward (`paper_other` fell from `3.7586` lakh / `₹3,362.74` Cr in `5m FY 2019-20` and `1.1669` lakh / `₹1,248.67` Cr in `FY 2020-21` to `0.0` from `FY 2021-22` through `Oct 2026`).
  - `paper_instruments_all` retail share dropped monotonically in volume (`2.608%` in `5m FY 2019-20` -> `1.516%` in `FY 2020-21` -> `0.198%` in `FY 2025-26` -> **`0.159%`** in `7m FY 2026-27`) and in retail value (`19.32%` in `5m FY 2019-20` -> `13.56%` -> `6.82%` in `FY 2025-26` -> **`6.51%`** in `7m FY 2026-27`), though nominal cheque value stayed resilient around `₹71–72` lakh Cr annually (`₹7,147,568.04` Cr in `FY 2025-26`).
  - `ecs_credit`: observed `0.3637` lakh (`₹158.35` Cr) in `5m FY 2019-20`, `0.0` in `FY 2020-21`/`FY 2021-22`, `NULL` across all `12` months of `FY 2023-24` and `FY 2024-25` (`non_null_vol_months = 0`), `0.0` in the `1`–`3` non-null CSV observations in `FY 2022-23`/`FY 2025-26`/`FY 2026-27` (ending `2026-07-01`), and absent (`NULL`) in `Aug–Oct 2026` (`has_rbi_equivalent = 0`).
  - `ecs_debit`: `NULL` volume across `FY 2019-20`–`FY 2024-25` (`1` non-null `₹0.10` Cr value in `FY 2019-20`), `0.0` in `1`–`3` non-null cells in `FY 2025-26`–`Jul 2026`, absent (`NULL`) in `Aug–Oct 2026`.
- **Business Interpretation:** Non-CTS paper and legacy ECS rails were effectively sunset into CTS cheques and NACH/UPI, while CTS cheques survive for high-value commercial/B2B settlements (`₹1.28` lakh avg cheque in `FY 2025-26`, `6.82%` of retail value despite `<0.20%` volume).
- **Data Limitation / Caution:** Historical `NULL`s in ECS (`ecs_credit`, `ecs_debit`) represent unpublished/retired series and remain strictly `NULL` without zero-imputation (`has_rbi_equivalent = 0`).

---

### Q3.2 — USSD Feature-Phone UPI (`upi_ussd`, `is_subset = 1`) vs Total UPI

- **Business Question:** What share of UPI occurs over USSD (`*99#` feature phones), and how has it trended over `84` months?
- **SQL Query Reference:** `Q3.2` in `sql/05_tier2_analysis.sql` (`84` rows).
- **Actual Result (Milestone & Extreme Summary across `84` Months):**
  - `2019-11-01`: `0.7382` lakh txns, `₹12.9484` Cr (`₹1,754.00` avg ticket), **`0.00606%`** of UPI volume (`0.00684%` of value).
  - Share Peak (`2020-04-01`): `0.6981` lakh (`0.00698%` of UPI volume). Volume Peak (`2023-07-01`): **`2.7723` lakh**, `₹43.0495` Cr (`0.00278%` of UPI vol). Volume Trough (`2025-12-01`): `0.5247` lakh (`0.00024%` of UPI vol).
  - `2026-10-01` (`rbi_psi_official`, `is_provisional = 1`): **`1.3939` lakh** txns, **`₹13.2961` Cr** (`₹953.86` avg ticket), representing **`0.00055%`** of UPI volume and **`0.00042%`** of UPI value.
- **Business Interpretation:** USSD remains a negligible niche (`<0.001%` of UPI since `Jul 2024`), confirming India's UPI surge happened overwhelmingly via smartphone/app rails rather than `*99#` feature-phone fallback.
- **Data Limitation / Caution:** `ussd_is_subset = 1` (`B.2.6.1`) means it is already included inside headline `upi` (`B.2.6`) and must never be added on top of UPI.

---

### Q3.3 — NPCI Live Banks Onboarding vs UPI Scale (`FY 2025-26`)

- **Business Question:** How did banks live on UPI (`live_banks_count`) evolve across `FY 2025-26`, and how did monthly NPCI volume/value move alongside bank onboarding?
- **SQL Query Reference:** `Q3.3` in `sql/05_tier2_analysis.sql` (`npci_upi_monthly`, `12` rows).
- **Actual Result (`12` rows, `Apr 2025` – `Mar 2026`):**

| `report_month` | `live_banks_count` | `mom_banks_added` | `volume_mn` | `volume_lakh` | `value_crore` *(assumed INR)* | `avg_ticket_size_inr` | `mom_vol_pct` |
|---|---:|---:|---:|---:|---:|---:|---:|
| `2025-04-01` | 668 | NULL | 17,893.42 | 178,934.20 | 2,394,925.87 | 1,338.44 | NULL |
| `2025-05-01` | 673 | +5 | 18,677.46 | 186,774.60 | 2,514,297.01 | 1,346.17 | +4.38% |
| `2025-06-01` | 675 | +2 | 18,395.01 | 183,950.10 | 2,403,930.69 | 1,306.84 | -1.51% |
| `2025-07-01` | 684 | +9 | 19,467.95 | 194,679.50 | 2,508,498.09 | 1,288.53 | +5.83% |
| `2025-08-01` | 688 | +4 | 20,008.31 | 200,083.10 | 2,485,472.91 | 1,242.22 | +2.78% |
| `2025-09-01` | 686 | -2 | 19,633.43 | 196,334.30 | 2,489,736.54 | 1,268.11 | -1.87% |
| `2025-10-01` | 683 | -3 | 20,700.92 | 207,009.20 | 2,727,790.68 | 1,317.71 | +5.44% |
| `2025-11-01` | 684 | +1 | 20,466.98 | 204,669.80 | 2,631,632.63 | 1,285.79 | -1.13% |
| `2025-12-01` | 685 | +1 | 21,634.67 | 216,346.70 | 2,796,712.73 | 1,292.70 | +5.71% |
| `2026-01-01` | 691 | +6 | 21,703.44 | 217,034.40 | 2,833,481.22 | 1,305.54 | +0.32% |
| `2026-02-01` | 694 | +3 | 20,394.18 | 203,941.80 | 2,684,229.29 | 1,316.17 | -6.03% |
| `2026-03-01` | **705** | **+11** | **22,641.11** | **226,411.10** | **2,952,542.05** | 1,304.06 | +11.02% |

- **Key Observation:** Live banks expanded by `+37` net banks (`+5.54%`, `668` to `705`), crossing `700` in `March 2026`, while NPCI reported FY cumulative volume of `241,616.88` million (`2,416,168.80` lakh) and `₹31,423,249.71` Cr (matching RBI/CSV totals within `±0.06` lakh and `₹0.03` Cr).
- **Business Interpretation:** Network supply breadth exceeded `700` banks by FY-end, supporting sustained volume scaling (`17.89B` to `22.64B` monthly txns) without ticket-size inflation (`₹1,304`–`₹1,346`).
- **Data Limitation / Caution:** Strictly `12` months (`Apr 2025–Mar 2026`); `live_banks_count` reflects participating financial institutions (NOT unique users/customers), and `value_currency_assumed = 1` remains explicitly flagged.

---

### Q4.2 — Card Payments (`Credit` vs `Debit`, `PoS` vs `Online`) & Prepaid Instruments (`PPI`)

- **Business Question:** How has usage shifted between Credit Cards, Debit Cards (`PoS` vs `Online/Other`), and PPI Wallets vs PPI Cards, and how is `Sep 2023` `ppi_all` handled?
- **SQL Query Reference:** `Q4.2a` (`56` rows) and `Q4.2b` (`5` rows) in `sql/05_tier2_analysis.sql`.
- **Actual Result (Complete-FY Shifts & `Sep 2023` PPI Check):**
  - **Credit Cards (`FY 2020-21` -> `FY 2025-26`):** Total leaf volume climbed **3.41×** (`17,641.06` lakh -> `60,237.64` lakh) and value climbed **3.75×** (`₹630,413.65` Cr -> `₹2,362,470.95` Cr). Online/Other (`credit_card_other`) consistently captures **60.8%–64.4%** of Credit Card *value* (`62.54%` in `FY 2025-26`, avg ticket `₹4,911.02` vs `₹2,935.07` at PoS) despite roughly `50/50` volume (`50.06%` PoS / `49.94%` Other in `FY 2025-26`; `51.30%` Online in `7m FY 2026-27`).
  - **Debit Cards (`FY 2020-21` -> `FY 2025-26`):** Total leaf volume contracted **`-68.1%`** (`40,145.54` lakh in `FY 2020-21` -> `12,802.12` lakh in `FY 2025-26`, `7,018.03` lakh in `7m FY 2026-27`), and value fell from a `FY 2021-22` peak of `₹730,213.26` Cr down to `₹445,474.97` Cr in `FY 2025-26`. Debit usage consolidated at physical `PoS` (`75.00%` of vol and `65.89%` of value in `FY 2025-26`), while `debit_card_other` (online debit) dropped to `25.00%` of volume (`3,200.27` lakh).
  - **Credit vs Debit Crossover:** Credit card volume overtook Debit card volume starting `FY 2023-24` (`35,610.15` vs `22,859.94` lakh) and reached **`4.71×`** Debit card volume and **`5.30×`** Debit card value in `FY 2025-26` (widening to **`6.08×`** volume in `7m FY 2026-27`).
  - **PPI (`Wallets` vs `Cards`):** In `FY 2025-26`, `ppi_wallets` dominated PPI usage (`79.61%` of volume at `78,570.94` lakh, `77.86%` of value at `₹223,015.62` Cr, small avg ticket `₹283.84`), compared with `ppi_cards_pos` (`8.47%` vol) and `ppi_cards_other` (`11.93%` vol).
  - **`Q4.2b` (`2023-09-01` PPI Verification):** Base `ppi_all` preserves `volume_txns IS NULL` and `observed_volume_lakh IS NULL`, while `derived_volume_txns = 614,316,238` (`derived_volume_lakh = 6,143.16238`, `is_derived_value = 1`) equals `ppi_wallets` (`492,709,723`) + `ppi_cards_all` (`121,606,515`, split into `70,739,108` PoS + `50,867,407` Other).
- **Business Interpretation:** Debit cards faced severe substitution from UPI for low-ticket everyday & online spending, whereas Credit Cards thrived on high-ticket e-commerce/travel and PoS rewards.
- **Data Limitation / Caution:** `FY 2023-24` `ppi_all` sum must never mix `derived_volume_lakh` with observed base values without preserving `is_derived_value = 1`.

---

### Q4.3 — Digital Channels (`Mobile` vs `Internet`) & Cash Withdrawals

- **Business Question:** How do Mobile vs Internet channels compare, and how have Cash Withdrawals across ATMs, PoS, and Micro-ATMs trended without double-counting the AePS alias?
- **SQL Query Reference:** `Q4.3a` (`80` rows by FY) and `Q4.3b` (`10` rows for `Oct 2026`) in `sql/05_tier2_analysis.sql`.
- **Actual Result (`FY 2020-21` -> `FY 2025-26` & `Oct 2026` Alias Check):**
  - **Mobile vs Internet (`Part II`):** `mobile_payments_all` scaled **8.63×** in complete-FY volume (`258,033.70` lakh in `FY 2020-21` -> `2,226,710.88` lakh in `FY 2025-26`; `217,600.03` lakh in `Oct 2026`), led by inter-bank mobile (`94.48%` of mobile volume in `FY 2025-26`, avg ticket `₹1,789.11`). Meanwhile, `internet_payments_all` processed far fewer transactions (`44,541.07` lakh in `FY 2025-26`, just `2.0%` of mobile volume) yet cleared **3.49×** Mobile's value (`₹158,930,351.29` Cr vs `₹45,558,548.39` Cr; avg ticket **`₹356,817.56`** in `FY 2025-26` and `₹392,916.89` in `7m FY 2026-27`), reflecting corporate/wholesale netbanking.
  - **Cash Withdrawals (`is_alias_duplicate = 0`: `3 + 4 + 5`):** Total non-duplicated ATM withdrawals (`3`) peaked in `FY 2022-23` (`69,468.87` lakh, `₹3,305,008.35` Cr) before falling to `53,689.48` lakh (`₹2,873,736.90` Cr) in `FY 2025-26` (`81.57%` of cash withdrawal volume, avg ticket `₹5,352.51`). Micro-ATM BC withdrawals (`5`) held steady (`11,126`–`12,375` lakh/year; `12,126.36` lakh or `18.42%` share in `FY 2025-26`, `₹2,661.51` avg ticket), while Cash at PoS (`4`) nearly vanished (`394.77` lakh in `FY 2020-21` -> `1.69` lakh in `FY 2025-26`, `0.0956` lakh in `Oct 2026`).
  - **`Q4.3b` (`Oct 2026` Alias Proof):** Item `5` (`micro_atm_cash_withdrawals`, `is_subtotal = 1`, `is_alias_duplicate = 0`) and item `5.1` (`micro_atm_aeps_cash_withdrawals`, `is_subtotal = 0`, `is_alias_duplicate = 1`) both equal `990.8400` lakh / `₹24,383.47` Cr (`0` mismatches across all `84` months).
- **Business Interpretation:** Mobile apps carry massive retail velocity while browser netbanking anchors enterprise treasury; declining ATM volume since `FY 2022-23` aligns with cash displacement by UPI.
- **Data Limitation / Caution:** Part II Mobile/Internet flows overlap Part I systems (`UPI`, `NEFT`, `IMPS`) and must never be summed with Part I totals; always enforce `is_alias_duplicate = 0` on `5.1`.

---

### Q5.1 — Card & PPI Issuance Stock Footprint (`Sep 2025` – `Oct 2026`)

- **Business Question:** How has the outstanding stock of Credit Cards, Debit Cards, PPI Wallets, and PPI Cards changed across available RBI snapshots?
- **SQL Query Reference:** `Q5.1` in `sql/05_tier2_analysis.sql` (`v_rbi_latest_infrastructure`, `6` rows).
- **Actual Result (`6` rows, `lakh` instruments):**

| `item_code` | `item_name` | `is_subtotal` | `sep2025_lakh` | `oct2025_lakh` | `mar2026_lakh` | `aug2026_lakh` | `sep2026_lakh` | `oct2026_lakh` | `oct_yoy_change_lakh` | `oct_yoy_pct` |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `1` | Number of Cards | 1 | 11,383.1603 | 11,412.8379 | 11,632.0233 | 11,608.3240 | 11,650.1620 | 11,677.2273 | +264.3894 | +2.32% |
| `1.1` | Credit Cards | 0 | 1,135.0724 | 1,141.3356 | 1,186.3368 | 1,240.0384 | 1,253.1538 | 1,267.1619 | +125.8263 | **+11.02%** |
| `1.2` | Debit Cards | 0 | 10,248.0879 | 10,271.5022 | 10,445.6866 | 10,368.2856 | 10,397.0082 | 10,410.0653 | +138.5631 | +1.35% |
| `2` | Number of PPIs | 1 | 16,180.4031 | 17,710.9480 | 22,992.5437 | 23,320.3494 | 23,635.7067 | 25,257.2448 | +7,546.2968 | **+42.61%** |
| `2.1` | Wallets | 0 | 11,478.9538 | 12,993.6644 | 18,253.4147 | 18,389.2573 | 18,660.0266 | 20,112.8686 | +7,119.2042 | **+54.79%** |
| `2.2` | Cards | 0 | 4,701.4492 | 4,717.2836 | 4,739.1290 | 4,931.0921 | 4,975.6801 | 5,144.3762 | +427.0926 | +9.05% |

- **Key Observation:** Credit Cards (`+11.02%` YoY to `1,267.16` lakh) grew over `8×` faster than Debit Cards (`+1.35%` YoY to `10,410.07` lakh), while `PPI Wallets` surged `+54.79%` YoY (`+7,119.20` lakh) past `20,112.87` lakh (`2.01` billion wallets).
- **Business Interpretation:** Debit card issuance is near saturation (`~1.04 billion` cards), whereas Credit Cards and digital/PPI wallets continue expanding issued accounts (`1` Credit Card per `8.22` Debit Cards in `Oct 2026`, tightening from `1` per `9.00` in `Oct 2025`).
- **Data Limitation / Caution:** Issued card/wallet counts include inactive/dormant accounts and do not measure active monthly users; `item_code` `'1'` and `'2'` are subtotals (`diff = 0.0` verified).

---

### Q6.3 — Reported Frauds in Digital Payments Ecosystem Context (`Sep 2022` – `Oct 2026`)

- **Business Question:** Over the `50`-month fraud window (`Sep 2022` – `Oct 2026`), how did reported fraud growth compare against Digital Payments and UPI volume expansion?
- **SQL Query Reference:** `Q6.3` in `sql/05_tier2_analysis.sql` (`50` matched months).
- **Actual Result (Base-`100` Index `2022-09-01 = 100` & Value-Ratio Context):**

| `report_month` | `fraud_vol_lakh` | `fraud_val_crore` | `fraud_vol_index` | `fraud_val_index` | `digital_vol_index` | `upi_vol_index` | `rbi_fts_bps` | `fraud / digital_val (bps)` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `2022-09-01` *(base)* | 1.7149 | 249.42 | 100.00 | 100.00 | 100.00 | 100.00 | 0.127 | 0.133 |
| `2024-05-01` *(max bps)* | 2.8081 | 545.04 | 163.75 | 218.52 | 183.21 | 206.99 | **0.240** | 0.249 |
| `2025-03-01` *(min bps)* | 1.8417 | 290.91 | 107.39 | 116.63 | 234.56 | 269.90 | **0.094** | 0.097 |
| `2025-10-01` | 2.8114 | 407.44 | 163.94 | 163.35 | 261.63 | 305.29 | 0.146 | 0.150 |
| `2026-10-01` *(latest)* | **4.1300** | **599.25** | **240.83** | **240.25** | **318.70** | **375.57** | 0.175 | 0.180 |

- **Key Observation:** Between `September 2022` and `October 2026`, reported fraud volume (`2.41×`, index `240.83`) and value (`2.40×`, index `240.25`) grew **slower** than total digital payment volume (`3.19×`, index `318.70`) and UPI volume (`3.76×`, index `375.57`). Furthermore, RBI's official `fts_bps` (`0.175` bps) closely tracks our computed `fraud_value / total_digital_value` (`0.180` bps), staying slightly below by `0.003`–`0.010` bps because RBI's payment denominator also includes non-digital paper instruments.
- **Business Interpretation:** Placing fraud trends alongside underlying payment growth shows why normalized ratios matter: even at the `Oct 2026` reporting peak (`4.13` lakh frauds), ecosystem transaction volume grew substantially faster over the 4-year horizon (`3.19×` digital / `3.76×` UPI vs `2.41×` reported frauds).
- **Data Limitation / Caution:** Aggregate monthly fraud figures cannot attribute frauds to specific rails (`UPI` vs `Cards` vs `Internet`); correlation of aggregate indices does not establish causal attribution.

---

## Verification & Strict Isolation Confirmation

- **Tier 2 Only:** Strictly `Q1.3`, `Q2.3`, `Q2.4`, `Q3.2`, `Q3.3`, `Q4.2`, `Q4.3`, `Q5.1`, `Q6.3` executed (`0` Tier 3 queries run).
- **Unmodified Files:** Tier 1 SQL/report, `bharat_digital_payments.db`, `sql/01`–`03`, `src/`, `docs/`, all `12` prepared CSVs, `4` raw files, and Git staging remain unchanged.

