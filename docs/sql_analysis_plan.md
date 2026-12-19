# SQL Business Analysis Plan — Bharat Digital Payments Analytics (2019–2026)

**Project:** Bharat Digital Payments Analytics  
**Phase:** Phase 7 — Step 1: SQL Business Analysis Planning (**Planning Only — No Analytical Queries Executed Yet**)  
**Target Database:** `data/database/bharat_digital_payments.db`  
**Audience:** Beginner-friendly B.Tech CSE Data Analytics Portfolio & Future Power BI Dashboard Blueprint  

---

## 1. Database Coverage & Global Analytical Guardrails

All business questions below are strictly grounded in the live SQLite schema (`7` base tables, `7` views):

- **Longitudinal Monthly Series (`84` months, `2019-11-01` – `2026-10-01`):** `v_monthly_payments_extended` (`4,782` rows), combining `csv_monthly_payments` (`2019-11-01` – `2026-07-01`, `57` metrics) with official RBI monthly tables (`2026-08-01` from `'2026-09'`; `2026-09-01` – `2026-10-01` from `'2026-10'`, `55` mapped metrics).
- **Latest-Release Official RBI Views:** `v_rbi_latest_payment_systems` (`240` rows), `v_rbi_latest_channels` (`90` rows), `v_rbi_latest_infrastructure` (`78` rows), `v_rbi_latest_international` (`45` rows), and `v_rbi_latest_frauds` (`50` rows covering `2022-09-01` – `2026-10-01`).
- **NPCI & Reconciliation:** `npci_upi_monthly` (`12` rows, `2025-04-01` – `2026-03-01`) and `v_upi_source_reconciliation` (`12` rows).

### Mandatory SQL Rules to Prevent Distortion
1. **No Subtotal + Leaf Double-Counting:** Never sum `is_subtotal = 1` rows with `is_subtotal = 0` child rows. Query either pre-aggregated RBI/CSV totals (`total_payments`, `total_digital_payments`, `total_retail_payments`) or filter `is_subtotal = 0` within a single domain.
2. **Never Mix Part I and Part II Hierarchies:** `Part I` (`rbi_psi_payment_systems`) classifies transactions by *settlement/payment system* (RTGS, CCIL, UPI, Cards, PPI, Paper), whereas `Part II` (`rbi_psi_channels`) re-slices channels (`Mobile`, `Internet`) and cash withdrawals (`ATM`, `PoS`, `Micro ATM`). They overlap conceptually and must never be added together.
3. **Exclude Subsets & Aliases in Sums:** Filter `is_subset = 0` (excludes `upi_ussd` / `B.2.6.1`, already counted inside `upi` / `B.2.6`) and `is_alias_duplicate = 0` (excludes `micro_atm_aeps_cash_withdrawals` / Part II `5.1`, which duplicates `micro_atm_cash_withdrawals` / `5` across all `84` months).
4. **Separate `period_type` Grains:** Never sum `period_type = 'fiscal_year'` (`FY 2025-26`, `period_date IS NULL`) with `period_type = 'monthly'`, and never sum point-in-time `v_rbi_latest_infrastructure` snapshots (`period_type = 'as_on_date'` / `'monthly'` stock counts) across months.
5. **Preserve `NULL`s & Units:** Never coerce `NULL` to `0` (`ecs_credit`/`ecs_debit` post-July 2026 absence, `2023-09-01` `ppi_all` base `volume_lakh = NULL` with separate `derived_volume_lakh`). Explicitly keep `volume_lakh`, `value_crore`, `value_paise`, `infra_count_lakh`, `fraud_volume_lakh`, `fts_bps`, and `one_in_x_fraudulent` distinct, and flag `is_provisional = 1` and NPCI `value_currency_assumed = 1`.

---

## 2. Power BI Dashboard Page Mapping

| Analysis Area | Questions | Planned Power BI Page |
|---|---|---|
| Executive Overview | `Q1.1` – `Q1.3` | **Page 1 – Executive Overview** |
| Digital Payment Growth | `Q2.1` – `Q2.4` | **Page 2 – Payment Trends** |
| Payment Mode Comparison | `Q4.1` – `Q4.4` | **Page 2 – Payment Trends** (Mode/Channel drill-down) |
| UPI Analytics | `Q3.1` – `Q3.3` | **Page 3 – UPI Analytics** |
| Payment Infrastructure | `Q5.1` – `Q5.3` | **Page 4 – Infrastructure** |
| Fraud Analytics | `Q6.1` – `Q6.3` | **Page 5 – Fraud Analytics** |
| RBI/NPCI Source Reconciliation | `Q7.1` – `Q7.3` | **Data Provenance & Audit Tooltip / Appendix** |

---

## 3. Business Questions by Analysis Area

### Area 1: Executive Overview *(Power BI Page 1)*

