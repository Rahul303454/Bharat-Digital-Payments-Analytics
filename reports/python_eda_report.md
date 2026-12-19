# Python Exploratory Data Analysis (EDA) Report — Bharat Digital Payments Analytics (2019–2026)

**Project:** Bharat Digital Payments Analytics  
**Phase:** Phase 8 — Step 2: Python EDA Implementation  
**Executed Notebook:** [bharat_digital_payments_eda.ipynb](../notebooks/bharat_digital_payments_eda.ipynb) (`21` cells across `10` sections; `0` execution errors, `0` deprecation warnings)  
**Environment:** Python 3.13 (`.venv`), `pandas 3.1.2`, `numpy 2.5.5`, `matplotlib 3.11.2`, `sqlite3 3.50.4`  

---

## 1. Project & Dataset Overview

All Python DataFrames were loaded strictly **read-only** from `data/database/bharat_digital_payments.db` (`sqlite3` URI `?mode=ro`) without altering raw files, prepared CSVs, database schema, or SQL scripts:

| SQLite Source Queried | Shape (`rows × cols`) | Coverage & Role in EDA |
|---|---:|---|
| `v_monthly_payments_extended` | `4,782 × 25` | `84` consecutive months (`2019-11-01` – `2026-10-01`); longitudinal trends, seasonality, detrended correlations |
| `csv_monthly_payments` | `4,617 × 26` | `81` months × `57` metrics; raw CSV `NULL` profile (`125` vol / `122` val nulls) & `2023-09-01` `ppi_all` derived audit |
| `v_rbi_latest_payment_systems` | `240 × 32` | Official Part I latest-release view; `October 2026` leaf mode Log-Log positioning |
| `v_rbi_latest_channels` / `rbi_psi_channels` | `90 × 32` / `120 × 32` | Part II latest view + dual-release `September 2026` revision check |
| `v_rbi_latest_infrastructure` | `78 × 23` | `6` point-in-time stock snapshots (`Sep 2025` – `Oct 2026`, `As on Mar 2026` separated) |
| `v_rbi_latest_international` | `45 × 26` | `3`-month cross-border card/PPI/ATM breakdown (`Aug–Oct 2026`) |
| `v_rbi_latest_frauds` | `50 × 25` | `50` consecutive fraud months (`Sep 2022` – `Oct 2026`) |
| `npci_upi_monthly` & `v_upi_source_reconciliation` | `12 × 28` / `12 × 26` | `FY 2025-26` NPCI live banks vs volume & three-way rounding residuals |

---

## 2. EDA Methodology

1. **Missingness & Source Handoff Mapping:** Verified schema nullability and mapped `compiled_csv_rbi` (`Nov 2019` – `Jul 2026`) to `rbi_psi_official` (`Aug–Oct 2026`, `is_provisional = 1`) without zero-imputation.
2. **Distributional Profiling & Statistical Outlier Flags:** Computed mean, median, IQR (`Q3 - Q1`), skewness, and excess kurtosis across `13` non-duplicated Part I leaf modes (`84` months) and `50` fraud observations, applying `1.5 × IQR` bounds to `MoM %` changes and fraud indicators.
3. **Log-Scale Trajectory & Calendar Seasonality Heatmap:** Contrasted `CCIL`, `RTGS`, `Total Retail`, and `Paper` on log10 scale and summarized calendar-month (`Jan–Dec`) `MoM %` patterns (`2019–2026`).
4. **Detrended Correlation vs. Spurious Trend Analysis:** Computed Pearson correlations on both raw growing levels and **detrended MoM % changes** (`83` differenced monthly transitions) to avoid mistaking shared upward trends for causal coupling.

---

## 3. Verified Key Findings

