# Bharat Digital Payments Analytics (2019–2026)

A FinTech and digital payments data analytics portfolio project examining the scale, structural shifts, acceptance infrastructure, and reported domestic fraud intensity of India's payment ecosystem across **84 consecutive months (November 2019 – October 2026)** using aggregate statistics published by the Reserve Bank of India (RBI) and the National Payments Corporation of India (NPCI).

All analysis operates strictly on **aggregate monthly, fiscal-year, and snapshot statistics** (not individual transaction-level or user-level records) with explicit source provenance, decimal financial precision, and non-double-counting governance enforced across CSV preparation, SQLite, SQL, Python EDA, and Power BI.

---

## 1. Project Overview & Objectives

1. **Measure Multi-Year Payment Scaling:** Quantify how monthly and fiscal-year payment volumes and values expanded from `FY 2019-20` through `October 2026`, keeping `TOTAL_PAYMENTS` (`RTGS + Retail`), `TOTAL_DIGITAL`, and off-total `CCIL (Section A.1)` wholesale clearing clearly separated.
2. **Compare Payment Rails & Channels:** Evaluate retail credit rails (`UPI`, `NEFT`, `IMPS`, `NACH Credit`, `APBS`, `AePS`), card channels (`Credit` vs. `Debit`, `PoS` vs. `Online`), prepaid instruments (`PPI Wallets` vs. `Cards`), paper clearing (`CTS`), and delivery channels (`Mobile` vs. `Internet`).
3. **Analyze UPI Trajectory & Reconciliation:** Track UPI transaction growth, implied average ticket-size compression, participating bank counts (`FY 2025-26`), and three-way numerical reconciliation (`NPCI` vs. `Compiled CSV` vs. `RBI`).
4. **Track Point-in-Time Acceptance Infrastructure:** Separate point-in-time hardware and QR stock (`UPI QR`, `PoS Terminals`, `ATMs & CRMs`, `Bharat QR`, `Micro ATMs`, `Cards`, `PPIs`) from monthly transaction flows.
5. **Contextualize Reported Domestic Payment Frauds:** Analyze 50 months of domestic payment fraud volume and value (`September 2022 – October 2026`) alongside normalized risk indicators (`One-in-X fraudulent transactions` and `Fraud-to-Payment Value` in `bps`).
6. **Deliver Reproducible Analytics & Interactive BI:** Provide a validated SQLite analytical warehouse (`7` tables, `7` views), `23` SQL business queries across `3` tiers, an executed 10-section Jupyter EDA notebook (`8` exported figures), and a 5-page Power BI Project (`PBIP`).

---

## 2. Business Questions Addressed

The analytical pipeline answers **23 structured business questions** documented in [`docs/sql_analysis_plan.md`](docs/sql_analysis_plan.md) and implemented across [`sql/04_tier1_analysis.sql`](sql/04_tier1_analysis.sql) (Tier 1), [`sql/05_tier2_analysis.sql`](sql/05_tier2_analysis.sql) (Tier 2), and [`sql/06_tier3_analysis.sql`](sql/06_tier3_analysis.sql) (Tier 3):

| Area | Questions | Focus |
|---|---|---|
| **Executive Overview** | `Q1.1` – `Q1.3` | `Oct 2026` vs. `Oct 2025` YoY snapshot, fiscal-year scaling (`FY 2019-20` – `FY 2026-27 YTD`), cross-domain scorecard |
| **Digital Payment Growth** | `Q2.1` – `Q2.4` | `84`-month rolling momentum, exact integer-paise (`value_paise`) fiscal totals, `CCIL`/`RTGS` vs. Retail split, `CTS` & legacy `ECS` decline |
| **UPI Analytics** | `Q3.1` – `Q3.3` | `84`-month UPI share & ticket compression, `USSD` (`*99#`) subset share, `FY 2025-26` NPCI live banks vs. scale |
| **Payment Mode Comparison** | `Q4.1` – `Q4.4` | Retail credit rails, Credit vs. Debit & `PPI` mix shifts, Part II `Mobile` vs. `Internet` & cash withdrawals, `Aug–Oct 2026` international spend |
| **Payment Infrastructure** | `Q5.1` – `Q5.3` | Issued Card & `PPI` stock (`6` snapshots), acceptance hardware vs. QR growth YoY, contextual stock-vs-flow ratios |
| **Fraud Analytics** | `Q6.1` – `Q6.3` | `50`-month fraud volume/value trajectory, `One-in-X` & `FTS (bps)` intensity ratios, frauds vs. digital payment growth context |
| **Source & Governance Audits** | `Q7.1` – `Q7.3` | `FY 2025-26` 3-way `NPCI`/`CSV`/`RBI` reconciliation, `Sep`→`Oct 2026` RBI release revision audit, `NULL`/alias/derived/formula governance audit |

---

## 3. Dataset Sources & Provenance

All four original source workbooks/CSVs live locally in `data/raw/` (excluded from Git tracking via `.gitignore` and preserved unmodified against a SHA-256 verified backup):