#### Q1.1 — Latest Monthly Ecosystem Snapshot vs Prior Year (`Oct 2026` vs `Oct 2025`)
- **Business Question:** How do headline transaction volume and value in the latest available month (`October 2026`) compare with `October 2025` across Total Payments, Total Digital Payments, Total Retail Payments, UPI, and Paper Instruments?
- **Tables / Views:** `v_rbi_latest_payment_systems` (and cross-check via `v_monthly_payments_extended`).
- **Metrics & Calculations:** `volume_lakh`, `value_crore`, YoY change (`Oct_2026 - Oct_2025`), YoY % growth, UPI % share of `TOTAL_DIGITAL` volume & value, Digital % share of `TOTAL_PAYMENTS` volume & value.
- **SQL Approach:** Conditional aggregation (`CASE WHEN period_label = ...`) over `v_rbi_latest_payment_systems WHERE period_type = 'monthly' AND period_label IN ('October 2025', 'October 2026') AND item_code IN ('TOTAL_PAYMENTS', 'TOTAL_DIGITAL', 'TOTAL_RETAIL', 'B.2.6', 'B.6')`, joined with `TOTAL_DIGITAL` / `TOTAL_PAYMENTS` CTE for share ratios.
- **Expected Output Columns:** `item_code`, `item_name`, `oct2025_vol_lakh`, `oct2026_vol_lakh`, `vol_yoy_pct`, `oct2025_val_crore`, `oct2026_val_crore`, `val_yoy_pct`, `report_release`, `is_provisional`.
- **Limitations / Warnings:** Both snapshots have `is_provisional = 1`; `Oct 2025` and `Oct 2026` come from the October 2026 RBI release.
- **Power BI Suitability:** **Yes (Page 1 KPI Cards & Summary Table).**

#### Q1.2 — Multi-Year Fiscal Year Trajectory (`FY 2019-20` – `FY 2026-27 YTD`)
- **Business Question:** How have India's total digital payments, retail payments, and paper-based payments scaled fiscal year by fiscal year from `FY 2019-20` through `FY 2026-27` (Apr–Oct YTD)?
- **Tables / Views:** `v_monthly_payments_extended`.
- **Metrics & Calculations:** `COUNT(report_month) AS months_covered`, `SUM(volume_lakh)`, `SUM(value_crore)`, Digital share of Total Payments (volume & value), YoY growth across complete 12-month fiscal years (`FY 2020-21` – `FY 2025-26`).
- **SQL Approach:** Filter `metric_code IN ('total_payments', 'total_digital_payments', 'total_retail_payments', 'paper_instruments_all', 'upi')`, `GROUP BY fiscal_year, metric_code`, use `LAG()` over complete 12-month fiscal years only (`HAVING COUNT(*) = 12` for YoY calculations).
- **Expected Output Columns:** `fiscal_year`, `months_covered`, `metric_code`, `total_vol_lakh`, `total_val_crore`, `yoy_vol_pct`, `yoy_val_pct`, `period_completeness_note`.
- **Limitations / Warnings:** `FY 2019-20` has only `5` months (`Nov 2019–Mar 2020`) and `FY 2026-27` has only `7` months (`Apr–Oct 2026`); never compare partial-year sums directly against full 12-month fiscal years without labeling them as partial/YTD.
- **Power BI Suitability:** **Yes (Page 1 & Page 2 Fiscal-Year Comparison Bar Chart).**

#### Q1.3 — Cross-Domain Latest Scorecard (Payments, Infrastructure & Fraud)
- **Business Question:** What are the latest official RBI indicators side by side as of `October 2026` across Payment Volume/Value, Acceptance Infrastructure stock, and Domestic Payment Fraud?
- **Tables / Views:** `v_rbi_latest_payment_systems`, `v_rbi_latest_infrastructure`, `v_rbi_latest_frauds`.
- **Metrics & Calculations:** `Oct 2026` `TOTAL_DIGITAL` (`volume_lakh`, `value_crore`), `Oct 2026` stock of `UPI QR`, `PoS Terminals`, `ATMs and CRMs` (`infra_count_lakh`), and `Oct 2026` fraud metrics (`fraud_volume_lakh`, `fraud_value_crore`, `one_in_x_fraudulent`, `fts_bps`).
- **SQL Approach:** Small `UNION ALL` scorecard CTEs filtering each latest view strictly to `October 2026` (`period_date = '2026-10-01'` / `snapshot_date = '2026-10-01'` / `report_month = '2026-10-01'`).
- **Expected Output Columns:** `domain`, `indicator_name`, `period_label`, `measure_value`, `unit`, `is_provisional`.
- **Limitations / Warnings:** Infrastructure is a stock metric (`lakh devices/QR/cards`), whereas payments and frauds are monthly flow metrics; units must remain explicit.
- **Power BI Suitability:** **Yes (Page 1 Executive KPI Strip).**

---

### Area 2: Digital Payment Growth *(Power BI Page 2)*

#### Q2.1 — 84-Month Continuous Growth Curve & Momentum (`Nov 2019` – `Oct 2026`)
- **Business Question:** What are the long-term monthly volume and value trends, MoM % changes, and YoY % changes for `total_payments`, `total_digital_payments`, and `total_retail_payments` over the full 84-month horizon?
- **Tables / Views:** `v_monthly_payments_extended`.
- **Metrics & Calculations:** Monthly `volume_lakh`, `value_crore`, 12-month moving average (`AVG(...) OVER (PARTITION BY metric_code ORDER BY report_month ROWS BETWEEN 11 PRECEDING AND CURRENT ROW)`), MoM % (`LAG(..., 1)`), YoY % (`LAG(..., 12)`).
- **SQL Approach:** Window functions (`LAG`, moving `AVG`) partitioned by `metric_code`, ordered by `report_month`, retaining `source_name` and `report_release` so the `Aug–Oct 2026` RBI handoff is visible.
- **Expected Output Columns:** `report_month`, `fiscal_year`, `metric_code`, `volume_lakh`, `value_crore`, `mom_vol_pct`, `yoy_vol_pct`, `yoy_val_pct`, `rolling_12m_vol_lakh`, `source_name`, `is_provisional`.
- **Limitations / Warnings:** Transitions from `compiled_csv_rbi` (`<= 2026-07-01`, `is_provisional = 0`) to `rbi_psi_official` (`>= 2026-08-01`, `is_provisional = 1`); COVID-19 shock months (`Mar–May 2020`) create sharp base effects in `2021` YoY percentages.
- **Power BI Suitability:** **Yes (Page 2 Dual-Axis Trend Line & YoY Ribbon).**