### A. Missingness & Data Structure (Section 1)
- `csv_monthly_payments` retains `125` `volume_txns` nulls (`124` legacy ECS + `1` `2023-09-01` `ppi_all`), `122` `value_inr` nulls (`ECS`), and `1` explicitly flagged derived value (`is_derived_value == 1`, `614,316,238` in `derived_volume_txns`).
- In `v_monthly_payments_extended`, `ecs_credit` and `ecs_debit` carry `has_rbi_equivalent == 0` (`162` rows strictly `<= 2026-07-01`), `micro_atm_aeps_cash_withdrawals` carries `is_alias_duplicate == 1` across all `84` months, and `upi_ussd` carries `is_subset == 1` across all `84` months.

### B. Univariate Distributions & Statistical Outlier Flags (Section 2)
- Among `13` leaf modes (`84` months), `upi` spans the widest dispersion (`median = 90,991.61` lakh, `IQR = 133,184.73` lakh, `skew = +0.384`), while `cts_cheques` is tightly clustered (`median = 547.08` lakh, `IQR = 112.37` lakh) and `rtgs_interbank` is strongly right-skewed (`skew = +2.256`, `kurtosis = +4.863`, reflecting fiscal-end wholesale settlement surges).
- `1.5 × IQR` `MoM %` statistical flags highlight external calendar/macro shocks rather than data errors:
  - `total_digital_payments`: `2020-04` (`-19.35%` MoM lockdown contraction).
  - `upi`: `2020-04` (`-19.83%`) followed immediately by `2020-05` (`+23.50%` rebound).
  - `cts_cheques`: `2020-04` (`-75.13%`), `2020-05` (`+73.59%`), `2020-06` (`+61.95%`), and Second-Wave/fiscal transitions in `Mar–Jun 2021` (`+26.81%`, `-30.85%`, `-34.26%`, `+39.46%`).
- `50`-month domestic frauds exhibit right-skewed volume (`median = 2.399` lakh, `IQR = 0.571` lakh, `skew = +0.789`, upper IQR flags on `2026-06`, `2026-09`, and `2026-10` reaching `4.1300` lakh) and near-symmetric value (`median = ₹384.05` Cr, `IQR = ₹122.08` Cr, `skew = +0.040`, range `₹194.96`–`₹599.25` Cr).

### C. Seasonality & Scale Hierarchy (Section 3)
- Across `2020–2026`, `total_digital_payments` MoM % growth shows recurring seasonal signatures: **March** (`mean +10.81%` across 2020–2026, `+11.27%` to `+19.53%` excluding March 2020 lockdown) and **October** festive surges (`mean +9.07%`, `+5.21%` to `+15.14%`), paired with recurring **February** (`mean -3.55%`, 28-day calendar effect) and **April** (`mean -5.19%`) pullbacks.
- `CCIL (Section A.1)` wholesale clearing (`> ₹30` lakh Cr/month) sits roughly an order of magnitude above `RTGS` and `Total Retail`, confirming visually why it must remain separated outside `TOTAL_PAYMENTS`.

### D. UPI Ticket Compression & Detrended Mode Correlations (Sections 4–5)
- UPI monthly volume scaled **20.9×** (`12,187.71` lakh = `1.22B` in `Nov 2019` to `2,54,666.92` lakh = `25.47B` in `Oct 2026`), while implied average ticket size compressed from a `Jun 2020` peak (`₹1,958.48`) down to `₹1,216.84` (`Aug 2026`) and `₹1,238.06` (`Oct 2026`), signaling sustained small-ticket retail adoption.
- **Trend-Confounding Lesson:** On raw levels, `upi` and `debit_card_pos` appear strongly negative (`r = -0.842`) and `upi` vs `cts_cheques` is negative (`r = -0.551`) because UPI grew monotonically while Debit Card PoS and cheques declined over 7 years. However, on **detrended MoM % changes** (`83` transitions), short-term monthly fluctuations move *together* (`r = +0.826` for `UPI` vs `debit_card_pos`; `r = +0.729` for `UPI` vs `cts_cheques`; `r = +0.833` for `UPI` vs `credit_card_other`) due to shared calendar length and festive/fiscal-year-end spending cycles.