| Raw Source File | Format | Coverage | Provenance & Scope Notes |
|---|---|---|---|
| `payments-monthly.csv` | CSV (`81 × 115`) | `2019-11-01` – `2026-07-01` (`81` months) | **Third-party compilation** of RBI payment indicators (`57` volume/value metric pairs). Unlabeled headers verified empirically as `1` txn and `₹1`; cross-checked against official RBI sheets (`Sep 2025`, `Oct 2025`, `FY 2025-26`). |
| `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` | Excel (`.XLSX`) | Parts I–III (`FY 2025-26`, `Sep 2025`, `Mar 2026`, `Aug–Sep 2026`); Part IV (`Aug–Sep 2026`); Part V (`Sep 2022–Sep 2026`) | **Official RBI** *Payment System Indicators* (`September 2026` release, sheet `September 2026`). `188` formula cells (`0` missing cached values); all figures flagged **provisional** by RBI (`is_provisional = 1`). |
| `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` | Excel (`.XLSX`) | Parts I–III (`FY 2025-26`, `Oct 2025`, `Mar 2026`, `Sep–Oct 2026`); Part IV (`Sep–Oct 2026`); Part V (`Sep 2022–Oct 2026`) | **Official RBI** *Payment System Indicators* (`October 2026` release, sheet `October 2026`). Extends series through `Oct 2026` (`50` fraud months) and revises `Sep 2026` Part II Mobile Payments upward by `+₹32.8581` Cr (`is_provisional = 1`). |
| `Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx` | Excel (`.xlsx`) | `April-2025` – `March-2026` (`FY 2025-26`, `12` months) | **Official NPCI** monthly UPI statistics (`Product Statistics`, reverse-chronological strings with Indian comma grouping and trailing `\t` tabs on `Apr–Jun 2025`). Value column prints `(In Cr.)` without currency symbol (`INR crore (assumed)`). |

Overlapping source datasets are **never combined additively**. `v_monthly_payments_extended` stitches only non-overlapping periods: CSV (`2019-11-01` – `2026-07-01`), RBI `September 2026` release (`2026-08-01`), and RBI `October 2026` release (`2026-09-01` – `2026-10-01`), keeping `source_name`, `report_release`, and `is_provisional` intact.

---

## 4. Technology Stack

- **Language & Runtime:** Python `3.13` (virtual environment `.venv`)
- **Data Handling & Visualization:** `pandas`, `numpy`, `openpyxl`, `matplotlib`
- **Database & Querying:** SQLite (`sqlite3`) and SQL
- **Exploratory Environment:** Jupyter Notebook (`notebook`, `ipykernel`)
- **Business Intelligence:** Power BI Desktop (`PBIP` semantic model built via Tabular Object Model, Power Query M, `71` DAX measures, custom `BharatDarkTheme.json`)
- **Version Control:** Git & GitHub

---

## 5. Repository Structure

```text
Bharat-Digital-Payments-Analytics/
│
├── data/
│   ├── raw/                             # Original raw datasets (preserved untouched; gitignored)
│   ├── processed/                       # 12 canonical normalized UTF-8 CSVs (CSV, RBI Sep/Oct Parts I–V, NPCI)
│   ├── processed_staging/phase12/       # Isolated Phase 12 staging target for ETL verification
│   └── database/                        # Local SQLite DB build target (bharat_digital_payments.db; gitignored)
│
├── docs/
│   ├── data_preparation_plan.md         # Phase 5 preparation & governance strategy
│   ├── etl_canonical_metadata_spec.md   # Phase 12 frozen canonical metadata & serialization contract
│   ├── sqlite_database_design.md        # Phase 6 relational/precision schema & view blueprint
│   ├── sql_analysis_plan.md             # Phase 7 23-question SQL analytical plan
│   ├── python_eda_plan.md               # Phase 8 10-section EDA design
│   └── powerbi_dashboard_plan.md        # Phase 9 initial 5-page dashboard specification
│
├── notebooks/
│   └── bharat_digital_payments_eda.ipynb # Executed 21-cell EDA notebook (10 sections, 0 errors)
│
├── sql/
│   ├── 01_create_schema.sql             # 7 base tables, CHECK constraints & indexes
│   ├── 02_create_views.sql              # 7 analytical SQL views
│   ├── 03_validation_queries.sql        # Integrity, NULL, revision, ECS & alias checks
│   ├── 04_tier1_analysis.sql            # 8 Tier 1 questions (Q1.1–Q6.2)
│   ├── 05_tier2_analysis.sql            # 9 Tier 2 questions (Q1.3–Q6.3)
│   └── 06_tier3_analysis.sql            # 6 Tier 3 questions (Q2.2–Q7.3)
│
├── src/
│   ├── prepare_csv_monthly.py           # Phase 12 reconstructed CSV raw-to-staging ETL
│   ├── prepare_rbi_psi.py               # Phase 12 reconstructed RBI Sep/Oct 2026 Parts I–V ETL
│   ├── prepare_npci_upi.py              # Phase 12 reconstructed NPCI UPI Monthly ETL
│   ├── prepare_all_datasets.py          # Phase 12 orchestrator writing all 12 CSVs to staging
│   ├── validate_prepared_csvs.py        # Phase 12 read-only validator & byte-parity auditor
│   ├── build_database.py                # Reproducible SQLite builder from data/processed/ & sql/
│   ├── validate_database.py             # Post-build DB & raw-hash audit script
│   ├── export_powerbi_data.py           # Read-only (?mode=ro) SQLite-to-CSV exporter for Power BI
│   ├── build_pbip_model.ps1             # Tabular Object Model semantic model generator (Windows/Power BI Desktop)
│   └── build_pbip_report.py             # Initial PBIR-Legacy 5-page report & dark theme generator
│
├── powerbi/
│   ├── Bharat_Digital_Payments.pbip     # Editable Power BI Project entry point (no .pbix binary exported)
│   ├── Bharat_Digital_Payments.Dataset/ # model.bim (10 tables, 7 relationships, 71 DAX measures)
│   ├── Bharat_Digital_Payments.Report/  # report.json (polished 5-page layout) & BharatDarkTheme.json
│   ├── data_model/                      # 6 exported CSVs + export_manifest.csv (SHA-256 verified)
│   └── verification/                    # Pre-polish PNGs + after/ (final polished 5-page screenshots)
│
├── reports/
│   ├── data_profiling_report.md         # Phase 4 read-only profiling & quality audit
│   ├── csv_preparation_report.md        # Original Phase 5 Step 1 validation report
│   ├── rbi_sep2026_preparation_report.md
│   ├── rbi_oct2026_preparation_report.md
│   ├── npci_upi_preparation_report.md
│   ├── etl_reproducibility_report.md    # Phase 12 ETL recovery & 5-way byte-parity audit
│   ├── tier1_sql_analysis_report.md
│   ├── tier2_sql_analysis_report.md
│   ├── tier3_sql_analysis_report.md
│   ├── python_eda_report.md
│   ├── powerbi_dashboard_report.md      # Initial Step 2 validation & PBIX limitation report
│   └── figures/                         # 8 exported Matplotlib PNG figures (01–08)
│
├── README.md
├── requirements.txt
└── .gitignore
```

