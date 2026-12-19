# Bharat Digital Payments Analytics — Power BI Implementation & Validation Report

**Project:** Bharat Digital Payments Analytics (2019–2026)  
**Primary PBIP Deliverable:** `powerbi/Bharat_Digital_Payments.pbip`  
**Installed Power BI Desktop Verified On:** Microsoft Power BI Desktop (x64) `2.156.951.0` (`I:\Power BI\bin\PBIDesktop.exe`)  
**Safety Backups:**  
- Original project backup: `G:\Data Analytics\Bharat-Digital-Payments-Analytics_backup_2026-12-18`  
- Pre-Step-2 `powerbi/` backup: `G:\Data Analytics\Bharat-Digital-Payments-Analytics_powerbi_backup_2026-12-18_1626`  
- Pre-polish `powerbi/` backup: `G:\Data Analytics\Bharat-Digital-Payments-Analytics_powerbi_backup_2026-12-18_1946` (`24/24` files verified matching prior to visual polish)  
- Pre-portability backup (Phase 10): `G:\Data Analytics\Bharat-Digital-Payments-Analytics_portability_backup_2026-12-19_0115` (`2/2` SHA-256 verified for `src/build_pbip_model.ps1` & `model.bim`)  

---

## 1. Deliverables & Scripts Created

| Artifact | Purpose | Details / Size |
|---|---|---|
| `src/export_powerbi_data.py` | Reproducible read-only SQLite-to-CSV exporter (`mode=ro`) | `6,895` bytes |
| `src/build_pbip_model.ps1` | Configurable Tabular Object Model PBIP/Dataset generator (`-TabularDllPath`, `$env:PBI_TABULAR_DLL`, registry/standard auto-detection; `-DataModelDir`, `-UsePlaceholderDataModelDir`) | Generates `model.bim` (`DataModelDir` M parameter + 8 parameterized partitions), `.pbip`, `definition.pbism`, `definition.pbir`, `.platform`, `.pbi/editorSettings.json` |
| `src/build_pbip_report.py` | Initial reproducible PBIR-Legacy (`5.66`) 5-page report & theme generator (pre-polish layout; **do not re-run over polished `report.json`** as it does not include post-polish edits) | Generates initial `BharatDarkTheme.json` & pre-polish `report.json` |
| `powerbi/data_model/*.csv` | 6 SQLite analytical views/table exports + `export_manifest.csv` | UTF-8 CSVs preserving NULLs as empty strings |
| `powerbi/Bharat_Digital_Payments.pbip` | Editable Power BI Project entry point (no `.pbix` binary exported) | References `Bharat_Digital_Payments.Report` & `Bharat_Digital_Payments.Dataset` |
| `powerbi/Bharat_Digital_Payments.Dataset/` | Semantic model (`model.bim`, `1606`) + verified cached VertiPaq store (`.pbi/cache.abf`) | `10` tables, `7` relationships, `71` DAX measures; `cache.abf = 551,435` bytes |
| `powerbi/Bharat_Digital_Payments.Report/` | 5-page dark-theme dashboard report (`report.json` updated directly during visual polish; `BharatDarkTheme.json`) | `5` pages (`23` containers on Page 1; `24` each on Pages 2–5 = `119` containers), `107` visual bindings, `0` foreground card overlaps, strictly `10` approved colors |
| `powerbi/verification/after/` | Final post-polish verification captures (`after_p1.png`–`after_p5.png`) | Preserved desktop screenshots of all `5` polished pages |

---

## 2. SQLite-to-CSV Export Layer (`powerbi/data_model/`)

Generated deterministically from `data/database/bharat_digital_payments.db` in read-only URI mode (`?mode=ro`) via `src/export_powerbi_data.py`:

| Source Object | Type | Output CSV | Rows | Columns | NULL Cells Preserved | SHA-256 |
|---|---|---|---:|---:|---:|---|
| `v_monthly_payments_extended` | View | `v_monthly_payments_extended.csv` | `4,782` | `25` | `20,193` | `840D6171BB78D469394D39A6D8829C96784895590EA5B783932CE2B38EE09C83` |
| `v_rbi_latest_frauds` | View | `v_rbi_latest_frauds.csv` | `50` | `25` | `0` | `A0B9CA453EDAD57CD580DD6DDD8EB5285840D8679A0144417D2AED606ECBDBD8` |
| `v_rbi_latest_infrastructure` | View | `v_rbi_latest_infrastructure.csv` | `78` | `23` | `60` | `1226DDDBAEB536A0E40D7A4A09C70943A9A91E698D28B139188ACE1254B87768` |
| `npci_upi_monthly` | Table | `npci_upi_monthly.csv` | `12` | `28` | `9` | `40B68EEC812AFA01580FC9C8F605B2969CB528AD95720BB4FECE4FDC1A412D75` |
| `v_upi_source_reconciliation` | View | `v_upi_source_reconciliation.csv` | `12` | `26` | `70` | `40D39D1AB7FCF5975B6F1A688B026F3E32B868F923A57B295BAEC5A8AC180D93` |
| `v_rbi_latest_payment_systems` | View | `v_rbi_latest_payment_systems.csv` | `240` | `32` | `340` | `4ABFED84D8209B7798E9454F66A276A42FBDF0E039B17F9C3233CA24B894EF90` |

**Export Integrity Verified:** `100% PASS` across row counts, schema columns, SQL `NULL` counts, and unique business keys (`dup_keys = 0` on all 6 exports). Note that `v_rbi_latest_channels` and `v_rbi_latest_international` were omitted to avoid duplicate overlapping exports. Sequential query evaluation (`"parallelQueryLoading": false` in `.pbi/editorSettings.json`) prevents Mashup evaluation conflicts across shared CSV paths.

---

## 3. Semantic Model, Relationships & Governance

Built programmatically with Microsoft's Tabular Object Model (`compatibilityLevel = 1606`, `Import` mode):

### Model Tables (`10` Tables)
- **`DimDate`** (`2,557` daily calendar rows, `2019-11-01` to `2026-10-31`, `DataCategory = Time`, includes `MonthStart`, `FiscalYear`, `IsCompletePaymentFY`, `IsCompleteFraudFY`, `PaymentFYStatus`, `FraudFYStatus`).
- **`DimMetric`** (`57` unique `metric_code` rows derived from `v_monthly_payments_extended`, adding `rbi_source_part`, `is_total_payments_leaf`, and `is_part1_leaf`).
- **`DimInfraSnapshot`** (`6` discrete point-in-time RBI acceptance snapshots sorted chronologically via `snapshot_sort`, adding `snapshot_axis_label` `2025-09 .. 2026-10`).
- **`FactMonthlyPayments`** (`4,782` rows — extended 84-month monthly payment flow grain `(report_month, metric_code)`, preserving exact text columns, paise, NULL legacy ECS after Jul 2026, Sept 2023 PPI derived flag separation, and `ProvisionalStatus`).
- **`FactFrauds`** (`50` rows — `Sep 2022 – Oct 2026`, preserving `raw_month_label = 'Jauuary 2025'` alongside `month_label_corrected = 'January 2025'`, `fts_raw`, `one_in_x_fraudulent`, `ProvisionalStatus`).
- **`FactInfrastructure`** (`78` rows — `6` snapshots × `13` items, adding `ItemHierarchyRole` and `display_item_name` separating `PPI Cards` vs `Debit/Credit Cards`).
- **`FactNpciUpi`** (`12` rows — `Apr 2025 – Mar 2026` with `live_banks_count` non-additive and `value_currency_assumed = 1`).
- **`FactUpiReconciliation`** (`12` rows — aligned 3-way `NPCI` vs `CSV` vs `RBI` comparison).
- **`RefRbiFyPaymentSystems`** (`40` official `FY 2025-26` RBI Part I aggregate rows filtered `period_type = "fiscal_year"`, kept **intentionally disconnected** from monthly `DimDate`).
- **`_Measures`** (`71` organized DAX measures across `6` display folders: `01 Executive & Payments`, `02 Payment Modes`, `03 UPI & NPCI`, `04 Infrastructure`, `05 Frauds`, `06 Governance & Parity`).

