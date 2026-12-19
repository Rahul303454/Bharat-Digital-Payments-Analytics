# Bharat Digital Payments Analytics — Power BI Dashboard Plan & Design

**Document Status:** Phase 9 — Step 1 (Planning & Design Only)  
**Target Workspace:** `G:\Data Analytics\Bharat-Digital-Payments-Analytics`  
**Primary Data Source:** `data/database/bharat_digital_payments.db` (SQLite, 7 base tables, 7 analytical views)  
**Dashboard Theme:** Dark Navy / Charcoal Consistent Multi-Page Executive Theme  
**Implementation Target (Step 2):** `powerbi/` (currently empty; awaiting design approval before creating files)

---

## 1. Dashboard Objectives

The Power BI dashboard will transform the validated SQLite analytical database (`bharat_digital_payments.db`), Tier 1–3 SQL findings, and Python EDA outputs into an interactive, beginner-friendly, portfolio-grade 5-page executive report covering India's digital payment ecosystem across **November 2019 – October 2026**.

### Core Objectives
1. **Executive Visibility:** Summarize ecosystem scale (monthly and fiscal-year transaction volume and value), UPI's dominance within retail payments, and multi-year trajectory without double-counting subsets or subtotals.
2. **Mode & Channel Shift Analysis:** Compare retail vs. wholesale/clearing rails (`CCIL (A.1)` isolated from `TOTAL_PAYMENTS (B.1..B.6)`), digital vs. paper-based clearing (`Cheque Truncation System`), and card/wallet usage trends across **84 consecutive months (`2019-11-01` to `2026-10-01`)**.
3. **UPI & Multi-Source Reconciliation:** Highlight UPI volume, value, average ticket size, UPI QR acceptance stock, NPCI live bank counts (`FY 2025-26`), and RBI-vs-NPCI-vs-CSV reconciliation transparency.
4. **Acceptance Infrastructure Tracking:** Present point-in-time acceptance infrastructure stock (`ATM + CRM`, `PoS Terminals`, `UPI QR`, `Credit Cards`, `Debit Cards`, `PPI Wallets & Cards`) across `March 2026` (`as_on_date`) and five monthly RBI snapshots (`Sep 2025`, `Oct 2025`, `Aug 2026`, `Sep 2026`, `Oct 2026`), separated cleanly from transaction flows.
5. **Payment Fraud Context:** Visualize domestic payment fraud counts, fraud amounts, `One-in-X` transaction frequency, and `FTS (bps)` intensity over **50 consecutive months (`2022-09-01` to `2026-10-01`)** alongside total payment growth.
6. **Data Governance & Provenance Transparency:** Surface source labels (`CSV`, `RBI Part I/II/III/V`, `NPCI`), provisional flags (`is_provisional`), derived flags (`is_derived_value` for Sept 2023 PPI), and legacy discontinuities (`ecs_credit`, `ecs_debit` ending July 2026) directly through tooltips, subtitles, and footnotes.

### Target Audience
- **Primary:** FinTech recruiters, hiring managers, and analytics portfolio reviewers evaluating SQL + Python + Power BI modeling discipline.
- **Secondary:** Payments product managers, policy analysts, and banking strategy stakeholders exploring retail digitization, acceptance growth, and fraud intensity.

---

## 2. Five-Page Dashboard Design

Every page uses a 16:9 canvas (`1280 × 720 px`), a shared **Left Navigation Rail + Top Header/Slicer Strip**, a **3–4 KPI Card Row**, and **2–3 Analytical Visuals** below.

### Page 1 — Executive Overview (`Overview`)
- **Business Objective:** Deliver an immediate, trustworthy executive snapshot of India's digital payment scale, UPI share, multi-year growth trajectory, and latest reporting status.
- **Target Audience:** Executives, hiring reviewers, and general stakeholders.
- **Source Tables / Views:** `v_monthly_payments_extended`, `v_rbi_latest_frauds`, `v_rbi_latest_infrastructure`, `DimDate`, `DimMetric`.
- **Filters & Slicers:** `Fiscal Year`, `Calendar Year / Month Range`, `Exclude Provisional Months (Yes/No toggle, default Include with badge)`.
- **Visual Layout:**
  - **Top Row (4 KPI Cards):** Latest Monthly Total Payments Volume (`TOTAL_PAYMENTS`, Oct 2026), Latest Monthly Total Payments Value (`TOTAL_PAYMENTS`, Oct 2026), Latest Monthly UPI Volume & Share of Retail (`UPI`), and Latest Monthly Reported Fraud Count / Value (`v_rbi_latest_frauds`, Oct 2026).
  - **Middle Left (Area / Line Chart):** *84-Month Total Payments Trajectory (`Nov 2019 – Oct 2026`)* showing `TOTAL_PAYMENTS` volume (lakh) and value (₹ crore) via dual-metric toggle or synced small-multiple stacked charts (preserving `CSV` vs `RBI` source switch marker at Aug 2026).
  - **Middle Right (100% Stacked Bar / Horizontal Bar Chart):** *Latest Complete Fiscal Year (`FY 2025-26`) & Latest Month Mode Contribution* across non-overlapping `TOTAL_PAYMENTS` rails (`UPI`, `RTGS`, `NEFT`, `IMPS`, `Credit Cards`, `Debit Cards`, `NETC`, `NACH`, `PPI`, `AePS`, `Paper/CTS`) — strictly excluding `CCIL (A.1)`, subsets, and `is_alias_duplicate = 1`.
  - **Bottom Full Width (Clustered Column + Line Combo):** *Fiscal Year Total Payment Value & YoY Growth % (`FY 2020-21` to `FY 2025-26` complete FYs; `FY 2019-20` 5-month partial and `FY 2026-27` 7-month YTD visually separated/labeled via conditional color or legend)*.
- **Expected User Insights:** Immediate grasp of how payment volume accelerated much faster than value due to low-ticket retail UPI adoption, plus clear visual separation between full fiscal years and partial-year observations.
- **Important Limitations:** `CSV` covers `Nov 2019 – Jul 2026` while `RBI` latest release covers `Aug – Oct 2026`; `FY 2019-20` (Nov–Mar only) and `FY 2026-27` (Apr–Oct only) must never be misread as full-year declines.

### Page 2 — Payment Trends (`Payment_Trends`)
- **Business Objective:** Compare how individual payment rails (retail digital, wholesale clearing, and legacy paper/ECS) evolved over 84 months in volume, value, and average ticket size.
- **Target Audience:** Payments analysts and banking product teams.
- **Source Tables / Views:** `v_monthly_payments_extended`, `v_rbi_latest_payment_systems`, `DimDate`, `DimMetric`.
- **Filters & Slicers:** `Fiscal Year`, `Payment Category` (`Retail Fast Payment`, `Wholesale / Clearing`, `Cards & Wallets`, `Paper & Legacy`), `Instrument Name`, `Source Origin`.
- **Visual Layout:**
  - **Top Row (4 KPI Cards):** Selected Period Digital Retail Volume, Wholesale (`RTGS` + `CCIL`) Value Context, Paper Clearing (`CTS`) Share %, and Overall Blended Ticket Size (`Value / Volume`).
  - **Middle Left (Multi-Line Chart):** *Monthly Transaction Volume by Major Mode (`UPI`, `IMPS`, `NEFT`, `NETC`, `NACH`, `Credit Card`, `Debit Card`, `PPI`, `CTS`)* across `2019-11-01` – `2026-10-01`.
  - **Middle Right (Scatter / Bubble or Clustered Bar):** *Volume vs. Value Positioning by Payment Mode* (`log/linear` toggle or dual sorted bars showing high-frequency low-ticket `UPI` vs. high-ticket wholesale `RTGS` and `CCIL`).
  - **Bottom Left (Line Chart):** *Digital vs. Paper Clearing (`CTS`) Trend* highlighting paper share contraction and legacy `ECS Credit/Debit` termination cleanly as NULL after `July 2026` (`has_rbi_equivalent = 0`).
  - **Bottom Right (Matrix / Table):** *Instrument-Level YoY Volume Growth, Value Growth & Average Ticket Size (`₹/Txn`)* with `Source Part`, `RBI Item Code`, and `Alias/Subset Flag` transparency.