#### Q2.2 — Exact-Paise Annual & Monthly Monetary Totals (`Nov 2019` – `Jul 2026`)
- **Business Question:** Using exact integer `value_paise` arithmetic (`0` floating-point drift), what are the exact annual INR values of Total Payments, Digital Payments, and Paper Instruments across `FY 2020-21` through `FY 2025-26`, and how closely does `REAL` (`value_crore`) match?
- **Tables / Views:** `csv_monthly_payments`.
- **Metrics & Calculations:** `SUM(value_paise)` converted to exact `INR` (`SUM(value_paise) / 100.0`) and crore (`SUM(value_paise) / 1000000000.0`), alongside `SUM(value_crore)` (`REAL`) drift comparison.
- **SQL Approach:** Aggregate `csv_monthly_payments` by `fiscal_year, metric_code` for complete fiscal years (`FY 2020-21` – `FY 2025-26`) where `metric_code IN ('total_payments', 'total_digital_payments', 'paper_instruments_all')`.
- **Expected Output Columns:** `fiscal_year`, `metric_code`, `sum_value_paise`, `exact_inr_crore_text`, `real_sum_crore`, `abs_float_diff_crore`.
- **Limitations / Warnings:** Covers the CSV window only (`Nov 2019–Jul 2026`); `value_paise` is not generated for `Aug–Oct 2026` RBI rows (stored directly in `value_crore_exact`).
- **Power BI Suitability:** **Optional (Page 2 Data Accuracy / Engineering Portfolio Callout).**

#### Q2.3 — High-Value FMI (`RTGS` & `CCIL`) vs Retail Payments Structure
- **Business Question:** Why do `RTGS` and `CCIL` dominate payment *value* while Retail Digital Payments dominate transaction *volume*, and how has that volume-vs-value split evolved over 84 months?
- **Tables / Views:** `v_monthly_payments_extended`.
- **Metrics & Calculations:** Share of `total_payments` volume and value held by `ccil_operated_systems_all`, `rtgs_all`, and `total_retail_payments` (`retail_credit_transfers_all` + `debit_transfers_all` + `card_payments_all` + `ppi_all` + `paper_instruments_all`).
- **SQL Approach:** Self-join or conditional pivot per `report_month` (and summarized by `fiscal_year`) computing `(component / total_payments) * 100.0` for both `volume_lakh` and `value_crore`.
- **Expected Output Columns:** `fiscal_year`, `ccil_vol_share_pct`, `rtgs_vol_share_pct`, `retail_vol_share_pct`, `ccil_val_share_pct`, `rtgs_val_share_pct`, `retail_val_share_pct`.
- **Limitations / Warnings:** Use `total_payments` as the denominator (which already equals `CCIL + RTGS + Retail`); never re-sum sub-components (`rtgs_customer` + `rtgs_interbank`) with `rtgs_all`.
- **Power BI Suitability:** **Yes (Page 2 100% Stacked Volume vs Value Split Visual).**

#### Q2.4 — Paper Instrument Decline & Legacy ECS Phase-Out
- **Business Question:** How did Paper-based Instruments (`cts_cheques`, `paper_other`) and legacy ECS (`ecs_credit`, `ecs_debit`) change over time in both volume and share of `total_retail_payments`?
- **Tables / Views:** `v_monthly_payments_extended`.
- **Metrics & Calculations:** Monthly/yearly `volume_lakh`, `value_crore`, paper % share of `total_retail_payments`, and non-`NULL` observation count for `ecs_credit` and `ecs_debit`.
- **SQL Approach:** Query `metric_code IN ('paper_instruments_all', 'cts_cheques', 'paper_other', 'ecs_credit', 'ecs_debit')` ordered by `report_month`; explicitly inspect `WHERE volume_lakh IS NULL` / `has_rbi_equivalent = 0` so missing ECS months remain `NULL`.
- **Expected Output Columns:** `report_month`, `metric_code`, `volume_lakh`, `value_crore`, `has_rbi_equivalent`, `retail_vol_share_pct`.
- **Limitations / Warnings:** `ecs_credit` and `ecs_debit` contain historical `NULL`s in the CSV (`125` vol / `122` val nulls across ECS) and stop at `2026-07-01` (`has_rbi_equivalent = 0`; `Aug–Oct 2026` absence is `NULL`, never `0`).
- **Power BI Suitability:** **Yes (Page 2 Paper vs Digital Substitution Chart).**

---

### Area 3: UPI Analytics *(Power BI Page 3)*