### Relationships (`7` Single-Direction `*:1` Relationships)
1. `FactMonthlyPayments[report_month]` → `DimDate[Date]` (**Active**, `OneDirection`)
2. `FactMonthlyPayments[metric_code]` → `DimMetric[metric_code]` (**Active**, `OneDirection`)
3. `FactFrauds[report_month]` → `DimDate[Date]` (**Active**, `OneDirection`)
4. `FactNpciUpi[report_month]` → `DimDate[Date]` (**Active**, `OneDirection`)
5. `FactUpiReconciliation[report_month]` → `DimDate[Date]` (**Active**, `OneDirection`)
6. `FactInfrastructure[snapshot_label]` → `DimInfraSnapshot[snapshot_label]` (**Active**, `OneDirection`)
7. `FactInfrastructure[snapshot_date]` → `DimDate[Date]` (**Inactive**, `OneDirection` — prevents multiple active date paths and isolates point-in-time stock from monthly flow slicers)

---

## 4. Five Dashboard Pages & Strict 10-Colour Dark Theme

All 5 pages (`1280 × 720`, Fit-to-Page; `119` total containers and `107` visual column/measure bindings: `23` containers on Page 1 and `24` each on Pages 2–5) share a `#1E293B` left navigation rail, 5 transparent click-through `PageNavigation` buttons, governance guardrails card, synced `GlobalFiscalYearSync` slicer (Pages `1, 2, 3, 5` ONLY; omitted from Page `4`), 4 KPI cards (`labelDisplayUnits = None` preserving Indian `Lakh` / `₹ Cr` / `%` units), and non-overlapping visual cards strictly using ONLY the 10 approved hex codes (`#0B1220`, `#151F32`, `#1E293B`, `#38BDF8`, `#3B82F6`, `#A78BFA`, `#34D399`, `#F8FAFC`, `#94A3B8`, `#334155`):

1. **`1. Executive Overview` (`23` visual containers):** Latest Total Volume (`2,95,002.92 Lakh`), Latest Total Value (`₹3,38,89,837.17 Cr`), Latest UPI Share (`86.33%` using `TOTAL_PAYMENTS` (`B.1..B.6`) as denominator — intentionally distinct from `86.46%` on `TOTAL_DIGITAL` excluding paper `CTS B.6` in SQL Tier 1 `Q1.1`), Latest Fraud Value (`₹599.25 Cr`); 84-month combo trajectory; non-overlapping 20-leaf pillar breakdown; Fiscal Year value & matched-month YoY % combo (preserving partial `FY 2019-20` & `FY 2026-27` context).
2. **`2. Payment Trends` (`24` visual containers):** Total Retail Volume, isolated `CCIL (A.1)` value, `CTS` paper share, safe ticket size (`₹15,369.45`); monthly volume trend by payment category; Volume-vs-Value bubble scatter; `CTS` paper vs. legacy `ECS` (terminating cleanly as `BLANK()` in `Aug 2026`); instrument performance & governance matrix.
3. **`3. UPI Analytics` (`24` visual containers):** Latest UPI Volume (`2,54,666.92 Lakh`), Value (`₹31,52,929.44 Cr`), Avg Ticket Size (`₹1,238.06`), Peak NPCI Live Banks (`705` — participating banks ≠ users); 84-month UPI volume vs. ticket compression combo; NPCI FY 2025-26 volume vs. live banks combo (`INR crore assumed`); chronological `UPI QR` stock snapshots; chronological 3-way UPI reconciliation table.
4. **`4. Infrastructure` (`24` visual containers):** Latest `UPI QR` (`10,086.94 Lakh`), `PoS Terminals` (`107.12 Lakh`), `ATM & CRM` (`2.52 Lakh`), `Credit/Debit Ratio` (`0.1217`); discrete snapshot grouped column charts for digital & physical leaf acceptance stock (`PPI Wallets`/`PPI Cards` disambiguated; zero interpolation across `Nov 25–Jul 26`); Oct 2025 vs. Oct 2026 YoY horizontal bars; contextual stock-vs-flow table (`As on March 2026` excluded cleanly via `TREATAS`).
5. **`5. Fraud Analytics` (`24` visual containers):** Latest Fraud Cases (`4.130 Lakh`), Fraud Value (`₹599.25 Cr`), `One-in-X` (`72,693.13`), `FTS` (`0.1750 bps`); 50-month count & value combo; `One-in-X` & `FTS (bps)` intensity combo (non-additive single-month guards); FY fraud value & matched-month YoY %; full fraud governance & provenance table (`Jauuary 2025` raw label preserved).

---

## 5. End-to-End Power BI Desktop Validation Results (Initial Step 2 Build)