- **Expected User Insights:** Clear divergence between volume-dominant rails (`UPI`, `NETC`, `Cards`) and value-dominant rails (`RTGS`, `CCIL`, `NEFT`), plus visibility into legacy ECS phase-out and CTS paper decline.
- **Important Limitations:** `CCIL (A.1)` sits outside `TOTAL_PAYMENTS`; `ecs_credit` and `ecs_debit` terminate at July 2026 (`NULL` for Aug–Oct 2026); `Sept 2023 PPI` observed transaction count is `NULL` (separate derived toggle only).

### Page 3 — UPI Analytics (`UPI_Analytics`)
- **Business Objective:** Deep-dive into UPI transaction growth, ticket-size compression, QR acceptance footprint, NPCI live bank expansion, and multi-source reconciliation (`CSV` vs `RBI` vs `NPCI`).
- **Target Audience:** FinTech product leads, UPI ecosystem analysts, and technical reviewers.
- **Source Tables / Views:** `v_monthly_payments_extended` (filtered to `upi`), `npci_upi_monthly`, `v_upi_source_reconciliation`, `v_rbi_latest_infrastructure` (filtered to UPI QR), `DimDate`.
- **Filters & Slicers:** `Fiscal Year`, `Month Range`, `UPI Comparison Scope` (`84-Month Extended` vs `FY 2025-26 NPCI Window`).
- **Visual Layout:**
  - **Top Row (4 KPI Cards):** Latest UPI Monthly Volume (`Oct 2026`), Latest UPI Monthly Value (`Oct 2026`), Latest UPI Average Ticket Size (`₹/Txn`), and Peak NPCI Live Banks (`March 2026`, `npci_upi_monthly`).
  - **Middle Left (Line & Clustered Column Combo):** *84-Month UPI Volume (Lakh) & Average Ticket Size (`₹`)* showing rapid volume scaling paired with falling ticket size.
  - **Middle Right (Line Chart):** *NPCI Live Banks (`Apr 2025 – Mar 2026`) & UPI Volume (Million)* inside the `FY 2025-26` NPCI window.
  - **Bottom Left (Clustered Bar / Card Chart):** *UPI QR Infrastructure Stock Snapshots (`Sep 2025` through `Oct 2026`)* from `v_rbi_latest_infrastructure` (`item_code = '6'`).
  - **Bottom Right (Comparison Table):** *Three-Way `FY 2025-26` UPI Reconciliation (`NPCI` vs `CSV` vs `RBI`)* from `v_upi_source_reconciliation`, displaying explicit differences (`npci_minus_csv_vol_lakh`, `npci_minus_rbi_val_crore`) and currency assumption notice (`INR crore (assumed)`).
- **Expected User Insights:** Demonstrates ticket-size democratization, strong correlation/expansion with UPI QR deployment, and exact numerical reconciliation (showing differences are strictly bounded rounding variances, never added together).
- **Important Limitations:** NPCI reports only `12` months (`Apr 2025 – Mar 2026`); NPCI live banks measure participating bank onboarding, not unique end-users; `value_currency_assumed = 1` must appear in the visual subtitle.

### Page 4 — Infrastructure (`Infrastructure`)
- **Business Objective:** Analyze India's physical and digital payment acceptance stock (`UPI QR`, `PoS Terminals`, `ATMs & CRMs`, `Credit Cards`, `Debit Cards`, `PPIs`) while strictly preserving stock-vs-flow boundaries.
- **Target Audience:** Network operations, merchant acquiring teams, and financial inclusion analysts.
- **Source Tables / Views:** `v_rbi_latest_infrastructure`, `v_monthly_payments_extended` (contextual flow comparison only), `DimDate`.
- **Filters & Slicers:** `Snapshot Label` (`Sep 2025`, `Oct 2025`, `As on Mar 2026`, `Aug 2026`, `Sep 2026`, `Oct 2026`), `Infrastructure Category` (`All Items` vs `Leaf Items Only — Exclude Subtotals`).
- **Visual Layout:**
  - **Top Row (4 KPI Cards):** Latest `UPI QR` Count (Lakh, Oct 2026), Latest `PoS Terminals` Count (Lakh, Oct 2026), Latest `Total ATMs & CRMs` (`item_code = '1'`, Oct 2026), and `Credit vs. Debit Card Base` (`item_code IN ('4','5')`, Oct 2026).
  - **Middle Left (Clustered Column Chart):** *Acceptance Stock Comparison Across Available RBI Snapshots* comparing `UPI QR`, `PoS`, `ATMs & CRMs`, `Credit Cards`, `Debit Cards`, and `PPI Wallets/Cards` across the 6 discrete snapshots (non-continuous categorical X-axis so gaps between Oct 2025, Mar 2026, and Aug 2026 are visually honest).
  - **Middle Right (Stacked Bar Chart):** *ATM/CRM Composition (`On-site` vs `Off-site` vs `WLA`)* and *Card Mix (`Credit` vs `Debit`)* using leaf items only (`is_subtotal = 0`).
  - **Bottom Left (Clustered Bar / Slope Comparison):** *Oct 2025 vs. Oct 2026 YoY Infrastructure Stock Change (%)* for every leaf and subtotal item.
  - **Bottom Right (KPI Matrix / Context Table):** *Stock-vs-Flow Contextual Indicators* (`Monthly Card/UPI Txns per Deployed Acceptance Unit`, explicitly labeled *"Contextual Stock-to-Flow Ratio — Not Direct Utilization Rate"*).
- **Expected User Insights:** Highlights massive scale gap between `UPI QR` stock and physical `PoS`/`ATM` stock, plus `Credit Card` expansion relative to `Debit Card` moderation.
- **Important Limitations:** Only `6` non-uniform snapshots exist (`5` monthly + `1` `as_on_date` on `2026-03-31`); continuous time-series trendlines across missing months (`Nov 2025 – Jul 2026`) are explicitly forbidden.

### Page 5 — Fraud Analytics (`Fraud_Analytics`)
- **Business Objective:** Examine reported domestic payment fraud counts, fraud value, `One-in-X` occurrence frequency, and `FTS (bps)` ratio across 50 consecutive months (`Sep 2022 – Oct 2026`) normalized against overall payment volume/value.
- **Target Audience:** Risk analysts, compliance teams, and executive reviewers.
- **Source Tables / Views:** `v_rbi_latest_frauds`, `v_monthly_payments_extended` (`TOTAL_PAYMENTS` contextual denominator), `DimDate`.
- **Filters & Slicers:** `Fiscal Year` (`FY 2022-23` through `FY 2026-27`), `Provisional Status` (`All` vs `Finalized Only`), `Metric View Toggle` (`Volume & Value` vs `Frequency & FTS Intensity`).
- **Visual Layout:**
  - **Top Row (4 KPI Cards):** Latest Monthly Fraud Cases (Lakh, Oct 2026 — provisional badge), Latest Monthly Fraud Value (₹ Crore, Oct 2026 — provisional badge), Latest `One-in-X Fraudulent` Indicator (`1 in X txns`), and Latest `FTS (bps)` Intensity.
  - **Middle Left (Line & Column Combo Chart):** *Monthly Reported Fraud Cases (Lakh) & Fraud Value (₹ Crore) (`Sep 2022 – Oct 2026`)* with a distinct visual marker/callout for provisional months (`Aug–Oct 2026`) and corrected typo notice (`Jauuary 2025` -> `January 2025`).
  - **Middle Right (Dual Line / Small Multiples):** *`One-in-X` Transaction Frequency & `FTS (bps)` Trend* showing whether fraud per transaction / basis-point share fell even when absolute counts spiked.
  - **Bottom Left (Clustered Bar Chart):** *Fiscal Year Fraud Totals & YoY Change* (`FY 2023-24`, `FY 2024-25`, `FY 2025-26` full FYs vs partial `FY 2022-23` and `FY 2026-27` explicitly annotated).
  - **Bottom Right (Summary / Governance Table):** *Monthly Fraud Record Log* showing `report_month`, `fraud_volume_lakh`, `fraud_value_crore`, `one_in_x_fraudulent`, `fts_raw`, `is_provisional`, and `label_was_corrected`.
