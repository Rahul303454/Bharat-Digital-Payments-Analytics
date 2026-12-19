# Python Exploratory Data Analysis (EDA) Plan — Bharat Digital Payments Analytics (2019–2026)

**Project:** Bharat Digital Payments Analytics  
**Phase:** Phase 8 — Step 1: Python EDA Planning & Scope Definition (**Planning Only — No Notebook Created Yet**)  
**Target Notebook (Future Step 2):** `notebooks/bharat_digital_payments_eda.ipynb`  
**Environment Verified (`.venv` Python 3.13):** `pandas 3.1.2`, `numpy 2.5.5`, `matplotlib 3.11.2`, `notebook 7.7.0`, `ipykernel 7.4.0`, `sqlite3 3.50.4` (`seaborn` and `scipy` are **not** installed and will **not** be added).

---

## 1. EDA Objectives

Phase 7 (`sql/04_tier1_analysis.sql`, `sql/05_tier2_analysis.sql`, `sql/06_tier3_analysis.sql`) answered all `23` planned SQL business questions. Python EDA will **complement**—rather than duplicate—that SQL work by focusing on visual and statistical exploration where Python, Pandas, NumPy, and Matplotlib add distinct value:

1. **Structural Verification & Missingness Mapping:** Programmatically audit DataFrames loaded from SQLite, verify nullable integer/float/decimal representations, and visualize missingness patterns (legacy ECS `NULL`s, `2023-09-01` `ppi_all` `NULL` vs derived flag, `FY 2025-26` `period_date IS NULL`, and the `Aug–Oct 2026` CSV-to-RBI handoff).
2. **Distribution, Dispersion & Outlier Profiling:** Compute summary statistics (`count`, `mean`, `std`, `min`, `Q1`, `median`, `Q3`, `IQR`, `max`, `skewness`, `excess kurtosis`) and systematically detect outliers via IQR (`1.5 * IQR`) and rolling Z-scores (such as `Mar–May 2020` COVID-19 drops and fiscal-year-end March value spikes).
3. **Visual Seasonality & Momentum Exploration:** Construct calendar-month (`Jan–Dec`) × fiscal-year seasonality heatmaps in Matplotlib and log/linear multi-series trajectory plots across all `84` months (`Nov 2019` – `Oct 2026`).
4. **Correlation & Substitution Patterns:** Measure empirical relationships across payment modes (e.g., UPI growth vs Debit Card contraction vs Credit Card expansion; ticket-size compression over time) using NumPy/Pandas correlation matrices while guarding strictly against causal overclaiming.
5. **Visual Portfolio Storytelling:** Produce clean, beginner-friendly, publication-grade Matplotlib charts (using Indian `lakh` / `crore` / `₹` formatting and consistent dark-accent/clean styling) ready for Jupyter showcase and Power BI visual design alignment.

---

## 2. Dataset Selection & Justification

- **Primary Read-Only Source (`data/database/bharat_digital_payments.db`, opened via `?mode=ro`):**
  Reading from the verified SQLite database guarantees consistency with Phase 6 constraints, pre-built `*_exact` decimal columns, integer `value_paise`, and approved analytical views:
  1. `v_monthly_payments_extended` (`4,782` rows, `84` months `2019-11-01` – `2026-10-01`) — primary longitudinal DataFrame (`total_payments`, `total_digital_payments`, `total_retail_payments`, retail credit rails, cards, PPIs, paper, legacy ECS, channels, cash withdrawals).
  2. `csv_monthly_payments` (`4,617` rows, `81` months `2019-11-01` – `2026-07-01`) — for historical `NULL` structure (`125` vol / `122` val nulls), `value_paise` exact verification, and `2023-09-01` `ppi_all` derived comparison.
  3. `v_rbi_latest_payment_systems` (`240` rows) & `v_rbi_latest_channels` (`90` rows) — latest official RBI snapshot distributions (`FY 2025-26`, `Sep/Oct 2025`, `Aug–Oct 2026`) and `is_latest_release` / `is_provisional` tagging.
  4. `v_rbi_latest_infrastructure` (`78` rows, `6` snapshots) — stock-only exploration (separating `As on March 2026` `as_on_date` from the `5` monthly snapshots).
  5. `v_rbi_latest_international` (`45` rows, `Aug–Oct 2026`) — compact cross-border mode distribution (`3` months only).
  6. `v_rbi_latest_frauds` (`50` rows, `2022-09-01` – `2026-10-01`) — distribution, volatility, and dispersion of `fraud_volume_lakh`, `fraud_value_crore`, `one_in_x_fraudulent`, and `fts_bps`.
  7. `npci_upi_monthly` (`12` rows) & `v_upi_source_reconciliation` (`12` rows, `2025-04-01` – `2026-03-01`) — live bank onboarding scatter/trend and visual residual comparison (`NPCI - CSV/RBI`).