#### Q3.1 — UPI Longitudinal Growth, Ticket Size & Ecosystem Share (`Nov 2019` – `Oct 2026`)
- **Business Question:** How have monthly UPI transaction volume, value, implied average ticket size (`INR` per transaction), and UPI's share of Digital & Retail Credit Transfers progressed across all 84 months?
- **Tables / Views:** `v_monthly_payments_extended`.
- **Metrics & Calculations:** `volume_lakh`, `value_crore`, implied average ticket size = `(value_crore * 100.0) / volume_lakh` *(since 1 crore / 1 lakh = 100 INR)*, UPI % of `total_digital_payments`, UPI % of `retail_credit_transfers_all`, MoM & YoY %.
- **SQL Approach:** Pivot `metric_code IN ('upi', 'total_digital_payments', 'retail_credit_transfers_all')` by `report_month` with `LAG()` window functions.
- **Expected Output Columns:** `report_month`, `fiscal_year`, `upi_vol_lakh`, `upi_val_crore`, `avg_ticket_size_inr`, `share_of_digital_vol_pct`, `share_of_digital_val_pct`, `yoy_vol_pct`, `yoy_val_pct`, `source_name`.
- **Limitations / Warnings:** Average ticket size blends P2P and P2M transactions (not separated in RBI/NPCI aggregate monthly tables).
- **Power BI Suitability:** **Yes (Page 3 Primary UPI Growth, Share & Ticket Size Charts).**

#### Q3.2 — USSD Feature-Phone UPI (`upi_ussd`) Subset Trend
- **Business Question:** What share of UPI transactions occurs over USSD (`*99#` / feature phones), and how has `upi_ussd` trended relative to overall UPI?
- **Tables / Views:** `v_monthly_payments_extended` (`WHERE metric_code IN ('upi', 'upi_ussd')`).
- **Metrics & Calculations:** `upi_ussd.volume_lakh`, `upi_ussd.value_crore`, and `(upi_ussd / upi) * 100.0` (`%` subset share).
- **SQL Approach:** Self-join `upi_ussd` (`is_subset = 1`) with `upi` (`is_subset = 0`) per `report_month`.
- **Expected Output Columns:** `report_month`, `upi_ussd_vol_lakh`, `upi_ussd_val_crore`, `pct_of_upi_vol`, `pct_of_upi_val`.
- **Limitations / Warnings:** `is_subset = 1` confirms `upi_ussd` (`B.2.6.1`) is already included inside `upi` (`B.2.6`); never add `upi_ussd` to `upi`.
- **Power BI Suitability:** **Yes (Page 3 Secondary Inclusion Callout / KPI Card).**

#### Q3.3 — NPCI Live Banks Onboarding vs UPI Scale (`FY 2025-26`)
- **Business Question:** How did the count of banks live on UPI (`live_banks_count`) change across `FY 2025-26`, and how did monthly UPI volume (`million` / `lakh`) and value (`INR crore assumed`) move alongside bank participation?
- **Tables / Views:** `npci_upi_monthly`.
- **Metrics & Calculations:** `live_banks_count`, MoM net banks added (`live_banks_count - LAG(live_banks_count)`), `volume_mn`, `volume_lakh`, `value_crore`, implied average ticket size `(value_crore * 100.0) / volume_lakh`, and FY 2025-26 cumulative volume/value.
- **SQL Approach:** Direct time-series query on `npci_upi_monthly` (`ORDER BY report_month`) using `LAG()` for MoM deltas while selecting `value_unit`, `value_currency_assumed`, and `had_trailing_whitespace`.
- **Expected Output Columns:** `report_month`, `original_month_label`, `live_banks_count`, `mom_banks_added`, `volume_mn`, `volume_lakh`, `value_crore`, `avg_ticket_size_inr`, `value_currency_assumed`.
- **Limitations / Warnings:** Coverage is strictly `12` months (`Apr 2025–Mar 2026`); `live_banks_count` measures **participating banks**, NOT unique users or customer accounts; `value_crore` unit carries `value_currency_assumed = 1` (`INR crore` not printed in raw NPCI sheet).
- **Power BI Suitability:** **Yes (Page 3 Live Banks Trend & FY 2025-26 NPCI Cards).**

---

### Area 4: Payment Mode Comparison *(Power BI Page 2 & Mode Analysis)*

#### Q4.1 — Retail Credit Transfer Rails Comparison (`UPI` vs `NEFT` vs `IMPS` vs `NACH Cr` vs `APBS` vs `AePS FT`)
- **Business Question:** How do retail credit transfer systems (`upi`, `neft`, `imps`, `nach_credit`, `apbs`, `aeps_fund_transfers`) compare in volume share, value share, and implied average transaction size (`INR`) across fiscal years and `Oct 2026`?
- **Tables / Views:** `v_monthly_payments_extended` (`WHERE category = 'Retail Credit Transfers' AND is_subtotal = 0 AND is_subset = 0`).
- **Metrics & Calculations:** `SUM(volume_lakh)`, `SUM(value_crore)`, rail share of `retail_credit_transfers_all`, and `(SUM(value_crore) * 100.0) / SUM(volume_lakh)` average ticket size per rail.
- **SQL Approach:** Aggregate by `fiscal_year, metric_code` (excluding `retail_credit_transfers_all` subtotal and `upi_ussd` subset) and compare against `retail_credit_transfers_all`.
- **Expected Output Columns:** `fiscal_year`, `metric_code`, `instrument_name`, `vol_lakh`, `val_crore`, `rail_vol_share_pct`, `rail_val_share_pct`, `avg_ticket_size_inr`.
- **Limitations / Warnings:** `ecs_credit` is part of the CSV `retail_credit_transfers_all` category through July 2026 (`has_rbi_equivalent = 0`) and `NULL` thereafter; `2019-20` and `2026-27` are partial years.
- **Power BI Suitability:** **Yes (Page 2 Payment Mode Comparison Matrix & Scatter: Volume vs Avg Ticket Size).**