- **Expected User Insights:** Separates raw fraud spike episodes from systemic intensity (`One-in-X` and `FTS bps`) relative to booming digital transaction volume, avoiding alarmist misreading of aggregate counts.
- **Important Limitations:** Reporting lags and RBI provisional flags (`Aug–Oct 2026`) mean recent months are subject to revision; `FY 2022-23` (`7` months) and `FY 2026-27` (`7` months) are partial years; aggregate counts cannot distinguish fraud channel, victim segment, or causality.

---

## 3. Page-Wise KPI Inventory

Every KPI card below specifies exact source field(s), verified grain, formatting, and NULL/provisional handling.

| Page | KPI Title | Source View & Filter | Unit / Format | Special / Edge-Case Rule |
|---|---|---|---|---|
| Page 1 | Total Payment Volume (Latest Month) | `v_monthly_payments_extended` (`metric_code = 'total_payments'`, latest `report_month`) | Lakh Txns (`#,##0.00` Lakh) | Displays source badge (`RBI Part I`) & `Provisional` flag if `is_provisional = 1` |
| Page 1 | Total Payment Value (Latest Month) | `v_monthly_payments_extended` (`metric_code = 'total_payments'`, latest `report_month`) | ₹ Crore (`₹#,##0.00 Cr`) | Excludes `CCIL (A.1)`; uses `TOTAL_PAYMENTS` (`B.1..B.6`) |
| Page 1 | UPI Share of Total Payment Volume | `v_monthly_payments_extended` (`upi` / `total_payments` in latest month) | Percentage (`0.0%`) | Uses `total_payments` denominator explicitly (`RTGS` + Retail) |
| Page 1 | Latest Fraud Value & Provisional Status | `v_rbi_latest_frauds` (latest `report_month`) | ₹ Crore (`₹#,##0.00 Cr`) | Subtitle explicitly indicates `Provisional` (`is_provisional = 1`) |
| Page 2 | Selected Mode(s) Payment Volume | `v_monthly_payments_extended` (filtered to non-subtotal/non-alias modes) | Lakh Txns (`#,##0.00`) | Returns `BLANK()` when mixed/unfiltered subtotal rows collide; guards `is_subtotal = 0` |
| Page 2 | Selected Mode(s) Payment Value | `v_monthly_payments_extended` (filtered to non-subtotal/non-alias modes) | ₹ Crore (`₹#,##0.00 Cr`) | `ecs_credit`/`ecs_debit` return `BLANK()` for Aug–Oct 2026 (`has_rbi_equivalent = 0`) |
| Page 2 | Average Ticket Size (Selected Mode) | `v_monthly_payments_extended` (`value_crore * 1e7 / volume_txns` or `100 * value_crore / volume_lakh`) | ₹ per Txn (`₹#,##0`) | Guarded with `DIVIDE(..., 0)` returning `BLANK()` when volume is `NULL`/`0` |
| Page 2 | Paper Clearing (`CTS`) Volume Share | `v_monthly_payments_extended` (`cts` / `total_payments`) | Percentage (`0.00%`) | Illustrates digital vs. paper structural shift |
| Page 3 | UPI Monthly Volume (Latest Month) | `v_monthly_payments_extended` (`metric_code = 'upi'`, latest month) | Lakh Txns (`#,##0.00`) | Distinguishes `UPI` (`B.3.4`) from subset `UPI QR` / `NPCI` |
| Page 3 | UPI Monthly Value (Latest Month) | `v_monthly_payments_extended` (`metric_code = 'upi'`, latest month) | ₹ Crore (`₹#,##0.00 Cr`) | Preserves RBI `Part I` latest release figure |
| Page 3 | UPI Average Ticket Size | `v_monthly_payments_extended` (`metric_code = 'upi'`) | ₹ per Txn (`₹#,##0`) | Calculated cleanly at grain (`100 * Value_Cr / Volume_Lakh`) |
| Page 3 | Live Banks on UPI (Peak FY 2025-26) | `npci_upi_monthly` (`MAX(live_banks_count)` / latest `Mar 2026`) | Integer (`#,##0` Banks) | Subtitle clarifies `FY 2025-26` scope & participating banks ≠ unique users |
| Page 4 | UPI QR Infrastructure Stock | `v_rbi_latest_infrastructure` (`item_code = '6'`, latest snapshot) | Lakh Units (`#,##0.00` Lakh) | Point-in-time stock, latest `snapshot_date` (`2026-10-01`) |
| Page 4 | PoS Terminals Stock | `v_rbi_latest_infrastructure` (`item_code = '2'`, latest snapshot) | Lakh Terminals (`#,##0.00` Lakh) | Point-in-time stock; leaf sum (`2.1 + 2.2`) verified equal |
| Page 4 | Total ATMs & CRMs Stock | `v_rbi_latest_infrastructure` (`item_code = '1'`, latest snapshot) | Lakh Terminals (`#,##0.00` Lakh) | Uses `item_code = '1'` (`is_subtotal = 1`); avoids summing with `1.1`/`1.2` |
| Page 4 | Credit vs. Debit Card Stock Ratio | `v_rbi_latest_infrastructure` (`item_code = '5'` vs `'4'`) | Count in Lakh / Ratio (`0.00x`) | Shows `Credit Cards (5)` vs `Debit Cards (4)` at latest snapshot |
| Page 5 | Latest Monthly Fraud Count | `v_rbi_latest_frauds` (latest `report_month`) | Lakh Cases (`0.000` Lakh) | Preserves 3-decimal lakh precision & provisional badge |
| Page 5 | Latest Monthly Fraud Amount | `v_rbi_latest_frauds` (latest `report_month`) | ₹ Crore (`₹#,##0.00 Cr`) | Preserves reported fraud value without smoothing |
| Page 5 | Latest One-in-X Fraudulent Indicator | `v_rbi_latest_frauds` (latest `report_month`) | Ratio (`1 in #,##0` txns) | Never summed across months; evaluated at single month or weighted context |
| Page 5 | Latest FTS Intensity | `v_rbi_latest_frauds` (latest `report_month`) | Basis Points (`0.0000 bps`) | Never summed across months; card displays single-month value or average warning |

---

## 4. Chart & Visual Inventory