---

## 6. Installation & Environment Setup

Clone the repository and create a local Python `3.13` virtual environment (`.venv`) using [`requirements.txt`](requirements.txt) (`pandas`, `numpy`, `openpyxl`, `notebook`, `ipykernel`, `matplotlib`):

```powershell
# 1. Create and activate virtual environment (Python 3.13)
py -3.13 -m venv .venv
.\.venv\Scripts\Activate.ps1

# 2. Install Python dependencies
python -m pip install --upgrade pip
pip install -r requirements.txt
```

*(Note: `requirements.txt` keeps package names unpinned for compatibility; verified versions in `.venv` are `pandas 3.1.2`, `numpy 2.5.5`, `openpyxl 3.1.5`, `notebook 7.7.0`, `ipykernel 7.4.0`, and `matplotlib 3.11.2`.)*

---

## 7. Execution & Reproduction Instructions

### Raw-to-Staging ETL Pipeline (Phase 12 Reconstruction, When `data/raw/` Files Are Present)

Historical Phase 5 extraction scripts were not preserved in `src/`; therefore, **Phase 12** reconstructed a staging-safe raw-to-processed pipeline anchored verbatim to [`docs/etl_canonical_metadata_spec.md`](docs/etl_canonical_metadata_spec.md) (`openpyxl` + Python 3.13 standard library, using the `.venv` environment above) and verified independently in [`reports/etl_reproducibility_report.md`](reports/etl_reproducibility_report.md).

All Phase 12 ETL scripts write strictly to **`data/processed_staging/phase12/`** (never overwriting canonical `data/processed/*.csv` or `data/raw/`, and raising a `ValueError` guard if passed a protected path):

```powershell
# Generate all 12 staging CSVs from data/raw/ into data/processed_staging/phase12/
.\.venv\Scripts\python.exe src\prepare_all_datasets.py

# Or regenerate an individual source into staging:
.\.venv\Scripts\python.exe src\prepare_csv_monthly.py
.\.venv\Scripts\python.exe src\prepare_rbi_psi.py --release sep2026
.\.venv\Scripts\python.exe src\prepare_rbi_psi.py --release oct2026
.\.venv\Scripts\python.exe src\prepare_npci_upi.py

# Validate staging outputs and verify 12/12 byte-level SHA-256 parity against data/processed/
.\.venv\Scripts\python.exe src\validate_prepared_csvs.py
```

When reading [`src/validate_prepared_csvs.py`](src/validate_prepared_csvs.py) output, look for `[EXACT]` on all `12` CSV lines, zero `[DIFF]` entries, and `SUMMARY: 7/7 validation checks PASSED, 0 FAILED` (exit code `0`; any parity, schema, key, or hash failure prints `[FAIL]`/`[DIFF]` with the exact file/row/column and exits `1`). Both orchestrated and standalone runs achieve **100% 5-way SHA-256 parity** (`Canonical == Staging == Orch Run 1 == Orch Run 2 == Standalone`) across all `12` files while leaving all `4` raw inputs unchanged.