#### Q4.2 — Card Payments (`Credit` vs `Debit`, `PoS` vs `Online/Other`) & Prepaid Instruments (`PPI`)
- **Business Question:** How has card usage shifted between Credit Cards (`PoS` vs `Online/Other`) and Debit Cards (`PoS` vs `Online/Other`), and how do PPI Wallets compare with PPI Cards?
- **Tables / Views:** `v_monthly_payments_extended` (`WHERE is_subtotal = 0 AND metric_code IN ('credit_card_pos', 'credit_card_other', 'debit_card_pos', 'debit_card_other', 'ppi_wallets', 'ppi_cards_pos', 'ppi_cards_other')`, plus `ppi_all` for `2023-09-01` check).
- **Metrics & Calculations:** Monthly & fiscal-year `volume_lakh`, `value_crore`, PoS vs Online share within Credit and Debit cards, and Credit-to-Debit volume/value ratios.
- **SQL Approach:** `GROUP BY fiscal_year, metric_code` (plus monthly trend query), computing `PoS / (PoS + Other)` share using leaf rows (`is_subtotal = 0`) only.
- **Expected Output Columns:** `fiscal_year`, `metric_code`, `instrument_name`, `vol_lakh`, `val_crore`, `pos_share_pct`, `avg_ticket_size_inr`.
- **Limitations / Warnings:** For `2023-09-01` `ppi_all`, observed base `volume_lakh` is `NULL`; only the leaf components (`ppi_wallets` + `ppi_cards_all`) are populated, and `derived_volume_lakh` (`6143.16238`) is kept separate and flagged (`is_derived_value = 1`).
- **Power BI Suitability:** **Yes (Page 2 Card & PPI Channel Shift Charts).**

#### Q4.3 — Digital Channels (`Mobile` vs `Internet`) & Cash Withdrawals (`ATM`, `PoS`, `Micro ATM`)
- **Business Question:** How does Mobile Banking (`mobile_payments_all`, Intra-bank vs Inter-bank) compare against Internet/Browser Banking (`internet_payments_all`), and how have Cash Withdrawals (`ATM`, `PoS`, `Micro ATM`) trended over 84 months?
- **Tables / Views:** `v_monthly_payments_extended` (`WHERE source_part = 'Part II'` or corresponding Part II `metric_code`s) and `v_rbi_latest_channels` (`FY 2025-26` & `Oct 2026`).
- **Metrics & Calculations:** `volume_lakh`, `value_crore`, Intra-bank vs Inter-bank split (`1.1` vs `1.2`, `2.1` vs `2.2`), Cash Withdrawal total (`atm_cash_withdrawals_all` + `pos_cash_withdrawals_all` + `micro_atm_cash_withdrawals` with **`is_alias_duplicate = 0`**).
- **SQL Approach:** Separate CTEs for `Channels (1, 2)` and `Cash Withdrawals (3, 4, 5)` strictly filtering `is_alias_duplicate = 0` so `5.1` (`micro_atm_aeps_cash_withdrawals`) is never summed on top of `5` (`micro_atm_cash_withdrawals`).
- **Expected Output Columns:** `fiscal_year`, `channel_group`, `metric_code`, `vol_lakh`, `val_crore`, `intra_vs_inter_share_pct`, `is_alias_duplicate`.
- **Limitations / Warnings:** Mobile and Internet channel totals represent *delivery channels* across payment systems and must never be added to Part I `total_digital_payments`.
- **Power BI Suitability:** **Yes (Page 2 Channel Breakdown & Cash Usage Visual).**

#### Q4.4 — International / Cross-Border Payment Modes (`Aug–Oct 2026`)
- **Business Question:** Across the three available international reporting months (`August–October 2026`), how are international digital transactions distributed across Credit Cards (`PoS` vs `Online`), Debit Cards (`PoS` vs `Online`), PPIs, and ATM Cash Withdrawals?
- **Tables / Views:** `v_rbi_latest_international`.
- **Metrics & Calculations:** `volume_lakh`, `value_crore`, `%` share of `TOTAL_INTERNATIONAL` (`is_subtotal = 0` leaf rows vs `TOTAL_INTERNATIONAL` subtotal), and implied average ticket size `(value_crore * 100.0) / volume_lakh`.
- **SQL Approach:** Filter `v_rbi_latest_international WHERE is_subtotal = 0` joined to `TOTAL_INTERNATIONAL` per `report_month` (`2026-08-01` from `'2026-09'`; `2026-09-01` and `2026-10-01` from `'2026-10'`).
- **Expected Output Columns:** `report_month`, `period_label`, `item_code`, `item_name`, `volume_lakh`, `value_crore`, `share_of_intl_vol_pct`, `share_of_intl_val_pct`, `report_release`.
- **Limitations / Warnings:** Only `3` consecutive months exist (`Aug–Oct 2026`); unsuitable for long-term seasonality or YoY inference. Also note `v_rbi_latest_international` does not overlap with CSV `csv_monthly_payments`.
- **Power BI Suitability:** **Optional (Page 2 or Cross-Border Drill-Through Card for `Aug–Oct 2026`).**

---

### Area 5: Payment Infrastructure *(Power BI Page 4)*