Tested in `I:\Power BI\bin\PBIDesktop.exe` (`2.156.951.0`) against live Analysis Services (`msmdsrv.exe`) & `Microsoft.PowerBI.AdomdClient.dll` prior to the visual-polish pass and Phase 10 path-portability update (historical machine paths recorded here were subsequently replaced in `model.bim` and `src/build_pbip_model.ps1` — see Section 7):

- **Model Build & Static Checks (`src/build_pbip_report.py`):** `107` visual column/measure bindings verified against `model.bim`; `5` pages, `119` visual containers, `0` overlapping foreground containers, `100%` approved 10-color palette (`PASS`).
- **Live Data Refresh in Power BI Desktop:** `ALL_PARTITIONS_READY = True (notReady = 0)` across all `10` tables (`PASS`).
- **Visual Rendering Across All 5 Pages:** `PAGE 1..5 ERR_TEXTS = 0`; live screenshots inspected for all 5 pages confirmed real populated KPI cards, charts, slicers, and chronologically ordered tables (`PASS`).
- **Live VertiPaq DAX Reconciliation vs. SQLite (`bharat_digital_payments.db`):**
  - Row counts: `DimDate=2557`, `DimMetric=57`, `DimInfraSnapshot=6`, `FactMonthlyPayments=4782`, `FactFrauds=50`, `FactInfrastructure=78`, `FactNpciUpi=12`, `FactUpiReconciliation=12`, `RefRbiFyPaymentSystems=40` (`EXACT MATCH`).
  - Key metrics (`Oct 2026` / `Mar 2026`): `TotalPay_Vol_Lakh = 295002.9173`, `TotalPay_Val_Cr = 33889837.1737899`, `UPI_Share = 0.863269157914866`, `Fraud_Val_Cr = 599.25`, `Aug2026_ECS_Vol = BLANK()`, `QR_Lakh = 10086.94443`, `PoS_Lakh = 107.121`, `ATM_Lakh = 2.5229`, `OneInX = 72693.1302421307`, `FTS_bps = 0.175`, `NPCI_Banks = 705` (`EXACT MATCH`).
- **PBIP Persistence & Reopen Verification:** `Bharat_Digital_Payments.Dataset\.pbi\cache.abf` (`551,435` bytes) persisted via `Ctrl+S` -> `"Don't upgrade"`, and reopening `Bharat_Digital_Payments.pbip` loaded all `10` tables with **`NOT_READY_COUNT = 0`** straight from cache (`PASS`).

### Remaining Limitation (`.pbix` Export)
- **Automated `.pbix` export via Win32 File Save As GUI did not complete (`PBIX_CREATED = False`)** due to UI Automation focus instability when interacting with the Windows Common File Dialog (`Save as type: Power BI files (*.pbix)`) over the `File -> Save as` backstage flow. No `.pbix` binary exists in `powerbi/`; rather than fabricating a binary `.pbix` or repeating failing UI loops, the verified editable **PBIP** project (`powerbi/Bharat_Digital_Payments.pbip` with cached `cache.abf`) is the delivered Power BI source and can be saved manually as a `.pbix` file in Power BI Desktop via **File → Save as → `Power BI files (*.pbix)`** if needed.

---

## 6. Post-Implementation Visual-Polish Pass & Final Screenshot Review

After the Step 2 build and numerical validation passed, a single targeted visual-polish pass was applied directly to `powerbi/Bharat_Digital_Payments.Report/report.json`:

- **Pre-Polish Backup & Protected-File Integrity:** Before editing `report.json`, the complete `powerbi/` folder was backed up to `G:\Data Analytics\Bharat-Digital-Payments-Analytics_powerbi_backup_2026-12-18_1946` (`24/24` files verified matching prior to polish). Checking against that backup confirms **zero unintended changes to protected model, DAX, data, theme, or prior verification assets** (`model.bim` stays at `10` tables / `7` relationships / `71` DAX measures; only `report.json`, Power BI Desktop `.pbi/localSettings.json` files, and the newly saved `powerbi/verification/after/` screenshots differ after the pass).
- **Targeted `report.json` Changes (`9` Visual Configurations):** Exactly `9` visual containers in `powerbi/Bharat_Digital_Payments.Report/report.json` had configuration properties updated without altering container coordinates or sizes (`pos_changed = False`, keeping `119` containers, `107` visual bindings, and `0` foreground card overlaps):
  - **Page 1 (`1` visual):** `Volume Contribution by Payment Pillar (Lakh)` (`clusteredBarChart`).
  - **Page 2 (`3` visuals):** `Monthly Volume Trend by Payment Category (Lakh)` (`lineChart`), `Volume vs. Value Positioning (Part I Leaf Rails incl. CCIL)` (`scatterChart`), and `Payment Instrument Performance & Governance Matrix` (`tableEx`).
  - **Page 3 (`1` visual):** `Three-Way UPI Reconciliation: NPCI vs. CSV vs. RBI (FY 2025-26)` (`tableEx`).
  - **Page 4 (`3` visuals):** `Digital Cards, PPIs & UPI QR Stock Across 6 Discrete Snapshots` (`clusteredColumnChart`), `ATM/CRM Breakdown, PoS, Micro-ATM & Bharat QR Stock (Lakh)` (`clusteredColumnChart`), and `Contextual Stock-vs-Flow Reference Table (Not Utilization Rate)` (`tableEx`).
  - **Page 5 (`1` visual):** `Monthly Fraud Governance & Provenance Log` (`tableEx`).