### Reproducing Downstream Analytics (`data/processed/` Onward)

Because the `12` canonical cleaned CSV datasets are tracked in `data/processed/`, anyone cloning this repository can rebuild the SQLite database, run SQL and Python EDA, and regenerate Power BI CSV exports even without raw source files:

```powershell
# 1. Build SQLite database atomically from data/processed/*.csv and sql/01..02
python src/build_database.py

# 2. Verify schema, paise precision, NULLs, views, and raw hashes (if raw files are present locally)
python src/validate_database.py

# 3. Execute validation or Tier 1–3 SQL queries read-only via Python sqlite3
python -c "import sqlite3; c=sqlite3.connect('file:data/database/bharat_digital_payments.db?mode=ro', uri=True); print(c.execute('PRAGMA integrity_check').fetchone())"

# 4. Launch Jupyter Notebook to inspect or re-run EDA
jupyter notebook notebooks/bharat_digital_payments_eda.ipynb

# 5. Re-export the 6 Power BI CSV layers + SHA-256 export_manifest.csv
python src/export_powerbi_data.py
```

### Opening the Power BI Dashboard

- Open [`powerbi/Bharat_Digital_Payments.pbip`](powerbi/Bharat_Digital_Payments.pbip) in **Power BI Desktop (x64)** (`2.156+`).
- The committed semantic model ([`model.bim`](powerbi/Bharat_Digital_Payments.Dataset/model.bim)) avoids hardcoded local drive paths by routing all `8` CSV table partitions through a single Power Query M parameter named **`DataModelDir`**, initialized in Git to a neutral placeholder path (`C:\path\to\Bharat-Digital-Payments-Analytics\powerbi\data_model`).
- Before clicking **Refresh** in Power BI Desktop on your machine, point `DataModelDir` to your cloned `<repo>\powerbi\data_model` folder using either method:
  1. **Inside Power BI Desktop:** Go to **Home → Transform data → Edit parameters**, set **`DataModelDir`** to your local `<repo>\powerbi\data_model` directory, click **OK**, and apply changes.
  2. **Rebuild `model.bim` locally via PowerShell:** Run [`src/build_pbip_model.ps1`](src/build_pbip_model.ps1), which automatically detects the project root via `$PSScriptRoot` and populates `DataModelDir` with your local `powerbi\data_model` folder:

```powershell
# Default local model build (uses project-relative <repo>\powerbi\data_model + auto-detects TOM DLL)
.\src\build_pbip_model.ps1

# Explicit TOM DLL override (if Power BI Desktop is installed in a non-standard location)
.\src\build_pbip_model.ps1 -TabularDllPath "C:\Program Files\Microsoft Power BI Desktop\bin\Microsoft.AnalysisServices.Server.Tabular.dll"

# Or configure the TOM DLL via environment variable
$env:PBI_TABULAR_DLL = "C:\Program Files\Microsoft Power BI Desktop\bin\Microsoft.AnalysisServices.Server.Tabular.dll"
.\src\build_pbip_model.ps1

# Generate neutral placeholder template model for portable Git commits (customizable via -PlaceholderDataModelDir)
.\src\build_pbip_model.ps1 -UsePlaceholderDataModelDir
```

### Reproduction Boundaries (Important)

- **Historical Phase 5 vs. Phase 12 ETL Boundaries:** Original Phase 5 scripts were not retained; Phase 12 reconstructed raw-to-staging reproduction for the verified Sep/Oct 2026 RBI, FY 2025–26 NPCI, and `payments-monthly.csv` schemas ([`docs/etl_canonical_metadata_spec.md`](docs/etl_canonical_metadata_spec.md)). Upstream third-party compilation of `payments-monthly.csv` remains external to the repository, and future RBI workbooks containing missing cached Excel formula values intentionally fail loudly (`ValueError`) rather than guessing a zero or blank fallback.
- **Canonical Protection & Raw File Requirement:** Reconstructed ETL scripts require local copies of the `4` `data/raw/` inputs (gitignored) and write only to staging directories (`data/processed_staging/phase12/`) to keep canonical `data/processed/*.csv` untouched. [`src/validate_database.py`](src/validate_database.py) Check `#10` likewise passes only when those raw files are stored locally.
- **Configurable TOM DLL Resolution & Offline Portability Note:** [`src/build_pbip_model.ps1`](src/build_pbip_model.ps1) resolves `Microsoft.AnalysisServices.Server.Tabular.dll` via `-TabularDllPath` → `$env:PBI_TABULAR_DLL` → automatic detection across standard Power BI Desktop installation paths and Windows registry keys (failing with an actionable message if absent). Power BI Desktop refresh itself was not re-opened or re-executed after switching `model.bim` to the neutral `DataModelDir` placeholder template.
- **Pre-Polish Report Generator:** [`src/build_pbip_report.py`](src/build_pbip_report.py) reflects the pre-polish report layout prior to the `9` targeted visual-polish edits applied directly to [`report.json`](powerbi/Bharat_Digital_Payments.Report/report.json). Do not overwrite `report.json` with `build_pbip_report.py` without porting the final polish settings.