| Visual ID | Page | Title | Visual Type | X-Axis / Category | Y-Axis / Values | Source View | Interactions & Annotations |
|---|---|---|---|---|---|---|---|
| V1.1 | Page 1 | 84-Month Total Payments Volume & Value | Dual Line / Small-Multiple Area Chart | `DimDate[MonthStart]` | `[Total Payments Volume (Lakh)]`, `[Total Payments Value (Cr)]` | `v_monthly_payments_extended` | Vertical reference note at `Aug 2026` (`CSV -> RBI` transition); cross-filters KPIs |
| V1.2 | Page 1 | Payment Mode Contribution (`TOTAL_PAYMENTS` Breakdown) | 100% Stacked Bar / Horizontal Bar | `DimMetric[InstrumentDisplay]` | `[Mode Value (Cr)]` & `[Mode Volume (Lakh)]` | `v_monthly_payments_extended` | Filters `is_subtotal = 0`, `is_subset = 0`, `is_alias_duplicate = 0`, `metric_code != 'ccil'` |
| V1.3 | Page 1 | Fiscal Year Payment Value & YoY Growth % | Line and Clustered Column Chart | `DimDate[FiscalYear]` | `[Total Payments Value (Cr)]` (Col), `[Total Value YoY %]` (Line) | `v_monthly_payments_extended` | Conditional bar tinting / subtitle flag for partial `FY 2019-20` & `FY 2026-27` |
| V2.1 | Page 2 | Monthly Volume Trajectory by Major Payment Mode | Multi-Series Line Chart | `DimDate[MonthStart]` | `[Selected Mode Volume (Lakh)]` | `v_monthly_payments_extended` | Legend by `DimMetric[InstrumentDisplay]`; highlights `Sept 2023 PPI` NULL gap |
| V2.2 | Page 2 | Volume vs. Value Ecosystem Positioning | Scatter Plot (or Dual Horizontal Bar) | `[Mode Volume (Lakh)]` | `[Mode Value (Cr)]` | `v_monthly_payments_extended` | Bubble size = `[Avg Ticket Size (INR)]`; allows isolating `CCIL` & `RTGS` |
| V2.3 | Page 2 | Digital vs. Paper (`CTS`) & Legacy (`ECS`) Trend | Line Chart | `DimDate[MonthStart]` | `[CTS Share %]` & `[Legacy Volume (Lakh)]` | `v_monthly_payments_extended` | Show items with no data OFF so `ECS` stops cleanly after `July 2026` |
| V2.4 | Page 2 | Payment Instrument Performance Matrix | Matrix Table | `DimMetric[Category]`, `DimMetric[InstrumentDisplay]` | Volume, Value, YoY %, Ticket Size, `SourcePart` | `v_monthly_payments_extended` | Tooltip shows `rbi_item_code`, `is_subset`, `is_alias_duplicate`, `is_derived_value` |
| V3.1 | Page 3 | UPI Volume & Ticket-Size Compression (`2019–2026`) | Line and Clustered Column Chart | `DimDate[MonthStart]` | `[UPI Volume (Lakh)]` (Col), `[UPI Avg Ticket Size (INR)]` (Line) | `v_monthly_payments_extended` | Illustrates exponential growth paired with retail micro-payment drop |
| V3.2 | Page 3 | NPCI UPI Volume vs. Live Participating Banks (`FY 2025-26`) | Line and Clustered Column Chart | `DimDate[MonthStart]` (`Apr 2025–Mar 2026`) | `[NPCI UPI Volume (Mn)]` (Col), `[NPCI Live Banks]` (Line) | `npci_upi_monthly` | Subtitle: `Value unit INR crore (assumed); live banks ≠ unique users` |
| V3.3 | Page 3 | UPI QR Infrastructure Deployment Snapshots | Clustered Column Chart | `v_rbi_latest_infrastructure[snapshot_label]` | `[UPI QR Stock (Lakh)]` | `v_rbi_latest_infrastructure` | Categorical X-axis sorted chronologically (`Sep 2025` to `Oct 2026`) |
| V3.4 | Page 3 | Three-Way UPI Source Reconciliation (`NPCI vs CSV vs RBI`) | Formatted Table | `Month`, `RBI Release` | `NPCI`, `CSV`, `RBI` Vol/Val & exact diff columns | `v_upi_source_reconciliation` | Displays rounding differences (`-0.06` to `0` Lakh) transparently |
| V4.1 | Page 4 | Acceptance Infrastructure Stock Across 6 RBI Snapshots | Clustered Bar / Column Chart | `v_rbi_latest_infrastructure[snapshot_label]` | `[Infra Stock (Lakh)]` by `item_name` | `v_rbi_latest_infrastructure` | Categorical X-axis (`As on Mar 2026` kept discrete, never interpolated) |
| V4.2 | Page 4 | ATM/CRM Breakdown & Card Base Composition | Stacked Column Chart | `v_rbi_latest_infrastructure[snapshot_label]` | `1.1/1.2` (`On-site`/`Off-site`), `4/5` (`Debit`/`Credit`) | `v_rbi_latest_infrastructure` | `is_subtotal = 0` strictly enforced to avoid summing `item 1` with `1.1`+`1.2` |
| V4.3 | Page 4 | Oct 2025 vs. Oct 2026 Infrastructure YoY Growth (%) | Clustered Horizontal Bar Chart | `v_rbi_latest_infrastructure[item_name]` | `[Infra YoY Growth % (Oct 25 vs Oct 26)]` | `v_rbi_latest_infrastructure` | Positive green (`#34D399`) vs cyan/purple accent bars |
| V4.4 | Page 4 | Stock-vs-Flow Contextual Reference Matrix | Matrix / Table | `snapshot_label`, `Instrument` | Stock (Lakh), Monthly Flow (Lakh), Contextual Ratio | `v_rbi_latest_infrastructure` + `v_monthly_payments_extended` | Header explicitly states: *Contextual Indicator Only — Not Utilization Rate* |
| V5.1 | Page 5 | Monthly Reported Frauds: Count & Amount (`Sep 2022 – Oct 2026`) | Line and Clustered Column Chart | `DimDate[MonthStart]` | `[Fraud Cases (Lakh)]` (Col), `[Fraud Value (Cr)]` (Line) | `v_rbi_latest_frauds` | Provisional status highlighted on `Aug–Oct 2026`; `Jan 2025` corrected label note |
| V5.2 | Page 5 | Fraud Frequency (`One-in-X`) & Intensity (`FTS bps`) | Dual Line / Two Stacked Line Charts | `DimDate[MonthStart]` | `[One-in-X Fraudulent]`, `[FTS (bps)]` | `v_rbi_latest_frauds` | Higher `One-in-X` = lower per-txn incidence; inverse direction clearly explained |
| V5.3 | Page 5 | Fiscal Year Fraud Totals (`FY 2022-23` to `FY 2026-27`) | Clustered Column Chart | `DimDate[FiscalYear]` | `[Fraud Cases (Lakh)]`, `[Fraud Value (Cr)]` | `v_rbi_latest_frauds` | Partial fiscal years (`FY 2022-23`, `FY 2026-27`) visually annotated |
| V5.4 | Page 5 | Fraud Governance & Provisional Audit Table | Table | `report_month`, `fiscal_year` | Cases, Value, `one_in_x`, `fts_raw`, `is_provisional`, `label_was_corrected` | `v_rbi_latest_frauds` | Preserves raw `Jauuary 2025` audit visibility via tooltip/column |

---

## 5. Data Model & Relationships

### 5.1 Design Principle: Analytical Star Schema Over Verified SQLite Views
Rather than importing duplicate September/October RBI snapshots or unflagged raw tables directly into visuals, the Power BI semantic model imports the **pre-reconciled analytical SQLite views** plus **one NPCI base table** alongside lightweight Power Query dimension tables (`DimDate`, `DimMetric`, `DimInfraSnapshot`).

### 5.2 Model Tables & Grain

| Model Table | Source in `bharat_digital_payments.db` | Approx. Rows | Grain | Role |
|---|---|---|---|---|
| `DimDate` | Generated in Power Query (`2019-11-01` to `2026-10-31`, monthly + `2026-03-31` snapshot link) | `85` (or `84` months + `2026-03-31`) | Calendar date / Month start | Shared Conformant Date Dimension |
| `DimMetric` | Derived from distinct `metric_code` in `v_monthly_payments_extended` | `57` | `metric_code` | Payment Rail Metadata & Double-Count Flags |
| `FactMonthlyPayments` | `v_monthly_payments_extended` | `4,782` | `(report_month, metric_code)` | Extended 84-Month Payment Flows (`Nov 2019 – Oct 2026`) |
| `FactFrauds` | `v_rbi_latest_frauds` | `50` | `report_month` | Latest RBI Fraud Time Series (`Sep 2022 – Oct 2026`) |
| `FactInfrastructure` | `v_rbi_latest_infrastructure` | `78` | `(snapshot_label, item_code)` | Point-in-Time Acceptance Stock (`6` snapshots × `13` items) |
| `FactNpciUpi` | `npci_upi_monthly` | `12` | `report_month` | Official NPCI UPI Monthly & Live Banks (`Apr 2025 – Mar 2026`) |
| `FactUpiReconciliation` | `v_upi_source_reconciliation` | `12` | `report_month` | Pre-aligned `NPCI` vs `CSV` vs `RBI` Reconciliation (`FY 2025-26`) |
| `RefRbiFyPaymentSystems` *(optional supporting)* | `v_rbi_latest_payment_systems` filtered `period_type = 'fiscal_year'` | `40` | `item_code` (`FY 2025-26`) | Official RBI `FY 2025-26` Reference Verification Table |