- **Justification Against Merging:** RBI (`rbi_psi_*`), NPCI (`npci_upi_monthly`), and compiled CSV (`csv_monthly_payments`) are **never combined** into additive sums over overlapping periods. `v_monthly_payments_extended` is used solely for non-overlapping `Aug–Oct 2026` extension (`compiled_csv_rbi` through `2026-07-01`, `rbi_psi_official` for `2026-08-01` – `2026-10-01`), with source flags preserved in every plot.

---

## 3. Proposed Notebook Structure (`notebooks/bharat_digital_payments_eda.ipynb`)

| Section | Title | Objective | Dataset / View | Key Columns | Analysis / Calculation | Visualization (Matplotlib) | Expected Output |
|---|---|---|---|---|---|---|---|
| **Sec 0** | Setup, Guardrails & Read-Only Connection | Configure Matplotlib theme, Indian formatters (`format_indian_number`), read-only SQLite URI (`?mode=ro`), and load base DataFrames | `bharat_digital_payments.db` (`all 7 views + csv_monthly_payments`) | All schema keys & source/flag columns | Verify row counts `[4782, 4617, 240, 90, 78, 45, 50, 12]` without modifying DB | *None* | Connection banner + table/view shape confirmation |
| **Sec 1** | Structural Audit & Missingness Profile | Inspect dtypes, memory usage, non-null counts, and special exception flags | `csv_monthly_payments`, `v_monthly_payments_extended`, `v_rbi_latest_*` | `metric_code`, `report_month`, `volume_txns`, `value_inr`, `is_derived_value`, `has_rbi_equivalent`, `is_alias_duplicate`, `is_subset` | `isna().sum()`, pivot missingness matrix `(report_month x metric_code)` for `ecs_credit`, `ecs_debit`, `ppi_all`, and RBI cutoff | Binary missingness matrix heatmap (highlighting `Sep 2023` `ppi_all` & `Aug–Oct 2026` ECS cutoff) | Structural summary DataFrame + missingness chart |
| **Sec 2** | Univariate Distributions & Outlier Detection | Explore distributional shape (`skew`, `kurtosis`, `IQR`), heavy tails across payment systems, and monthly anomalies | `v_monthly_payments_extended` (`is_subtotal = 0 AND is_subset = 0 AND is_alias_duplicate = 0`), `v_rbi_latest_frauds` | `metric_code`, `volume_lakh`, `value_crore`, `fraud_volume_lakh`, `fraud_value_crore`, `fts_bps`, `one_in_x_fraudulent` | Pandas `.describe()` + `skew()` / `kurt()`; `1.5 * IQR` & rolling 12m Z-score flagging on MoM % changes | Horizontal boxplots (log-scale `volume_lakh` & `value_crore` across retail modes) + fraud distribution histograms | Summary statistics table + outlier date log (`Apr 2020`, March spikes, `Oct 2026` fraud peak) |
| **Sec 3** | Macro Growth, Volume-vs-Value Scale & Seasonality | Contrast wholesale vs retail scale visually and uncover recurring monthly seasonality | `v_monthly_payments_extended` (`total_payments`, `total_digital_payments`, `total_retail_payments`, `rtgs_all`, `ccil_operated_systems_all`, `paper_instruments_all`) | `report_month`, `fiscal_year`, `metric_code`, `volume_lakh`, `value_crore`, `source_name`, `is_provisional` | Log-scale trend comparison, fiscal-year stacked bars, calendar-month (`Jan–Dec`) × year MoM % seasonality matrix | 1) Dual-panel Linear & Log-Scale Growth (`2019–2026` with shaded provisional zone)<br>2) Calendar Month MoM % Seasonality Heatmap | Annotated trend charts + seasonality table (e.g., March value spikes, Oct festive surges) |
| **Sec 4** | UPI Deep Dive: Velocity, Ticket Compression & Live Banks | Visually diagnose ticket-size compression vs volume explosion and NPCI bank expansion (`FY 2025-26`) | `v_monthly_payments_extended` (`upi`, `upi_ussd`), `npci_upi_monthly` | `report_month`, `volume_lakh`, `value_crore`, `live_banks_count`, `volume_mn`, `value_currency_assumed` | Compute `(value_crore * 100.0) / volume_lakh` ticket size, 12m rolling mean ± 1 SD band, UPI share progression, bank-vs-volume scatter (`FY 2025-26`) | 1) UPI Monthly Volume Bar + Avg Ticket Size Line (dual-axis)<br>2) NPCI `live_banks_count` (`668–705`) vs Monthly Volume (`FY 2025-26`, currency note labeled) | Ticket-size distribution stats + 2 charts |
| **Sec 5** | Payment Mode & Channel Substitution Analysis | Explore mode correlations (UPI vs Debit vs Credit vs Paper) and Part II Mobile vs Internet divergence | `v_monthly_payments_extended` (leaf modes + Part II channels with `is_alias_duplicate = 0`) | `metric_code`, `rbi_item_code`, `volume_lakh`, `value_crore`, `is_subtotal`, `is_subset`, `is_alias_duplicate` | Pivot monthly leaf `volume_lakh` (`84 x N`), compute NumPy/Pandas Pearson correlation matrix, and Volume vs Avg-Ticket-Size bubble map (`Oct 2026`) | 1) Retail Payment Modes Correlation Matrix Heatmap (Matplotlib `imshow`)<br>2) Volume vs Avg Ticket Size Log-Log Quadrant Chart (`Oct 2026`) | Correlation table + mode positioning chart |
| **Sec 6** | Acceptance Infrastructure Stock & Card Mix Shifts | Visualize point-in-time stock trends (`Sep 2025` – `Oct 2026`) separately from transaction flows | `v_rbi_latest_infrastructure` | `snapshot_date`, `snapshot_label`, `period_type`, `item_code`, `item_name`, `infra_count_lakh`, `is_subtotal` | Compare growth across issuance (`Credit`, `Debit`, `PPI Wallets`, `PPI Cards`) and acceptance (`UPI QR`, `Bharat QR`, `PoS`, `ATMs`, `Micro ATMs`) using leaf rows (`is_subtotal = 0`) | Multi-snapshot Small-Multiples / Indexed Growth Bar Chart (`Oct 2025` vs `Oct 2026` YoY % & stock levels; `As on Mar 2026` tagged) | Issuance & acceptance stock comparison charts |
| **Sec 7** | Domestic Fraud Volatility, Intensity & Risk Context | Examine fraud count vs value volatility, inverse `one_in_x_fraudulent` risk trajectory, and digital-scale context | `v_rbi_latest_frauds` + `v_monthly_payments_extended` (`total_digital_payments`, `upi`) | `report_month`, `fraud_volume_lakh`, `fraud_value_crore`, `one_in_x_fraudulent`, `fts_bps`, `label_was_corrected` | Compute 6m rolling std/mean, correlation between fraud volume & digital volume, and `fts_bps` distribution (`Sep 2022–Oct 2026`) | 1) Fraud Volume & Value w/ 6m Rolling Avg (`Jan 2025` label note)<br>2) Dual Intensity Plot (`one_in_x_fraudulent` vs `fts_bps`) | Fraud volatility stats + 2 charts |
| **Sec 8** | Multi-Source Divergence & International Snapshot Audit | Visualize NPCI-vs-CSV/RBI residuals (`FY 2025-26`), `Part II` Sep-to-Oct revision deltas, and `Aug–Oct 2026` international split | `v_upi_source_reconciliation`, `rbi_psi_channels` (`'2026-09'` & `'2026-10'`), `v_rbi_latest_international` | `npci_minus_csv_vol_lakh`, `npci_minus_csv_val_crore`, `report_release`, `item_code`, `value_crore` | Plot signed monthly rounding residuals (`-0.05` to `+0.04` lakh; `-0.04` to `+0.02` Cr) + horizontal stacked bar for `Aug–Oct 2026` International (`Credit Online`, `Debit`, `PPI PoS`, `ATM`) | 1) Three-Way UPI Monthly Residual Stem/Bar Chart (`FY 2025-26`)<br>2) International Modes Composition Chart (`Aug–Oct 2026`) | Reconciliation residual summary + visual checks |
| **Sec 9** | Consolidated EDA Synthesis & Power BI Readiness Checklist | Summarize quantitative insights, statistical anomalies, and filter invariants required for Phase 9 Power BI DAX & visuals | In-memory summary tables only | — | Compile machine-checked assertions (no double-counting, no zero-filled `NULL`s, exact CSV/DB parity) | *None* | Final Markdown summary cell + chart inventory |