- **Generator Synchronization Note:** `src/build_pbip_report.py` generated the initial pre-polish `report.json` and does **not** automatically include these 9 manual polish updates; do not run `build_pbip_report.py` over `powerbi/Bharat_Digital_Payments.Report/report.json` without first porting the final polish settings.

### Visual Review Findings & Remaining Readability Caveats

Visual polish targeted high-impact label and table legibility issues without altering the dark palette, model structure, or business logic, and **not all readability constraints could be eliminated** within the fixed `1280 × 720` Power BI Desktop canvas. Evidence below distinguishes direct visual inspection performed in this documentation update from prior Phase 9 read-only inspection records:

#### Direct Visual Inspection (`after_p1.png`–`after_p3.png`, Pages 1–3)
- **Page 1 — Executive Overview (`after_p1.png`):** Category labels on *Volume Contribution by Payment Pillar (Lakh)* improved and display in full without truncation (`Retail Credit Transfers` through `Large-Value Payment Systems (FMI)`), with balanced spacing across the 4 KPI cards, 84-month combo chart, and fiscal-year combo chart.
- **Page 2 — Payment Trends (`after_p2.png`):** Despite spacing adjustments, scatter-plot data labels on *Volume vs. Value Positioning (Part I Leaf Rails incl. CCIL)* remain congested in the lower-left cluster, the *Monthly Volume Trend by Payment Category (Lakh)* legend still truncates `Large-Value Payment Systems ...`, and *Payment Instrument Performance & Governance Matrix* uses relatively small text with multi-line wrapping in dense numeric/code columns.
- **Page 3 — UPI Analytics (`after_p3.png`):** All 10 columns of *Three-Way UPI Reconciliation: NPCI vs. CSV vs. RBI (FY 2025-26)* are visible simultaneously without horizontal scrolling, though the table text remains relatively small and the final `2026-03` row sits partially clipped at the bottom edge of the table viewport.

#### Previously Reported Read-Only Visual Inspection (`after_p4.png`–`after_p5.png`, Pages 4–5)
*(Pages 4 and 5 were not independently visually inspected during this documentation update; the findings below are preserved from the Phase 9 read-only final visual inspection record of `after_p4.png` and `after_p5.png`.)*
- **Page 4 — Infrastructure (`after_p4.png`):** Snapshot chart date-axis text (`2026-03 (As on Date)`), some chart legend entries, and one Y-axis label remain truncated, whereas *Contextual Stock-vs-Flow Reference Table (Not Utilization Rate)* shows its columns and rows clearly without horizontal scrolling.
- **Page 5 — Fraud Analytics (`after_p5.png`):** *Monthly Fraud Governance & Provenance Log* displays all columns without horizontal scrolling, but multi-line row wrapping restricts how many months are visible simultaneously and requires vertical scrolling across the `50`-month log.

### Verified Post-Polish Dashboard Screenshots

| Page 1 — Executive Overview | Page 2 — Payment Trends |
| :---: | :---: |
| ![Page 1 — Executive Overview](../powerbi/verification/after/after_p1.png) | ![Page 2 — Payment Trends](../powerbi/verification/after/after_p2.png) |

| Page 3 — UPI Analytics | Page 4 — Infrastructure |
| :---: | :---: |
| ![Page 3 — UPI Analytics](../powerbi/verification/after/after_p3.png) | ![Page 4 — Infrastructure](../powerbi/verification/after/after_p4.png) |