> **Why `FactMonthlyPayments` and `FactFrauds` stay separate:** Monthly payments span `84` months (`57` metrics each = `4,782` rows), whereas frauds span `50` months (`1` row per month). Keeping them as separate fact tables linked via `DimDate` prevents many-to-many inflation or cross-filtering errors.
>
> **Why `FactInfrastructure` stays separate from flows:** `FactInfrastructure` mixes `5` monthly snapshots (`period_type = 'monthly'`, `snapshot_date = YYYY-MM-01`) with `1` end-of-year stock (`period_type = 'as_on_date'`, `snapshot_date = '2026-03-31'`). Modeling `FactInfrastructure[snapshot_date]` against `DimDate[Date]` (at daily grain for `DimDate` or normalized to `DimInfraSnapshot` + inactive link to `DimDate`) ensures `As on March 31, 2026` never silently merges with March 2026 monthly flow totals unless explicitly called in a contextual ratio.

### 5.3 Relationship Diagram & Cardinality

```text
                        +--------------------+
                        |      DimDate       |
                        | PK: Date           |
                        | (MonthStart, FY,   |
                        |  IsPartialFY, ...) |
                        +---------+----------+
                                  |
         +------------------------+------------------------+------------------------+
         | 1:* (Single)           | 1:* (Single)           | 1:* (Single)           | 1:* (Single)
         v                        v                        v                        v
+--------------------+   +------------------+   +----------------------+   +----------------------+
|FactMonthlyPayments |   |    FactFrauds    |   |     FactNpciUpi      |   |FactUpiReconciliation |
| FK: report_month   |   | FK: report_month |   | FK: report_month     |   | FK: report_month     |
| FK: metric_code    |   +------------------+   +----------------------+   +----------------------+
+---------+----------+
          | *:1 (Single)
          v
+--------------------+            +----------------------+
|     DimMetric      |            |  FactInfrastructure  |
| PK: metric_code    |            | snapshot_date ->     |
| is_subtotal        |            | DimDate[Date]        |
| is_subset          |            | (1:*, Single, daily  |
| is_alias_duplicate |            |  date key or         |
| has_rbi_equivalent |            |  DimInfraSnapshot)   |
+--------------------+            +----------------------+
```

- **Relationship Direction:** Strictly **Single (`1 -> *`)** from dimension tables to fact tables. **Bi-directional cross-filtering is prohibited** to avoid ambiguity and accidental cross-fact leakage.
- **`DimDate` Grain:** Daily or snapshot-inclusive `Date` column covering `2019-11-01` through `2026-10-31` (monthly `1st` dates + `2026-03-31`), plus `MonthStart`, `MonthLabel`, `FiscalYear` (`FY 2019-20` … `FY 2026-27`), `FiscalYearSort`, `IsCompleteFY` (`FALSE` for `FY 2019-20` and `FY 2026-27`, `TRUE` otherwise).

---

## 6. DAX Measure Inventory

All measures must guard against double-counting (`is_subtotal = 0`, `is_subset = 0`, `is_alias_duplicate = 0`, `metric_code <> "ccil"`), preserve `BLANK()` for missing/legacy-absent data (never `+ 0`), and avoid averaging or summing non-additive ratios (`One-in-X`, `FTS bps`).

### Shared / Executive Measures (Page 1 & Cross-Page)
1. **`Total Payments Volume (Lakh)`**
   - Uses explicit `metric_code = "total_payments"` so `TOTAL_PAYMENTS (B.1..B.6)` is read directly without summing subtotals/subsets or `CCIL (A.1)`.
   ```dax
   Total Payments Volume (Lakh) =
   CALCULATE(
       SUM(FactMonthlyPayments[volume_lakh]),
       DimMetric[metric_code] = "total_payments"
   )
   ```
2. **`Total Payments Value (Cr)`**
   ```dax
   Total Payments Value (Cr) =
   CALCULATE(
       SUM(FactMonthlyPayments[value_crore]),
       DimMetric[metric_code] = "total_payments"
   )
   ```
3. **`Latest Month Total Payments Volume (Lakh)`**
   ```dax
   Latest Month Total Payments Volume (Lakh) =
   VAR _MaxDate = MAX(FactMonthlyPayments[report_month])
   RETURN
   CALCULATE(
       [Total Payments Volume (Lakh)],
       DimDate[Date] = _MaxDate
   )
   ```
4. **`Latest Month Total Payments Value (Cr)`**
   ```dax
   Latest Month Total Payments Value (Cr) =
   VAR _MaxDate = MAX(FactMonthlyPayments[report_month])
   RETURN
   CALCULATE(
       [Total Payments Value (Cr)],
       DimDate[Date] = _MaxDate
   )
   ```
5. **`Total Payments Value YoY %`** *(returns `BLANK()` for first 12 months or partial-year mismatches if needed)*
   ```dax
   Total Payments Value YoY % =
   VAR _Curr = [Total Payments Value (Cr)]
   VAR _Prev = CALCULATE([Total Payments Value (Cr)], DATEADD(DimDate[MonthStart], -12, MONTH))
   RETURN
   IF(NOT ISBLANK(_Curr) && NOT ISBLANK(_Prev), DIVIDE(_Curr - _Prev, _Prev), BLANK())
   ```
   *(Note: If `DimDate` is at daily grain with non-contiguous monthly rows, `DATEADD` works best only when `DimDate` is marked as a proper continuous Date table covering every calendar day `2019-11-01` to `2026-10-31`! Document this in Step 2 setup.)*
6. **`UPI Share of Total Volume %`**
   ```dax
   UPI Share of Total Volume % =
   DIVIDE([UPI Volume (Lakh)], [Total Payments Volume (Lakh)])
   ```

### Page 2 — Payment Trends Measures
7. **`Mode Volume (Lakh) [Safe]`** — enforces non-subtotal, non-subset, non-alias, non-CCIL guard unless a single metric is explicitly selected:
   ```dax
   Mode Volume (Lakh) [Safe] =
   IF(
       HASONEVALUE(DimMetric[metric_code]),
       SUM(FactMonthlyPayments[volume_lakh]),
       CALCULATE(
           SUM(FactMonthlyPayments[volume_lakh]),
           DimMetric[is_subtotal] = 0,
           DimMetric[is_subset] = 0,
           DimMetric[is_alias_duplicate] = 0,
           DimMetric[metric_code] <> "ccil"
       )
   )
   ```
   *(Wait — note that even leaf categories under `TOTAL_PAYMENTS` vs `Part II` channels must NEVER be summed across `source_part = 'Part I'` and `'Part II'` together! Therefore, add `DimMetric[is_in_total_payments_basket] = 1` or restrict default additive sum to `DimMetric[metric_code] IN {non-overlapping Part I leaf codes}` when unfiltered! Document this explicitly as a critical governance rule in the DAX design.)*
8. **`Mode Value (Cr) [Safe]`** — analogous basket guard preventing summing `Part I` retail rails with `Part II` channels (`mobile_banking`, `internet_banking`, `pos_terminal`, etc.) or `CCIL`.
9. **`Average Ticket Size (INR)`**
   ```dax
   Average Ticket Size (INR) =
   VAR _VolLakh = SUM(FactMonthlyPayments[volume_lakh])
   VAR _ValCr   = SUM(FactMonthlyPayments[value_crore])
   RETURN
   IF(
       HASONEVALUE(DimMetric[metric_code]) && _VolLakh > 0,
       DIVIDE(_ValCr * 100, _VolLakh),
       BLANK()
   )
   ```
   *(Check math: `1 crore = 10,000,000 INR`; `1 lakh = 100,000 txns`; `10,000,000 / 100,000 = 100`. So `100 * value_crore / volume_lakh = exact INR per transaction`!)*