---

## 8. Database Overview (`bharat_digital_payments.db`)

Built from [`sql/01_create_schema.sql`](sql/01_create_schema.sql) and [`sql/02_create_views.sql`](sql/02_create_views.sql), the SQLite database uses a **dual/triple precision design**: verbatim decimal source strings (`*_exact TEXT`), 64-bit IEEE-754 `REAL` columns for SQL/BI arithmetic, and exact 64-bit integer `value_paise INTEGER` (`Decimal * 100`) on `csv_monthly_payments`.

| Object Type | Object Name | Rows | Purpose & Granularity |
|---|---|---:|---|
| Base Table | `csv_monthly_payments` | 4,617 | `81` months (`2019-11-01` – `2026-07-01`) × `57` metrics (`compiled_csv_rbi`), incl. `value_paise` |
| Base Table | `rbi_psi_payment_systems` | 320 | RBI Part I (`FY 2025-26` + monthly snapshots across `'2026-09'` & `'2026-10'` releases) |
| Base Table | `rbi_psi_channels` | 120 | RBI Part II Mobile/Internet channels & cash withdrawals across both RBI releases |
| Base Table | `rbi_psi_infrastructure` | 104 | RBI Part III acceptance & issuance stock (`13` items × `4` periods × `2` releases) |
| Base Table | `rbi_psi_international` | 60 | RBI Part IV cross-border card/PPI/ATM transactions (`Aug–Oct 2026` across both releases) |
| Base Table | `rbi_psi_frauds` | 99 | RBI Part V domestic payment frauds (`49` Sep release + `50` Oct release rows) |
| Base Table | `npci_upi_monthly` | 12 | Official NPCI `FY 2025-26` UPI monthly figures & live participating banks (`Apr 2025–Mar 2026`) |
| Analytical View | `v_rbi_latest_payment_systems` | 240 | Latest-release (`is_latest_release = 1`) Part I rows (`FY 2025-26` kept separate via `period_type`) |
| Analytical View | `v_rbi_latest_channels` | 90 | Latest-release Part II rows (captures revised `Sep 2026` Mobile Payments from `'2026-10'`) |
| Analytical View | `v_rbi_latest_infrastructure` | 78 | `6` unique snapshots (`Sep 2025`, `Oct 2025`, `As on Mar 2026`, `Aug–Oct 2026`) × `13` items |
| Analytical View | `v_rbi_latest_international` | 45 | `Aug 2026` (`'2026-09'`) + `Sep–Oct 2026` (`'2026-10'`) × `15` items |
| Analytical View | `v_rbi_latest_frauds` | 50 | `50` consecutive fraud months (`2022-09-01` – `2026-10-01`) from `'2026-10'` release |
| Analytical View | `v_monthly_payments_extended` | 4,782 | `84`-month comparable series: `55` RBI-mapped metrics (`has_rbi_equivalent = 1`) + `2` legacy `ECS` metrics (`has_rbi_equivalent = 0`, ending `2026-07-01`) |
| Analytical View | `v_upi_source_reconciliation` | 12 | Side-by-side `FY 2025-26` audit comparing `NPCI`, `Compiled CSV`, and `RBI` UPI figures |

---

## 9. SQL Business Analysis (`23` Questions Across 3 Tiers)

- **Tier 1 ([`sql/04_tier1_analysis.sql`](sql/04_tier1_analysis.sql) | [`reports/tier1_sql_analysis_report.md`](reports/tier1_sql_analysis_report.md)):** `8` core executive & KPI questions (`Q1.1`, `Q1.2`, `Q2.1`, `Q3.1`, `Q4.1`, `Q5.2`, `Q6.1`, `Q6.2`).
- **Tier 2 ([`sql/05_tier2_analysis.sql`](sql/05_tier2_analysis.sql) | [`reports/tier2_sql_analysis_report.md`](reports/tier2_sql_analysis_report.md)):** `9` structural, channel, and issuance questions (`Q1.3`, `Q2.3`, `Q2.4`, `Q3.2`, `Q3.3`, `Q4.2`, `Q4.3`, `Q5.1`, `Q6.3`).
- **Tier 3 ([`sql/06_tier3_analysis.sql`](sql/06_tier3_analysis.sql) | [`reports/tier3_sql_analysis_report.md`](reports/tier3_sql_analysis_report.md)):** `6` engineering, reconciliation, and audit questions (`Q2.2` integer-paise sums, `Q4.4` international spend, `Q5.3` stock-vs-flow context, `Q7.1` 3-way UPI reconciliation, `Q7.2` RBI release revision audit, `Q7.3` governance audit).

---

## 10. Python Exploratory Data Analysis (`10` Sections, `8` Charts)

[`notebooks/bharat_digital_payments_eda.ipynb`](notebooks/bharat_digital_payments_eda.ipynb) (`21` cells executed cleanly against SQLite in `?mode=ro` read-only mode) and [`reports/python_eda_report.md`](reports/python_eda_report.md) cover:

- **Sec 0–2:** Read-only setup, structural `NULL`/alias/derived audit, univariate distributions (`IQR`, skewness, excess kurtosis), and `1.5 × IQR` `MoM %` outlier identification (`Apr 2020` COVID-19 trough vs. fiscal/festive peaks).
- **Sec 3–5:** Log-scale wholesale vs. retail hierarchy, `Jan–Dec` `MoM %` calendar seasonality heatmap, UPI velocity & ticket compression, raw vs. detrended (`83`-transition `MoM %`) mode correlations, and `Oct 2026` quadrant positioning.
- **Sec 6–9:** Discrete infrastructure stock indexed trends, fraud rolling volatility & risk ratios, 3-way `NPCI`/`CSV`/`RBI` residual diagnostics, international spend split, and Power BI governance assertions.

---

## 11. Power BI Dashboard (`5`-Page `PBIP`)

Built in `powerbi/Bharat_Digital_Payments.pbip` using a 10-color dark navy theme (`BharatDarkTheme.json`), `10` semantic model tables (`DimDate`, `DimMetric`, `DimInfraSnapshot`, `FactMonthlyPayments`, `FactFrauds`, `FactInfrastructure`, `FactNpciUpi`, `FactUpiReconciliation`, disconnected `RefRbiFyPaymentSystems`, and `_Measures`), `7` single-direction `*:1` relationships (`FactInfrastructure[snapshot_date]` → `DimDate[Date]` intentionally **inactive**), and `71` DAX measures:

1. **Page 1 — Executive Overview:** Latest Total Payments (`Volume`, `Value`), `UPI Share of Total Volume`, Latest Fraud Value (`Provisional`), `84`-month trajectory combo, `20`-leaf payment pillar volume breakdown, and Fiscal Year Value & matched-month YoY % combo.
2. **Page 2 — Payment Trends:** Total Retail Volume, isolated `CCIL (A.1)` value, `CTS` paper share, safe blended ticket size, monthly volume trends by category, Volume vs. Value bubble positioning, `CTS` paper vs. legacy `ECS` (ending cleanly as `BLANK()` in `Aug 2026`), and instrument governance matrix.
3. **Page 3 — UPI Analytics:** Latest UPI Volume, Value, Avg Ticket Size, Peak NPCI Live Banks (`FY 2025-26`), `84`-month UPI scale vs. ticket compression, NPCI `FY 2025-26` volume vs. live banks, discrete `UPI QR` stock snapshots, and `12`-month three-way reconciliation table.
4. **Page 4 — Infrastructure:** Latest `UPI QR`, `PoS Terminals`, `ATMs & CRMs`, Credit/Debit card ratio, discrete snapshot grouped column charts separating digital (`Cards`, `PPIs`, `UPI QR`) and physical (`ATMs`, `PoS`, `Micro-ATMs`, `Bharat QR`) leaf stock, `Oct 2025–Oct 2026` YoY growth bars, and contextual stock-vs-flow reference table (`As on March 2026` excluded via `TREATAS`).
5. **Page 5 — Fraud Analytics:** Latest Fraud Cases, Fraud Value, `One-in-X` incidence, `FTS` intensity (`bps`), `50`-month volume & value combo, `One-in-X` vs. `FTS` intensity combo, Fiscal Year fraud totals & matched-month YoY %, and `50`-month fraud governance & provenance table (`Jauuary 2025` raw label preserved).

---

## 12. Key Verified Analytical Findings

- **October 2026 Ecosystem Scale (Official RBI `October 2026`, Provisional):**
  - **`TOTAL_PAYMENTS` (`B.1..B.6`):** **`2,95,002.92` lakh** (`29.50 billion` transactions) totaling **`₹3,38,89,837.17` crore** (`+21.78%` YoY volume, `+22.51%` YoY value).
  - **`TOTAL_DIGITAL` (`B.1..B.5`, excluding paper):** **`2,94,547.91` lakh** transactions totaling **`₹3,32,41,845.27` crore**, accounting for **`99.85%`** of `TOTAL_PAYMENTS` volume and **`98.09%`** of `TOTAL_PAYMENTS` value.
  - **`TOTAL_RETAIL` (`B.2..B.6`, excluding `RTGS` & `CCIL`):** **`2,94,651.05` lakh** transactions (`99.88%` of `TOTAL_PAYMENTS` volume) worth **`₹1,04,35,997.89` crore** (`30.79%` of value), while **`RTGS`** clears the bulk of settled payment value (`68.43%` in `FY 2025-26` on `0.124%` of volume).
  - **Off-Total `CCIL` Wholesale Clearing (`Section A.1`):** Operates outside `TOTAL_PAYMENTS`, clearing `₹367.01` lakh crore in `FY 2025-26` (`52.49%` of combined `CCIL + TOTAL_PAYMENTS` clearing value; `₹1,84,75,74,491.95` crore across the `84`-month window).