---

## 4. Key Statistical & Exploratory Questions Addressed in Python

1. **Distributional Shape:** How skewed are payment modes in value vs volume, and which months appear as statistical outliers (`IQR` / `Z-score`) across `total_digital_payments`, `upi`, `paper_instruments_all`, and `rbi_psi_frauds`?
2. **Seasonality:** Which calendar months consistently outperform or dip in `MoM %` across `2020–2026` (e.g., March fiscal-year-end treasury surges vs April/February troughs and October festive retail peaks)?
3. **Structural Substitution Correlation:** Across the `84`-month window, what is the empirical correlation between `upi` volume expansion and `debit_card_pos`/`debit_card_other`/`paper_instruments_all` trends versus `credit_card_other` expansion?
4. **Ticket-Size & Volatility Regimes:** Did UPI's declining implied ticket size stabilize in `FY 2025-26`–`FY 2026-27`, and how variable are monthly reported domestic fraud losses (`std`, `IQR`, rolling 6m trend) relative to `fts_bps`?
5. **Reconciliation Dispersion:** Are `NPCI - CSV` and `NPCI - RBI` differences symmetrically centered near zero (`±0.05` lakh / `±0.04` Cr), confirming pure rounding rather than systemic bias?

---

## 5. Visualization & Styling Standards (Matplotlib Only)