10. **`CTS Paper Share of Total Volume %`**
    ```dax
    CTS Paper Share of Total Volume % =
    DIVIDE(
        CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[metric_code] = "cts"),
        [Total Payments Volume (Lakh)]
    )
    ```
11. **`PPI Derived Volume Indicator (Lakh)`** *(strictly isolated optional reference measure for Sept 2023)*
    ```dax
    PPI Observed or Derived Volume (Lakh) =
    IF(
        MAX(FactMonthlyPayments[is_derived_value]) = 1,
        MAX(FactMonthlyPayments[derived_volume_lakh]),
        SUM(FactMonthlyPayments[volume_lakh])
    )
    ```
    *(Must NEVER replace `[Mode Volume (Lakh) [Safe]]` silently; reserved solely for an explicit derived-toggle tooltip or audit card.)*

### Page 3 — UPI Analytics Measures
12. **`UPI Volume (Lakh)`**
    ```dax
    UPI Volume (Lakh) =
    CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[metric_code] = "upi")
    ```
13. **`UPI Value (Cr)`**
    ```dax
    UPI Value (Cr) =
    CALCULATE(SUM(FactMonthlyPayments[value_crore]), DimMetric[metric_code] = "upi")
    ```
14. **`UPI Avg Ticket Size (INR)`**
    ```dax
    UPI Avg Ticket Size (INR) =
    DIVIDE([UPI Value (Cr)] * 100, [UPI Volume (Lakh)])
    ```
15. **`NPCI UPI Volume (Mn)`** = `SUM(FactNpciUpi[volume_mn])`
16. **`NPCI UPI Value (Cr, Assumed)`** = `SUM(FactNpciUpi[value_crore])`
17. **`NPCI Live Banks (Latest / Peak)`** = `MAX(FactNpciUpi[live_banks_count])` *(strictly `MAX` or `LASTNONBLANKVALUE`, never `SUM` across months!)*
18. **`NPCI vs RBI Value Diff (Cr)`** = `SUM(FactUpiReconciliation[npci_minus_rbi_val_crore])` *(non-null only when `RBI` overlaps, i.e., `Sep 2025`, `Oct 2025`)*

### Page 4 — Infrastructure Measures
19. **`Infra Stock (Lakh)`** — enforces leaf guard unless a single `item_code` is selected so `ATM Total (1)` is never added to `On-site (1.1)` + `Off-site (1.2)` + `WLAs (1.3)` or `PoS Total (2)` to `2.1` + `2.2`:
    ```dax
    Infra Stock (Lakh) =
    IF(
        HASONEVALUE(FactInfrastructure[item_code]),
        SUM(FactInfrastructure[infra_count_lakh]),
        CALCULATE(
            SUM(FactInfrastructure[infra_count_lakh]),
            FactInfrastructure[is_subtotal] = 0
        )
    )
    ```
    *(Even better: enforce `HASONEVALUE(FactInfrastructure[snapshot_date])` as well so point-in-time stocks are NEVER summed across different snapshot dates!)*
    ```dax
    Infra Stock at Snapshot (Lakh) =
    IF(
        HASONEVALUE(FactInfrastructure[snapshot_label]) && HASONEVALUE(FactInfrastructure[item_code]),
        SUM(FactInfrastructure[infra_count_lakh]),
        BLANK()
    )
    ```
20. **`UPI QR Stock (Lakh)`** = `CALCULATE([Infra Stock at Snapshot (Lakh)], FactInfrastructure[item_code] = "6")`
21. **`PoS Terminal Stock (Lakh)`** = `CALCULATE([Infra Stock at Snapshot (Lakh)], FactInfrastructure[item_code] = "2")`
22. **`Total ATM & CRM Stock (Lakh)`** = `CALCULATE([Infra Stock at Snapshot (Lakh)], FactInfrastructure[item_code] = "1")`
23. **`Infra YoY Growth (Oct 2025 to Oct 2026) %`** — explicitly compares `2026-10-01` vs `2025-10-01` for `FactInfrastructure`.
24. **`Contextual Monthly Txns per UPI QR`** *(labeled strictly as contextual stock-vs-flow indicator)*
    ```dax
    Contextual Monthly Txns per UPI QR =
    VAR _Snap = SELECTEDVALUE(FactInfrastructure[snapshot_date])
    VAR _QR   = CALCULATE(SUM(FactInfrastructure[infra_count_lakh]), FactInfrastructure[item_code] = "6")
    VAR _UPI  = CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[metric_code] = "upi", DimDate[Date] = _Snap)
    RETURN
    IF(NOT ISBLANK(_QR) && NOT ISBLANK(_UPI) && _Snap <> DATE(2026, 3, 31), DIVIDE(_UPI, _QR), BLANK())
    ```
    *(Notice the guard `_Snap <> DATE(2026, 3, 31)` so the `as_on_date` `2026-03-31` snapshot never mismatches `2026-03-01` monthly flow unless mapped explicitly to `March 2026`!)*

### Page 5 — Fraud Analytics Measures
25. **`Fraud Cases (Lakh)`** = `SUM(FactFrauds[fraud_volume_lakh])`
26. **`Fraud Value (Cr)`** = `SUM(FactFrauds[fraud_value_crore])`
27. **`Latest One-in-X Fraudulent`** *(point-in-time / selected month only — never summed across months)*
    ```dax
    Latest One-in-X Fraudulent =
    VAR _MaxMonth = MAX(FactFrauds[report_month])
    RETURN
    CALCULATE(MAX(FactFrauds[one_in_x_fraudulent]), FactFrauds[report_month] = _MaxMonth)
    ```
28. **`Latest FTS (bps)`** *(point-in-time / selected month only — never summed across months)*
    ```dax
    Latest FTS (bps) =
    VAR _MaxMonth = MAX(FactFrauds[report_month])
    RETURN
    CALCULATE(MAX(FactFrauds[fts_bps]), FactFrauds[report_month] = _MaxMonth)
    ```
29. **`Fraud Cases YoY %`** *(for monthly/FY comparison, returns `BLANK()` when prior year is missing)*
30. **`Provisional Status Label`** = `IF(MAX(FactFrauds[is_provisional]) = 1, "Provisional (RBI Latest Release)", "Finalized / Historical")`

---

## 7. Exact Colour Palette & Design System

Every page, card, visual, border, and typography token adheres strictly to the approved dark theme:

| Purpose | Colour Name | Hex Code | Usage Rules |
|---|---|---|---|
| Main Background | Dark Navy | `#0B1220` | Report canvas wallpaper (`100%` opacity) across all 5 pages |
| Card Background | Dark Blue | `#151F32` | KPI cards, slicer panels, chart containers, table headers |
| Secondary Surface | Slate Navy | `#1E293B` | Left navigation rail, hover states, alternating table rows, tooltip cards |
| Primary Accent | Cyan | `#38BDF8` | Primary series (`UPI`, `Total Volume`, active page button border/text) |
| Secondary Accent | Blue | `#3B82F6` | Secondary series (`Total Value`, `NEFT`/`PoS`, bar baselines) |
| Highlight Accent | Purple | `#A78BFA` | Callout trend lines (`Avg Ticket Size`, `FTS bps`, `UPI QR` highlight) |
| Positive Indicator | Green | `#34D399` | Positive YoY KPI delta badges, growth bars, reconciled/verified check status |
| Main Text | Crisp White | `#F8FAFC` | Page titles, KPI callout values, chart titles, active slicer text |
| Secondary Text | Light Grey | `#94A3B8` | Axis labels, subtitles, governance footnotes, inactive navigation labels |
| Borders & Dividers | Slate | `#334155` | `1px` card outlines (`8px` corner radius), subtle horizontal gridlines, divider lines |