### E. Infrastructure Stock, Fraud Dispersion & Source Audit (Sections 6–8)
- **Infrastructure (`Oct 2025` -> `Oct 2026`):** `PPI Wallets` (`+54.79%`, `20,112.87` lakh) and `UPI QR` (`+40.60%`, `10,086.94` lakh) led expansion, followed by `Credit Cards` (`+11.02%`), whereas `PoS Terminals` (`-12.97%`), `Bharat QR` (`-11.34%`), and `Micro ATMs` (`-9.63%`) contracted.
- **Fraud Risk:** `6`-month rolling fraud value climbed through `2024`, eased in early `2025`, and rose again in `2026`, yet normalized `fts_bps` (`0.175` bps in `Oct 2026`, IQR flags in `Feb/May 2024` at `0.231`/`0.240` bps) and `one_in_x_fraudulent` (`72,693.13` in `Oct 2026`, min risk `121,303.33` in `Mar 2025`) stayed below `2023–2024` risk peaks. Detrended MoM % correlation between reported fraud volume and total digital volume is near zero (`r = +0.094`, `49` transitions), confirming monthly reporting spikes do not simply mirror monthly payment seasonality.
- **NPCI & International:** Monthly NPCI-minus-CSV UPI differences (`FY 2025-26`) remain bounded within `-0.05` to `+0.04` lakh and `-0.04` to `+0.02` Cr (`INR crore assumed`). Across `Aug–Oct 2026`, International spend is `>80%` Card Payments led by `Credit Card Online` (`1.1.2`).

---

## 4. Exported Charts & Interpretation (`reports/figures/`)

| Chart File | Notebook Section | Analytical Purpose |
|---|---|---|
| `01_missingness_and_source_coverage.png` | Section 1 | Visualizes CSV `NULL`s (`ecs_*`, `Sep 2023 ppi_all`) and the `Aug–Oct 2026` RBI handoff |
| `02_retail_distributions_and_frauds.png` | Section 2 | Compares `84m` log10 dispersion across `13` leaf rails and `50m` fraud value histogram |
| `03_macro_growth_and_seasonality.png` | Section 3 | Contrasts `CCIL`, `RTGS`, `Retail`, `Paper` on log10 scale alongside `MoM %` seasonality heatmap |
| `04_upi_velocity_ticket_and_banks.png` | Section 4 | Pairs UPI monthly billions + rolling mean vs declining ticket size, plus `FY 2025-26` NPCI live banks |
| `05_mode_growth_correlation_and_quadrant.png` | Section 5 | Shows detrended `MoM %` correlations and `Oct 2026` Volume vs Avg-Ticket-Size quadrant |
| `06_infrastructure_stock_shifts.png` | Section 6 | Compares YoY % stock change and `Oct 2025 = 100` trajectory across `6` RBI snapshots |
| `07_fraud_volatility_and_intensity.png` | Section 7 | Tracks monthly fraud value (`6m` mean ± `1 SD`) and dual risk ratios (`fts_bps` vs `one_in_x`) |
| `08_reconciliation_and_international_audit.png` | Section 8 | Audits `FY 2025-26` NPCI rounding noise and `Aug–Oct 2026` cross-border mode shares |

---

## 5. Limitations, Assumptions & Power BI Readiness

- **Limitations:** Aggregate monthly tables do not contain user counts, demographics, P2P/P2M splits, or instrument-wise fraud attribution; `FY 2019-20` (`5m`) and `FY 2026-27` (`7m YTD`) are partial years; NPCI `value_currency_assumed = 1` applies across `Apr 2025–Mar 2026`; RBI extension/infrastructure/fraud/international views are `is_provisional = 1`.
- **Power BI Readiness:** Confirmed clean readiness for Phase 9 DAX modeling—every aggregate visual must enforce `is_subtotal = 0`, `is_subset = 0`, `is_alias_duplicate = 0`, `period_type = 'monthly'` (for Part I/II/III monthly trends), `is_latest_release = 1` (via `v_rbi_latest_*`), and keep `CCIL (A.1)`, Part II channels, and Infrastructure stock on distinct cards/pages.