#### Q5.1 — Card & PPI Issuance Footprint (`Oct 2025`, `Mar 2026`, `Oct 2026`)
- **Business Question:** How has the outstanding stock of Credit Cards (`1.1`), Debit Cards (`1.2`), PPI Wallets (`2.1`), and PPI Cards (`2.2`) changed between `October 2025`, `As on March 2026`, and `October 2026`?
- **Tables / Views:** `v_rbi_latest_infrastructure` (`WHERE item_code IN ('1.1', '1.2', '2.1', '2.2')`, plus parent subtotals `'1'`, `'2'` for verification).
- **Metrics & Calculations:** `infra_count_lakh` (in `lakh` instruments), YoY change (`Oct 2026 - Oct 2025`), YoY % growth, Credit-to-Debit card ratio (`1.1 / 1.2`).
- **SQL Approach:** Pivot by `snapshot_label` (`September 2025`, `October 2025`, `As on March 2026`, `August 2026`, `September 2026`, `October 2026`) ordered by `snapshot_date`.
- **Expected Output Columns:** `snapshot_date`, `snapshot_label`, `period_type`, `item_code`, `item_name`, `infra_count_lakh`, `oct_yoy_change_lakh`, `oct_yoy_pct`, `report_release`.
- **Limitations / Warnings:** Stock metrics (`infra_count_lakh`) must never be summed across snapshots; `As on March 2026` (`2026-03-31`) is an end-of-FY snapshot (`period_type = 'as_on_date'`), whereas the other 5 are month-end/monthly infrastructure reports.
- **Power BI Suitability:** **Yes (Page 4 Issuance Stock Cards & YoY Comparison Chart).**

#### Q5.2 — Physical Acceptance Terminals vs QR Infrastructure (`ATMs`, `Micro ATMs`, `PoS`, `Bharat QR`, `UPI QR`)
- **Business Question:** How large is India's QR acceptance footprint (`UPI QR`, `Bharat QR`) compared with physical acceptance hardware (`PoS Terminals`, `Bank owned ATMs and CRMs`, `White Label ATMs`, `Micro ATMs`), and which grew fastest YoY (`Oct 2025` to `Oct 2026`)?
- **Tables / Views:** `v_rbi_latest_infrastructure` (`WHERE item_code IN ('3.1', '3.2', '4', '5', '6', '7')`).
- **Metrics & Calculations:** `infra_count_lakh`, YoY change (`Oct 2026` vs `Oct 2025` and `Sep 2026` vs `Sep 2025`), ratio of `UPI QR` to `PoS Terminals` and `ATMs & CRMs` (`item_code = '3'`).
- **SQL Approach:** Conditional aggregation comparing `September 2025` vs `September 2026` and `October 2025` vs `October 2026`, keeping `3.1` + `3.2` separate from parent subtotal `3` (`Number of ATMs and CRMs`).
- **Expected Output Columns:** `item_code`, `item_name`, `sep2025_lakh`, `oct2025_lakh`, `mar2026_lakh`, `sep2026_lakh`, `oct2026_lakh`, `oct_yoy_pct`, `qr_to_pos_ratio`.
- **Limitations / Warnings:** Infrastructure data is only available for `6` discrete RBI snapshots (`Sep 2025`, `Oct 2025`, `Mar 2026`, `Aug 2026`, `Sep 2026`, `Oct 2026`), not all 84 months.
- **Power BI Suitability:** **Yes (Page 4 Physical vs QR Infrastructure Comparison & YoY Chart).**

#### Q5.3 — Acceptance Stock vs Transaction Flow Intensity (`Sep/Oct 2025` & `Aug–Oct 2026`)
- **Business Question:** For the `5` monthly snapshots where both infrastructure stock and monthly payment flows exist (`Sep 2025`, `Oct 2025`, `Aug 2026`, `Sep 2026`, `Oct 2026`), what is the monthly transaction volume per `UPI QR`, per `PoS Terminal` (`Credit + Debit PoS`), and cash withdrawal volume per `ATM`?
- **Tables / Views:** `v_rbi_latest_infrastructure` joined with `v_rbi_latest_payment_systems` and `v_rbi_latest_channels` on `snapshot_date = period_date` (`WHERE period_type = 'monthly'`).
- **Metrics & Calculations:** `upi_vol_lakh / upi_qr_lakh` (txns per UPI QR per month), `(credit_pos_vol + debit_pos_vol) / pos_terminals_lakh` (card PoS txns per PoS terminal), `atm_cash_vol / atm_count_lakh` (withdrawals per ATM).
- **SQL Approach:** Join `v_rbi_latest_infrastructure` (`period_type = 'monthly'`) with Part I/Part II monthly rows on `snapshot_date = period_date`.
- **Expected Output Columns:** `snapshot_date`, `snapshot_label`, `upi_txns_per_qr`, `pos_card_txns_per_terminal`, `cash_withdrawals_per_atm`.
- **Limitations / Warnings:** Macro-level ratio only (multiple UPI transactions occur without static QR scans, e.g., P2P/online intent, and one merchant may hold multiple QRs); `As on March 2026` (`2026-03-31`) cannot be joined directly to `2026-03-01` flow without explicit month-to-as-on-date mapping (`v_rbi_latest_payment_systems` only has `FY 2025-26`, not March 2026 monthly).
- **Power BI Suitability:** **Yes (Page 4 Efficiency Ratio Cards / Narrative Context).**

---

### Area 6: Fraud Analytics *(Power BI Page 5)*