### Typography & Layout Rules
- **Font Family:** `Segoe UI` (native Power BI font — zero rendering drift across Windows machines).
- **Page Title:** `20 pt Bold`, `#F8FAFC`; **Page Subtitle / Governance Line:** `10 pt Regular`, `#94A3B8`.
- **KPI Value:** `24–28 pt Bold`, `#F8FAFC`; **KPI Label:** `10 pt Semibold`, `#94A3B8`; **Delta / Status Badge:** `10 pt Semibold`, `#34D399` (positive) or `#A78BFA` / `#94A3B8` (provisional/neutral).
- **Visual Container Chrome:** Background `#151F32`, Border `1px solid #334155`, Corner Radius `8 px`, Padding `12 px`, Visual Title `12 pt Semibold #F8FAFC`, Subtitle `9 pt Regular #94A3B8`.
- **Accessibility & Contrast:** High contrast (`#F8FAFC` on `#0B1220` and `#151F32` exceeds `14:1` WCAG AAA). Avoid red/green-only reliance — pair colors with clear labels, data markers, and icons.
- **Note on Alert / Negative Highlight:** Only the 10 approved palette hex codes above are assigned here; `#A78BFA` (Purple) and `#94A3B8` (Light Grey) serve for caution/provisional callouts unless an explicit alert color is approved in Open Decisions.

---

## 8. Filters, Navigation & Interactions

1. **Navigation Architecture:**
   - Dedicated **Left Sidebar Navigation (`160 px` wide, `#1E293B`)** with 5 Power BI Page Navigation buttons (`Overview`, `Payment Trends`, `UPI Analytics`, `Infrastructure`, `Fraud Analytics`) styled with active-page cyan left indicator (`#38BDF8`).
   - Top-right **Info / Data Governance Bookmark Button (`?`)** opening a sleek overlay card summarizing source cutoff dates, partial-year warnings, `CCIL` isolation, and `Oct 2026` provisional flags.
2. **Global vs. Local Slicers:**
   - **Synced Global Slicers (Pages 1, 2, 3, 5):** `DimDate[FiscalYear]` dropdown and `DimDate[MonthStart]` between-range slider (synced via Power BI *Sync Slicers* pane; deliberately **NOT** synced to Page 4 `Infrastructure` because Infrastructure uses discrete `snapshot_label` stock snapshots rather than continuous monthly ranges).
   - **Page-Specific Slicers:**
     - Page 2: `DimMetric[Category]` & `DimMetric[InstrumentDisplay]`
     - Page 3: `Scope Toggle` (`84-Month Extended` vs `FY 2025-26 NPCI`)
     - Page 4: `Snapshot Label` & `Leaf Items vs Subtotals`
     - Page 5: `Provisional Flag` (`Include Provisional` vs `Finalized Only`)
   - **Clear All Slicers Button:** Placed consistently in the top-right slicer bar on every page using Power BI's native *"Clear all slicers"* action.
3. **Cross-Filtering Rules (`Edit Interactions`):**
   - **Card KPIs:** Turn OFF incoming cross-filtering from decorative cards; allow date/category slicers only.
   - **Mode / Bar Charts -> Trend Charts:** Set to **Filter** (not Highlight) on multi-line/combo visuals so uncluttered lines render cleanly.
   - **Reconciliation & Audit Tables:** Set interactions to **None** or **Filter** carefully so clicking an NPCI row does not accidentally distort multi-year KPIs.
4. **Custom Tooltips (`Report Page Tooltip`):**
   - Hovering over monthly payment points displays: `report_month`, `source_part`, `report_release`, `is_provisional`, `is_derived_value`, and `value_crore_exact` / `volume_lakh_exact` string provenance.
   - Hovering over fraud points displays `fts_raw`, `one_in_x_fraudulent`, `is_provisional`, and `label_was_corrected` (`Jauuary 2025` note where applicable).

---

## 9. Data Governance & Limitations

These non-negotiable guardrails carry straight over from the SQLite database design, Tier 1–3 SQL reports, and Python EDA into Power BI:

1. **No Zero-Imputation of NULLs:** Legacy `ecs_credit` and `ecs_debit` (`has_rbi_equivalent = 0`) remain `NULL`/`BLANK()` for `August–October 2026`. Observed `September 2023` PPI volume (`ppi_txn`) remains `NULL` in base measures; the derived `614,316,238` (`6,143.16238 lakh`) value is isolated in `derived_volume_lakh` with `is_derived_value = 1`.
2. **Preventing Double-Counting:**
   - `TOTAL_PAYMENTS` (`B.1..B.6`) already equals `RTGS (B.1)` + `Retail Payments (B.2..B.6)`. Never sum `TOTAL_PAYMENTS` with its constituent rails.
   - `CCIL (A.1)` sits outside `TOTAL_PAYMENTS`; never add `CCIL` into `TOTAL_PAYMENTS`.
   - `aeps_micro_atm` has `is_alias_duplicate = 1` across all `84` months; never include it alongside `micro_atm_aeps`.
   - `Part II` channels (`mobile_banking`, `internet_banking`, `pos_terminal`, etc.) overlap across underlying rails (`UPI`, `IMPS`, `Cards`, `NEFT`); never add `Part II` channel totals to `Part I` payment systems totals.
   - `Part III` infrastructure subtotals (`item_code IN ('1','2','3')`) must never be summed with their leaf children (`1.1..1.3`, `2.1..2.2`, `3.1..3.2`).
3. **Stock vs. Flow Separation:** `FactInfrastructure` counts (`lakh` terminals/cards/QR codes) are point-in-time stocks at `6` discrete snapshots (`as_on_date = 2026-03-31` plus `5` monthly points). They are never added over time, never interpolated across `Nov 2025 – Jul 2026`, and any ratio against monthly flow (`Page 4`) must carry the disclaimer *"Contextual Stock-to-Flow Indicator — Not Direct Utilization Rate"*.
4. **Provisional Data & Release Awareness:** `August–October 2026` RBI metrics (`is_provisional = 1`) and `rbi_psi_channels` revisions between September and October releases (`Mobile +₹32.86 Cr`, `Intra-bank +₹1.12 Cr`, `Inter-bank +₹31.74 Cr`) are explicitly flagged; Power BI imports the **latest-release views** (`v_rbi_latest_*`) so September and October releases are never double-counted.
5. **Partial Fiscal Years:** `FY 2019-20` (`5` months: `Nov 2019 – Mar 2020`), `FY 2022-23` Fraud (`7` months: `Sep 2022 – Mar 2023`), and `FY 2026-27` (`7` months: `Apr 2026 – Oct 2026`) must always carry `IsCompleteFY = FALSE` visual styling/labels so users never mistake partial totals for yearly contractions.
6. **NPCI Scope & Currency Caveats:** `npci_upi_monthly` covers `12` months (`Apr 2025 – Mar 2026`); `value_currency_assumed = 1` (`INR crore (assumed)`) must stay visible; `live_banks_count` indicates participating banks on UPI, not unique end-users; tiny NPCI-vs-CSV/RBI gaps (`-0.06` to `0.00 lakh`, `-0.03` to `0.00 crore`) are rounding precision bounds, never added together.
7. **Aggregate-Only Data & No Causal Claims:** All tables are national monthly/snapshot aggregates. Visual captions must avoid individual-user claims, causal statements on fraud spikes, or treating statistical IQR/Z-score peaks as confirmed fraud events.
8. **Typo Preservation:** `Jauuary 2025` is preserved in source audit fields while visuals use `month_label_corrected = 'January 2025'` with `label_was_corrected = 1` audit visibility.

---

## 10. Technical Implementation Approach (Windows-Friendly, Free Tools Only)

### 10.1 Connectivity Reality Check (Verified Workspace Environment)
- An inspection of the local Windows environment (`Get-OdbcDriver`) confirmed that **no SQLite ODBC driver (`SQLite3 ODBC Driver`) is currently installed**. Only built-in Microsoft Text/CSV and Microsoft Excel ODBC drivers exist.
- Meanwhile, the SQLite database is `2.76 MB` (`2,760,704 bytes`) and all 12 prepared CSVs total `1.96 MB` (`1,960,239 bytes`), making Power BI **Import Mode** completely lightweight for any standard Windows laptop.