- **UPI Volume Dominance & Share Denominator Distinction (`October 2026`, Provisional):**
  - Monthly UPI volume grew **20.90×** over `84` months (`12,187.71` lakh in `Nov 2019` → **`2,54,666.92` lakh** worth **`₹31,52,929.44` crore** in `Oct 2026`), while implied average ticket size compressed from a `Jun 2020` peak (`₹1,958.48`) to **`₹1,238.06`** (`Oct 2026`).
  - **Share Denominators Explicitly Kept Distinct:** In `October 2026`, UPI represents **`86.46%` of `TOTAL_DIGITAL` volume** (`254,666.92 / 294,547.9073`, reported in SQL Tier 1 [`Q1.1`](reports/tier1_sql_analysis_report.md)) and **`86.33%` of `TOTAL_PAYMENTS` volume** (`254,666.92 / 295,002.9173`, shown on the Power BI Page 1 UPI Share KPI card).
- **Cards, Channels, Paper & Detrended Co-Movement:**
  - Credit Card annual volume surpassed Debit Cards starting `FY 2023-24`, reaching **4.71×** Debit Card volume (`60,237.64` vs. `12,802.12` lakh) and **5.30×** value in `FY 2025-26`.
  - `CTS` paper cheques declined to **`0.15%`** of `TOTAL_PAYMENTS` volume in `Oct 2026` (`455.01` lakh, `₹6,47,991.90` crore; averaging `₹1.42` lakh per cheque), versus **`0.42%`** (`46,376.29` / `1,10,88,744.74` lakh) across the full `84`-month cumulative period (`0.20%` in `FY 2025-26`).
  - Raw `UPI` vs. `Debit Card PoS` volume correlation is negative (`r = -0.842`) due to opposing 7-year trends, whereas **detrended `MoM %` changes** (`83` transitions) correlate positively (`r = +0.826`) due to shared calendar and seasonal cycles (recurring March and October surges).
  - Across `FY 2025-26`, NPCI live participating banks expanded from `668` to **`705`** (`+37`), and `NPCI` vs. `CSV/RBI` UPI reconciliation variances stayed bounded within **`-0.05` to `+0.04` lakh** (`-0.06` lakh FY sum) and **`-₹0.04` to `+₹0.02` crore** (`-₹0.03` Cr FY sum).
- **Acceptance Infrastructure (`October 2025` → `October 2026`, Provisional):**
  - `UPI QR` expanded **`+40.60%` YoY** to **`10,086.94` lakh** (`~1.01 billion` QR codes), while `PPI Wallets` grew **`+54.79%`** (`20,112.87` lakh) and `Credit Cards` grew **`+11.02%`** (`1,267.16` lakh; Credit/Debit ratio **`0.1217`**). Over the same period, `PoS Terminals` (`107.12` lakh, `-12.97%`), `Bharat QR` (`53.62` lakh, `-11.34%`), and `Micro ATMs` (`13.24` lakh, `-9.63%`) contracted, while `ATMs & CRMs` ticked up `+1.07%` (`2.52` lakh).
- **Reported Domestic Frauds (`Sep 2022 – Oct 2026`, `50` Months, Provisional):**
  - Monthly reported fraud reached a 50-month high in `October 2026` at **`4.130` lakh** incidents totaling **`₹599.25` crore**, yet normalized fraud incidence (`1` in **`72,693.13`** transactions) and value intensity (**`0.175` bps**, i.e., `0.00175%`) remained lower than `2023–2024` peaks (`1 in 47,018` in `Feb 2023`; `0.240 bps` in `May 2024`).

---

## 13. Data Governance, Assumptions & Limitations