#### Q6.1 — 50-Month Domestic Payment Fraud Trajectory (`Sep 2022` – `Oct 2026`)
- **Business Question:** How have reported domestic payment fraud volume (`fraud_volume_lakh`), fraud value (`fraud_value_crore`), and average loss per reported fraud (`INR` per case) evolved across all `50` consecutive months and fiscal years?
- **Tables / Views:** `v_rbi_latest_frauds`.
- **Metrics & Calculations:** Monthly `fraud_volume_lakh`, `fraud_value_crore`, implied average value per fraud `(fraud_value_crore * 100.0) / fraud_volume_lakh`, 6-month rolling average, and fiscal-year totals (`FY 2022-23` 7m partial, `FY 2023-24`, `FY 2024-25`, `FY 2025-26`, `FY 2026-27` 7m partial).
- **SQL Approach:** Time-series query + fiscal-year `GROUP BY` on `v_rbi_latest_frauds` (`ORDER BY report_month`), preserving `is_provisional` and `label_was_corrected` (`2025-01-01` `Jauuary 2025` -> `January 2025`).
- **Expected Output Columns:** `report_month`, `fiscal_year`, `month_label_corrected`, `fraud_volume_lakh`, `fraud_value_crore`, `avg_fraud_value_inr`, `yoy_fraud_vol_pct`, `yoy_fraud_val_pct`, `label_was_corrected`.
- **Limitations / Warnings:** Reflects **reported domestic payment frauds** compiled in RBI PSI (`is_provisional = 1`); reporting lags, threshold changes, or bank reporting discipline can affect spikes independently of underlying fraud incidence.
- **Power BI Suitability:** **Yes (Page 5 Fraud Volume & Value Dual Trend + Fiscal Summary).**

#### Q6.2 — Fraud Intensity Indicators (`one_in_x_fraudulent` and `fts_bps`)
- **Business Question:** Relative to ecosystem scale, how have RBI's `One-in-X fraudulent transactions` (`one_in_x_fraudulent`) and `Fraud-to-Total-Sales/Value ratio` (`fts_bps` in basis points) shifted from `Sep 2022` through `Oct 2026`?
- **Tables / Views:** `v_rbi_latest_frauds`.
- **Metrics & Calculations:** `one_in_x_fraudulent` (higher value = *lower* fraud rate per transaction), `fts_bps`, `fts_raw`, MoM & YoY shifts in `fts_bps`, and min/max/median months.
- **SQL Approach:** Order `v_rbi_latest_frauds` by `report_month`, computing `LAG(fts_bps, 12)` and `LAG(one_in_x_fraudulent, 12)` alongside `fts_raw`.
- **Expected Output Columns:** `report_month`, `fiscal_year`, `one_in_x_fraudulent`, `fts_bps`, `fts_raw`, `yoy_fts_bps_change`, `yoy_one_in_x_change`, `is_provisional`.
- **Limitations / Warnings:** `fts_bps` is reported in **basis points** (`1 bps = 0.01% = 0.0001`), not percentage points; `one_in_x_fraudulent` moves inversely to fraud risk (an increase means *fewer* frauds per million transactions). Never average `fts_bps` unweighted across years without weighting or citing monthly range.
- **Power BI Suitability:** **Yes (Page 5 FTS bps & One-in-X Ratio Line Charts + KPI Cards).**

#### Q6.3 — Reported Frauds in Digital Payments Ecosystem Context (`Sep 2022` – `Oct 2026`)
- **Business Question:** Over the `50`-month fraud reporting period (`2022-09-01` – `2026-10-01`), how does growth in reported domestic fraud compare alongside `total_digital_payments` and `upi` monthly expansion?
- **Tables / Views:** `v_rbi_latest_frauds` joined with `v_monthly_payments_extended` (`WHERE metric_code IN ('total_digital_payments', 'upi')`) on `report_month`.
- **Metrics & Calculations:** Indexed comparison (`Sep 2022 = 100`) of `fraud_volume_lakh`, `fraud_value_crore`, `total_digital_payments.volume_lakh`, and `upi.volume_lakh`, plus exact `fts_bps` vs computed `(fraud_value_crore / total_digital_value_crore) * 10000` check.
- **SQL Approach:** `INNER JOIN` on `report_month` (`50` matched months) using `FIRST_VALUE()` window function (`ORDER BY report_month`) for base-100 indexing.
- **Expected Output Columns:** `report_month`, `fraud_vol_lakh`, `fraud_val_crore`, `digital_vol_lakh`, `digital_val_crore`, `fraud_vol_index_sep2022`, `digital_vol_index_sep2022`, `fts_bps`.
- **Limitations / Warnings:** RBI computes `FTS` against its internal domestic payment base (not necessarily strictly `total_digital_payments` alone); indexing shows correlation/scale context, not causal attribution to any single rail like UPI (instrument-wise fraud attribution is not present in this dataset).
- **Power BI Suitability:** **Yes (Page 5 Normalized Growth Index Chart: Fraud vs Digital Volume).**

---

### Area 7: RBI / NPCI Source Reconciliation *(Audit & Governance Support)*