- **Library Policy:** Pure `matplotlib.pyplot` (`3.11.2`) + `matplotlib.ticker` / `matplotlib.dates` — **no `seaborn`**.
- **Theme & Palette:** Clean light-background editorial charts (compatible with GitHub/Jupyter light & dark rendering via explicit facecolor) using project-aligned accent colors: Deep Navy (`#0F172A`), Cyan (`#06B6D4`), Royal Blue (`#2563EB`), Purple (`#7C3AED`), Emerald (`#10B981`), Amber (`#F59E0B`), Crimson (`#EF4444` for anomalies/frauds).
- **Formatting & Labeling:**
  - Custom Indian formatting helper (`₹1,23,456 Cr`, `1,008.69 Cr` or `lakh` / `Cr` axis labels) paired with clear parenthetical unit subtitles.
  - Every chart extending into `Aug–Oct 2026` or displaying RBI Infrastructure/Frauds includes a shaded provisional region or explicit subtitle note (`is_provisional = 1`), and NPCI charts display `"Note: INR crore assumed; live banks != unique users"`.
  - Optional PNG export hook (`reports/figures/*.png`, `dpi=150`, configurable flag) for README/portfolio documentation if approved.

---

## 6. Data-Quality & Analytical Guardrails (Strictly Enforced)