1. **Aggregate Granularity Only:** Datasets report system-level monthly/FY/snapshot aggregates—not individual transactions, unique users, customer demographics, P2P-vs-P2M UPI splits, or rail-wise fraud attribution.
2. **Provisional RBI Status & Release Revisions:** All RBI PSI observations (`Aug–Oct 2026` payments/infrastructure/international and all `50` fraud months) carry `is_provisional = 1`. Between the September and October 2026 releases, `September 2026` `Part II Mobile Payments` value was revised upward by `+₹32.8581` Cr (`Intra-bank` `+₹1.1225` Cr, `Inter-bank` `+₹31.7356` Cr); both releases remain queryable in base tables, with `is_latest_release = 1` selecting October values.
3. **NPCI Currency Assumption & Live-Bank Definition:** The raw NPCI header prints `'Value (In Cr.)'` without `'INR'` or `'₹'`; `npci_upi_monthly` documents this explicitly (`value_currency_assumed = 1`, `'INR crore (assumed)'`). `live_banks_count` measures participating banks live on UPI, **not** unique users.
4. **Derived `Sep 2023` PPI Value Kept Separate:** In `payments-monthly.csv`, `2023-09-01` `ppi_all` transaction count is blank. Observed `volume_txns` / `volume_lakh` remain strictly **`NULL`**; the component sum (`492,709,723 + 121,606,515 = 614,316,238`) is stored separately in `derived_volume_txns` with `is_derived_value = 1` and explanatory provenance.
5. **Micro-ATM Alias Guard:** In `payments-monthly.csv`, `Cash withdrawals at micro ATMs (banking correspondents)` and `Cash withdrawals at micro ATMs, using AePS` are 100% identical across all `81` months (matching RBI Part II `5` / `5.1`). Both rows are retained for traceability, with `micro_atm_aeps_cash_withdrawals` flagged `is_alias_duplicate = 1` across all `84` months in `v_monthly_payments_extended` and excluded from totals.
6. **Legacy ECS Missingness & Cutoff:** Historical `NULL`s in `ecs_credit` (`47` vol / `46` val) and `ecs_debit` (`77` vol / `76` val) are preserved without zero-imputation. Following the `Jan 2020` NACH merger, both series carry `has_rbi_equivalent = 0` and terminate cleanly after `July 2026` (`NULL` in `Aug–Oct 2026`).
7. **Raw Label Preservation & Formula Audit:** RBI's `'Jauuary 2025'` spelling typo in `Part V` is preserved in `raw_month_label` alongside `month_label_corrected = 'January 2025'` (`label_was_corrected = 1`). All `188` Excel formula cells in both RBI workbooks had cached numeric values (`0` missing cached values; `0` parent-child discrepancies).
8. **Partial Fiscal Years & Discrete Stock Snapshots:** Payment `FY 2019-20` (`5` months: `Nov–Mar`), `FY 2026-27` (`7` months YTD: `Apr–Oct`), and Fraud `FY 2022-23` (`7` months: `Sep–Mar`) are partial years. Infrastructure covers `6` non-uniform snapshots (`Nov 2025–Jul 2026` missing except `As on March 2026`) and must not be interpolated or summed across snapshots.
9. **Power BI `.pbix` Deliverable Limitation:** As documented in [`reports/powerbi_dashboard_report.md`](reports/powerbi_dashboard_report.md), automated GUI `.pbix` export did not succeed due to Windows Common File Dialog UIA focus instability (`PBIX_CREATED = False`). The verified editable **PBIP** project (`powerbi/Bharat_Digital_Payments.pbip` with `report.json` and `model.bim`) is delivered instead and can be saved manually as `.pbix` via **File → Save as** in Power BI Desktop.

---

## 14. Power BI Dashboard Previews (Post-Polish Captures)

Screenshots captured after the targeted visual-polish pass in [`powerbi/verification/after/`](powerbi/verification/after/):

| Page 1 — Executive Overview | Page 2 — Payment Trends |
| :---: | :---: |
| ![Page 1 Executive Overview](powerbi/verification/after/after_p1.png) | ![Page 2 Payment Trends](powerbi/verification/after/after_p2.png) |

| Page 3 — UPI Analytics | Page 4 — Infrastructure |
| :---: | :---: |
| ![Page 3 UPI Analytics](powerbi/verification/after/after_p3.png) | ![Page 4 Infrastructure](powerbi/verification/after/after_p4.png) |

| Page 5 — Fraud Analytics |
| :---: |
| ![Page 5 Fraud Analytics](powerbi/verification/after/after_p5.png) |

*(Known minor Desktop visual notes observed in the final inspection: on Page 4, the discrete `2026-03 (As on Date)` X-axis label wraps to `2026-03 (As / on)` due to categorical axis line-wrapping rules and the upper-right legend truncates long terminal names; on Page 5, the 10-column fraud log wraps dates/statuses onto `2–3` lines to eliminate horizontal scrolling.)*

---

## 15. Python EDA Visualization Previews

Exported at `150 DPI` from [`notebooks/bharat_digital_payments_eda.ipynb`](notebooks/bharat_digital_payments_eda.ipynb) under [`reports/figures/`](reports/figures/):

| Missingness & Source Coverage | Distributions & Fraud Skew |
| :---: | :---: |
| ![Missingness and Source Coverage](reports/figures/01_missingness_and_source_coverage.png) | ![Retail Distributions and Frauds](reports/figures/02_retail_distributions_and_frauds.png) |

| Macro Growth & Seasonality | UPI Velocity, Ticket Size & Live Banks |
| :---: | :---: |
| ![Macro Growth and Seasonality](reports/figures/03_macro_growth_and_seasonality.png) | ![UPI Velocity Ticket and Banks](reports/figures/04_upi_velocity_ticket_and_banks.png) |

| Detrended Correlations & Quadrant | Infrastructure Stock Shifts |
| :---: | :---: |
| ![Mode Growth Correlation and Quadrant](reports/figures/05_mode_growth_correlation_and_quadrant.png) | ![Infrastructure Stock Shifts](reports/figures/06_infrastructure_stock_shifts.png) |

| Fraud Volatility & Intensity | 3-Way Reconciliation & International Split |
| :---: | :---: |
| ![Fraud Volatility and Intensity](reports/figures/07_fraud_volatility_and_intensity.png) | ![Reconciliation and International Audit](reports/figures/08_reconciliation_and_international_audit.png) |

---

## 16. Future Improvements

- Port the final targeted visual-polish settings from `report.json` into `src/build_pbip_report.py` so automated PBIP regeneration stays synchronized with the final dashboard layout.
- Execute a manual Power BI Desktop `Edit parameters` (`DataModelDir`) + `Refresh` pass when preparing a local cached `.pbip` session or exporting a binary `.pbix` deliverable, and refresh `Aug–Oct 2026` provisional records once finalized annual RBI releases are published.