#### Q7.1 — FY 2025-26 UPI Three-Way Reconciliation (`NPCI` vs `Compiled CSV` vs `RBI`)
- **Business Question:** For `FY 2025-26` (`Apr 2025 – Mar 2026`), how closely do NPCI UPI monthly statistics align with the compiled CSV and official RBI monthly snapshots (`Sep 2025`, `Oct 2025`), and what rounding or definition differences appear?
- **Tables / Views:** `v_upi_source_reconciliation`.
- **Metrics & Calculations:** `npci_volume_lakh`, `csv_volume_lakh`, `rbi_volume_lakh`, `npci_minus_csv_vol_lakh`, `npci_minus_csv_val_crore`, `npci_minus_rbi_vol_lakh`, `npci_minus_rbi_val_crore`, `value_currency_assumed`.
- **SQL Approach:** Direct `SELECT` on `v_upi_source_reconciliation` ordered by `report_month`, plus a summary row computing min/max/sum differences across the `12` months.
- **Expected Output Columns:** `report_month`, `original_month_label`, `npci_volume_lakh`, `csv_volume_lakh`, `rbi_volume_lakh`, `npci_minus_csv_vol_lakh`, `npci_value_crore`, `csv_value_crore`, `rbi_value_crore`, `npci_minus_csv_val_crore`, `value_currency_assumed`.
- **Limitations / Warnings:** Official RBI monthly columns in `v_upi_source_reconciliation` exist only for `2025-09-01` and `2025-10-01` (`NULL` for the other `10` months); NPCI `value_crore` carries `value_currency_assumed = 1`. Small differences reflect rounding/reporting timing, not errors.
- **Power BI Suitability:** **Audit / Governance Appendix (Data Quality Tooltip or Hidden Audit Page).**

#### Q7.2 — RBI September-to-October 2026 Release Revision Audit
- **Business Question:** Across all overlapping periods between the September (`2026-09`) and October (`2026-10`) RBI releases (`FY 2025-26` and `September 2026` across Parts I–V), which exact figures changed upon revision and by how much?
- **Tables / Views:** `rbi_psi_payment_systems`, `rbi_psi_channels`, `rbi_psi_infrastructure`, `rbi_psi_international`, `rbi_psi_frauds`.
- **Metrics & Calculations:** `report_release = '2026-10'` minus `report_release = '2026-09'` for both `volume_lakh` and `value_crore` (inspecting exact `_exact` text differences as well as `REAL` deltas).
- **SQL Approach:** Group by business key (`period_label, item_code` / `snapshot_label, item_code` / `report_month, item_code` / `report_month`) `HAVING COUNT(DISTINCT report_release) = 2 AND (ABS(MAX(val) - MIN(val)) > 0 OR MAX(exact) != MIN(exact))`.
- **Expected Output Columns:** `source_part`, `period_label`, `item_code`, `item_name`, `sep_release_val`, `oct_release_val`, `delta_exact_or_real`, `is_latest_release_served`.
- **Limitations / Warnings:** Demonstrates why base tables retain both releases (`is_latest_release`) and why analytical queries must use `v_rbi_latest_*` rather than raw unioned tables.
- **Power BI Suitability:** **Audit / Governance Appendix (Revision Traceability Note).**

#### Q7.3 — Data Quality, `NULL`, Alias & Derived-Value Governance Summary
- **Business Question:** Where do `NULL` values, derived values (`ppi_all` `2023-09-01`), formula cells, label corrections (`Jauuary 2025`), duplicate aliases (`5.1` `AePS`), and subset rows (`B.2.6.1` `USSD`) occur across the database so dashboard DAX measures handle every exception cleanly?
- **Tables / Views:** `csv_monthly_payments`, `v_monthly_payments_extended`, `rbi_psi_payment_systems`, `rbi_psi_channels`, `rbi_psi_infrastructure`, `rbi_psi_international`, `rbi_psi_frauds`, `npci_upi_monthly`.
- **Metrics & Calculations:** Counts of `NULL` metrics, `is_derived_value = 1`, `is_alias_duplicate = 1`, `is_subset = 1`, `has_rbi_equivalent = 0`, `label_was_corrected = 1`, `had_trailing_whitespace = 1`, and `missing_cached_formula = 1`.
- **SQL Approach:** Lightweight metadata/flag aggregation (`COUNT(*)`, `SUM(flag)`) across the 7 base tables and `v_monthly_payments_extended` (`UNION ALL` governance table).
- **Expected Output Columns:** `table_or_view`, `rule_category`, `affected_row_count`, `handling_guidance`.
- **Limitations / Warnings:** Purely structural/data-quality governance audit; serves as a pre-flight checklist before Phase 7 Step 2 SQL execution and Power BI DAX modeling.
- **Power BI Suitability:** **Power BI Data Model Documentation & DAX Filter Rules.**

---

## 4. Portfolio Prioritization Order (Phase 7 Step 2 Implementation)

1. **Tier 1 (Core Portfolio Story & Dashboard KPIs):** `Q1.1`, `Q1.2`, `Q2.1`, `Q3.1`, `Q4.1`, `Q5.2`, `Q6.1`, `Q6.2`.
2. **Tier 2 (Analytical Depth & Channel/Mode Nuance):** `Q1.3`, `Q2.3`, `Q2.4`, `Q3.2`, `Q3.3`, `Q4.2`, `Q4.3`, `Q5.1`, `Q6.3`.
3. **Tier 3 (Engineering Rigor & Audit Credibility):** `Q2.2` (`value_paise` exact arithmetic), `Q4.4`, `Q5.3`, `Q7.1`, `Q7.2`, `Q7.3`.

---

**Plan Status:** Ready for user review before writing and executing analytical SQL scripts in Phase 7 — Step 2.