1. **Read-Only Inputs:** Raw files (`data/raw/`), prepared CSVs (`data/processed/`), SQLite database (`data/database/bharat_digital_payments.db`), `sql/`, and existing `reports/` remain strictly unmodified.
2. **Zero Imputation:** Missing values (`ecs_credit`/`ecs_debit` CSV nulls, `Aug–Oct 2026` `has_rbi_equivalent = 0`, `2023-09-01` `ppi_all` base `volume_lakh = NULL`, `FY 2025-26` `period_date = NULL`) stay `NaN`/`None`—never `.fillna(0)`.
3. **Derived vs Observed Flag:** Plot/analyze `2023-09-01` `ppi_all` base as missing (`NaN`), referencing `derived_volume_lakh` (`6,143.16238`) only when `is_derived_value == 1` is explicitly highlighted.
4. **Anti-Double-Counting Filter:** Enforce `is_subtotal == 0`, `is_subset == 0` (exclude `upi_ussd` / `B.2.6.1`), and `is_alias_duplicate == 0` (exclude `micro_atm_aeps_cash_withdrawals` / `5.1`) before summing across modes or channels, and never combine Part I and Part II totals.
5. **No Overlapping Source Merging:** Never sum NPCI, RBI, and CSV rows across overlapping months; compare side-by-side (`v_upi_source_reconciliation`, `'2026-09'` vs `'2026-10'`).
6. **Stock vs Flow Separation:** Keep `v_rbi_latest_infrastructure` stock counts (`lakh devices/QR/cards`) visually and conceptually separate from monthly transaction flows; mark `As on March 2026` (`as_on_date`) distinctly.
7. **Provisional & Aggregate Boundaries:** Preserve `is_provisional = 1` labels and state explicitly that aggregate monthly tables **cannot** support user-level demographics, merchant counts, P2P-vs-P2M shares, or instrument-level fraud attribution.
8. **Alignment Check Against Earlier Plans:** Verified against `docs/data_preparation_plan.md`, `docs/sqlite_database_design.md`, and `docs/sql_analysis_plan.md` — **zero conflicts found**.

---

## 7. Expected Deliverables (Upon Future Step 2 Approval)

1. `notebooks/bharat_digital_payments_eda.ipynb` — clean, well-commented, fully executed Jupyter Notebook (`Python 3.13` `.venv` kernel).
2. `reports/python_eda_report.md` — concise summary report capturing descriptive tables, anomaly log, and EDA takeaways backed by notebook outputs *(recommended; confirm below)*.
3. `reports/figures/` *(optional PNG exports of the key Matplotlib figures for README/portfolio showcase; confirm below)*.

---

## 8. Validation Strategy (For Step 2 Execution)

1. **Automated Re-Execution:** Execute the entire notebook top-to-bottom cleanly using the `.venv` kernel (`jupyter nbconvert --to notebook --execute --inplace ...` or equivalent) with `0` cell errors.
2. **In-Notebook Assertion Cells:** Assert read-only SQLite access, expected DataFrame shapes (`4,782`, `4,617`, `240`, `90`, `78`, `45`, `50`, `12`), exact `NULL` counts, `is_alias_duplicate == 1` across `84` months for `micro_atm_aeps_cash_withdrawals`, and `0` double-counted aggregates.
3. **Output & Workspace Integrity Check:** Independently inspect saved cell outputs/figures and verify raw SHA-256 hashes, `data/processed/`, `bharat_digital_payments.db`, `sql/`, and `docs/` remain byte-identical.

---

## 9. Recommended Implementation Sequence & Decisions Needed

### Sequence (Step 2)
1. Build reusable Python plotting/formatting helpers inside `notebooks/bharat_digital_payments_eda.ipynb` (keeping `src/` clean or adding minimal shared helper only if requested).
2. Implement Sections `0`–`4` first (Setup, Structural/Missingness Audit, Distributions/Outliers, Growth/Seasonality, UPI), execute, and verify charts/stats.
3. Implement Sections `5`–`9` (Modes/Correlations, Infrastructure Stock, Frauds, Source Reconciliation, Synthesis), run full clean execution from Cell `1`, and export summary report/figures.

### Decisions Requiring Approval Before Step 2 Implementation
1. **Single Comprehensive Notebook vs Split Notebooks:** Confirm whether a single structured notebook (`notebooks/bharat_digital_payments_eda.ipynb`) is preferred over splitting into multiple smaller notebooks. *(Recommended: single clean 10-section notebook for B.Tech portfolio readability.)*
2. **Static Chart Export (`reports/figures/*.png`):** Confirm whether Step 2 should also save the key Matplotlib plots as PNG files under `reports/figures/` (helpful for `README.md` & LinkedIn/GitHub showcase) in addition to embedding them inside the `.ipynb`. *(Recommended: yes, export clean PNG figures to `reports/figures/`.)*
3. **Written EDA Report (`reports/python_eda_report.md`):** Confirm whether to generate `reports/python_eda_report.md` alongside the executed notebook to match the project's `reports/` documentation pattern. *(Recommended: yes.)*