| Page 5 — Fraud Analytics |
| :---: |
| ![Page 5 — Fraud Analytics](../powerbi/verification/after/after_p5.png) |

---

## 7. Power BI Path Portability Improvements (Phase 10)

Following initial build validation, machine-specific local paths were eliminated from committed Power BI artifacts without modifying any DAX, relationships, table schemas, visual layouts, theme colors, or the `9` post-polish report customizations:

- **Historical Path Limitation Replaced:** In the original Step 2 build, `powerbi/Bharat_Digital_Payments.Dataset/model.bim` hardcoded `8` partition paths pointing to `G:\Data Analytics\Bharat-Digital-Payments-Analytics\powerbi\data_model\...`, and `src/build_pbip_model.ps1` hardcoded `I:\Power BI\bin\Microsoft.AnalysisServices.Server.Tabular.dll` (kept preserved in the Section 5 historical test log and backup paths above for audit traceability, and removed from all active code and committed model definitions).
- **`DataModelDir` Power Query Parameter & `8` Parameterized Partitions (`model.bim`):**
  - Added one model-level Power Query M `NamedExpression` (`expressions[0]`) named **`DataModelDir`**, initialized in Git to the neutral template value `"C:\path\to\Bharat-Digital-Payments-Analytics\powerbi\data_model" meta [IsParameterQuery=true, Type="Text", IsParameterQueryRequired=true]`.
  - Updated all `8` CSV table partitions (`DimMetric`, `DimInfraSnapshot`, `FactMonthlyPayments`, `FactFrauds`, `FactInfrastructure`, `FactNpciUpi`, `FactUpiReconciliation`, `RefRbiFyPaymentSystems`) to `File.Contents(Text.TrimEnd(DataModelDir, "\") & "\<csv_filename>")`.
  - All `7` files in `powerbi/data_model/` remain intact and compatible; before refreshing in Power BI Desktop on a local clone, set `DataModelDir` via **Home → Transform data → Edit parameters** (or re-run `.\src\build_pbip_model.ps1`, which defaults to `$PSScriptRoot`-derived `<repo>\powerbi\data_model`).
- **Configurable TOM DLL Discovery (`src/build_pbip_model.ps1`):**
  - `Resolve-TabularDllPath` checks `-TabularDllPath` → `$env:PBI_TABULAR_DLL` → standard install paths (`$env:ProgramFiles`, `${env:ProgramFiles(x86)}`, `$env:LOCALAPPDATA`) → official Power BI Desktop `Installer\InstallPath` and `Uninstall` registry keys → readable `WindowsApps` directories → running `PBIDesktop` processes, throwing an actionable error if missing.
  - Supports `-DataModelDir` and `-UsePlaceholderDataModelDir` (`-PlaceholderDataModelDir`) for generating either local or neutral Git-ready `model.bim` definitions.
- **Portability Verification Summary (Offline Checks Only):**
  - Official TOM `[Microsoft.AnalysisServices.Tabular.JsonSerializer]::DeserializeDatabase(...)` parsed modified `model.bim` cleanly with `10` tables, `7` relationships, `71` measures, `1` `DataModelDir` `NamedExpression`, and all `8` parameterized CSV partitions (`PASS`).
  - `src/build_pbip_model.ps1` parsed with `0` PowerShell syntax errors, auto-detected the TOM DLL cleanly via official Windows installer registry (`AUTO_DETECTED_DLL_OK = True`), honored `$env:PBI_TABULAR_DLL` and `-TabularDllPath` overrides, and showed `0` remaining personal `G:` or `I:\Power BI` strings in either `model.bim` or `src/build_pbip_model.ps1` (`PASS`).
  - Read-only validation against `powerbi/Bharat_Digital_Payments.Report/report.json` confirmed all `107` visual column/measure bindings remain valid without running `build_pbip_report.py`, and SHA-256 hashes of `report.json`, `BharatDarkTheme.json`, PBIP/platform metadata, and all `7` files in `powerbi/data_model/` remained `100%` unchanged (`PASS`).
  - **Note on Desktop Refresh:** Power BI Desktop was **not** opened, refreshed, or resaved during or after this portability update; live Desktop refresh using the parameterized `DataModelDir` placeholder was not re-tested, and `PBIX_CREATED` remains `False`.