### 10.2 Recommended Data Connection Options for Step 2
| Option | How It Works | Pros | Cons / Requirement |
|---|---|---|---|
| **Option A — Reproducible SQLite View Export Layer (Recommended Default)** | A small deterministic Python script reads `bharat_digital_payments.db` (`mode=ro`) and exports the exact 6–7 analytical views/model tables into a clean folder (e.g., `powerbi/data_model/*.csv`) with `Date` & strict schema types; Power BI Desktop imports via native CSV connector (`Folder` / `Csv.Document`) with zero third-party drivers. | Zero admin/driver installs; 100% reproducible from SQLite views (`v_monthly_payments_extended`, `v_rbi_latest_*`, etc.); works offline on any Windows Power BI Desktop installation. | Adds a read-only refresh export step (`python src/export_powerbi_views.py`) whenever SQLite updates (database is already static/finalized). |
| **Option B — Direct SQLite ODBC Connection** | Install the free 64-bit `SQLite3 ODBC Driver` (`ch-werner.de`), create a User DSN pointing to `data/database/bharat_digital_payments.db`, and connect Power BI Desktop directly via `Get Data -> ODBC`. | Direct live query/import from `.db` without intermediate view CSVs. | Requires installing an external third-party Windows ODBC driver before Power BI refresh works on another machine. |

### 10.3 Artifact Format & Theme Automation
- **Power BI Theme JSON (`powerbi/themes/bharat_dark_theme.json`):** Generate a validated Power BI custom theme JSON encoding all 10 hex colors (`#0B1220` canvas, `#151F32` cards, `#38BDF8`/`#3B82F6`/`#A78BFA`/`#34D399` data colors, `#F8FAFC`/`#94A3B8`/`#334155` typography/borders) so every page matches automatically on import.
- **File Format Choice:** Either **`.pbix`** (single binary Power BI Desktop file for immediate opening/screenshots) or **`.pbip`** (Power BI Project folder with TMDL/JSON definitions that work natively with Git version control + Desktop opening). *(See Open Decisions below.)*
- **Zero Paid Services:** Uses free **Power BI Desktop** (local Import Mode only — no Power BI Pro/Fabric workspace or paid connectors required) and existing local Python `.venv`.

---

## 11. Validation Strategy

After building the Power BI model and visuals in Step 2, every page and measure will be validated independently against `bharat_digital_payments.db` and the verified Tier 1–3 SQL / Python EDA reports:

| Check Category | Exact Verification Test | Source Benchmark |
|---|---|---|
| **1. Row Counts & Grain** | Confirm Power BI Model table counts match SQLite (`FactMonthlyPayments = 4,782`, `FactFrauds = 50`, `FactInfrastructure = 78`, `FactNpciUpi = 12`, `FactUpiReconciliation = 12`). | `docs/sqlite_database_design.md` |
| **2. Numeric Parity (Tier 1–3 SQL Match)** | Cross-check sample monthly & FY KPIs (`Oct 2026` total payments, `UPI` share, `FY 2025-26` totals, `Oct 2026` infrastructure & fraud metrics) against `reports/tier1_sql_analysis_report.md` and `tier2_sql_analysis_report.md` to confirm `0.00` discrepancy. | Tier 1–3 SQL Reports |
| **3. Double-Counting Guardrails** | Verify unfiltered Page 1/2 totals equal `TOTAL_PAYMENTS`, NEVER `TOTAL_PAYMENTS + CCIL`, NEVER include `aeps_micro_atm` (`is_alias_duplicate = 1`), NEVER combine `Part I` and `Part II`, and NEVER sum `Part III` parent subtotals with leaf items. | Tier 3 Q7.3 Governance Audit |
| **4. NULL & Derived Preservation** | Confirm `ecs_credit` and `ecs_debit` render blank (`BLANK()`) for `Aug–Oct 2026` (`not 0`), and `Sept 2023 PPI` observed volume renders blank while derived value remains isolated. | `reports/csv_preparation_report.md` |
| **5. Ratio Non-Additivity** | Confirm `One-in-X` and `FTS (bps)` cards/tables display month-level values (never `SUM` across months) and `NPCI Live Banks` uses `MAX`/latest month (never `SUM`). | `docs/sql_analysis_plan.md` |
| **6. Theme & Visual Inspection** | Verify all 5 pages apply the `#0B1220` / `#151F32` / `#38BDF8` palette cleanly, zero clipped labels, zero overlapping titles, readable Indian/Lakh/Crore formatting, and partial-FY badges visible. | Section 7 Design Spec |
| **7. Source Integrity** | Re-verify SQLite DB `PRAGMA integrity_check`, 12 processed CSVs, and 4 raw SHA-256 hashes remain 100% unchanged after any export/build step. | Backup & DB Validation |

---

## 12. Recommended Implementation Sequence (Phase 9 — Step 2+)

1. **Step 2A — Confirm Connectivity & Format Decisions:** Confirm Option A (driverless SQLite view CSV export) vs. Option B (SQLite ODBC driver), `.pbip` vs. `.pbix`, and strict 10-color palette rule.
2. **Step 2B — Build Theme & Model Input Assets:** Create `powerbi/themes/bharat_dark_theme.json` and (if Option A is chosen) a reproducible read-only view export script exporting `v_monthly_payments_extended`, `v_rbi_latest_frauds`, `v_rbi_latest_infrastructure`, `npci_upi_monthly`, `v_upi_source_reconciliation`, and optional `v_rbi_latest_payment_systems` (`FY 2025-26`) without modifying `.db` or `data/processed/`.
3. **Step 2C — Semantic Model & `DimDate` / `DimMetric` Setup:** Build Power BI tables, single-direction `1:*` relationships, sort-by columns (`FiscalYearSort`, `SnapshotSort`), and hidden technical foreign keys.
4. **Step 2D — Implement & Unit-Test DAX Measures:** Create structured Measure Tables (`_Measures_Payments`, `_Measures_UPI`, `_Measures_Infra`, `_Measures_Fraud`), format strings, and verify parity against Tier 1–3 SQL query outputs.
5. **Step 2E — Author 5 Report Pages & Tooltips:** Build the shared dark template (sidebar nav + header + synced slicers), Page 1–5 KPIs/charts, governance info modal bookmark, and custom hover tooltips.
6. **Step 2F — End-to-End Validation & Documentation:** Execute the Section 11 checklist, inspect rendered pages visually, document final Power BI artifacts and DAX notes in `reports/powerbi_dashboard_report.md`, and verify raw/processed/DB hashes remain untouched.

---

## Open Decisions Requiring User Confirmation Before Step 2

1. **SQLite Connectivity Mode (Section 10):** Should Step 2 use **Option A (Recommended)** — a deterministic read-only export of the SQLite analytical views into `powerbi/data_model/` so Power BI Desktop opens anywhere with zero third-party ODBC driver installs — or **Option B** (installing the free 64-bit `SQLite3 ODBC Driver` to connect Power BI directly to `bharat_digital_payments.db`)?
2. **Power BI Output Format:** Should Step 2 deliver a **`.pbip` (Power BI Project)** folder structure (TMDL/JSON text files, ideal for Git diffs and automated verification, which Power BI Desktop opens directly) alongside/instead of a single **`.pbix`** binary file? *(Note: Power BI Desktop creates `.pbix` interactively in GUI unless `.pbip` definition files are authored and saved as `.pbix` from Desktop.)*
3. **Alert/Negative Accent Policy on Page 5 & YoY Deltas:** Should the dashboard stick **100% strictly to the 10 approved hex codes** (using `#A78BFA` Purple or `#94A3B8` Grey for provisional/spike callouts), or permit a muted amber/coral hex solely for negative YoY / fraud-spike indicators?

