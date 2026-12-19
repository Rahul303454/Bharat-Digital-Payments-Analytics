# Phase 12 ETL Reproducibility & Byte-Parity Verification Report

**Project:** Bharat Digital Payments Analytics (2019–2026)  
**Phase:** Phase 12 — Reconstructed Raw-to-Processed ETL (`Steps 2A–2D`)  
**Canonical Specification:** [`docs/etl_canonical_metadata_spec.md`](../docs/etl_canonical_metadata_spec.md)  
**Staging Target:** `data/processed_staging/phase12/` (`data/processed/` protected & untouched)

---

## 1. Historical vs. Phase 12 Lineage (Explicit Separation)

| Stage | Scope | Status & Provenance |
|---|---|---|
| **Original Historical Phase 5** | Generated the `12` canonical CSVs tracked in `data/processed/` and recorded validation findings in [`csv_preparation_report.md`](csv_preparation_report.md), [`rbi_sep2026_preparation_report.md`](rbi_sep2026_preparation_report.md), [`rbi_oct2026_preparation_report.md`](rbi_oct2026_preparation_report.md), and [`npci_upi_preparation_report.md`](npci_upi_preparation_report.md). | Historical execution only; original extraction scripts were **not preserved** in `src/`. Canonical `data/processed/*.csv` remains untouched. |
| **Phase 12 Reconstruction (`Steps 2A–2B`)** | Froze exact catalogs, ordering, NULL/derived rules, and serialization behavior in [`docs/etl_canonical_metadata_spec.md`](../docs/etl_canonical_metadata_spec.md) and implemented `5` scripts in `src/` writing strictly into `data/processed_staging/phase12/`. | Reconstructed against the frozen spec; refuses writes to `data/processed/` or `data/raw/`. |
| **Independent Phase 12 Verification (`Step 2C`)** | Audited all `5` scripts, `4` raw inputs, `12` staged outputs, `9/9` safety-guard path refusals, validator zero-mutation (`0/102` files changed), repeat-run determinism, and standalone vs. orchestrated parity. | `12/12` **5-way byte-for-byte SHA-256 parity** verified. |

---

## 2. ETL Architecture, Execution Order & Dependencies

```text
data/raw/ (4 read-only inputs; SHA-256 checked)
  ├── payments-monthly.csv                  ──▶ src/prepare_csv_monthly.py ──▶ csv_monthly_payments.csv
  ├── PSI092026...XLSX (September 2026)     ──▶ src/prepare_rbi_psi.py     ──▶ 5 × rbi_psi_sep2026_*.csv
  ├── PSI102026...XLSX (October 2026)       ──▶   (--release sep2026|oct2026) 5 × rbi_psi_oct2026_*.csv
  └── Product-Statistics-UPI-...2025-26.xlsx ──▶ src/prepare_npci_upi.py   ──▶ npci_upi_monthly.csv
                                                                                  │
                 orchestrated via src/prepare_all_datasets.py                     ▼
                                                          data/processed_staging/phase12/ (12 UTF-8 CRLF CSVs)
                                                                                  │
                                                          verified read-only via  ▼
                                                          src/validate_prepared_csvs.py (vs. data/processed/)
```

### Dependencies & Environment
- **Python Environment:** Project `.venv` (Python `3.13` 64-bit, configured from [`requirements.txt`](../requirements.txt)).
- **Libraries Used by Phase 12 Scripts:** Python standard library (`argparse`, `csv`, `dataclasses`, `datetime`, `decimal`, `hashlib`, `math`, `pathlib`, `re`, `sys`) plus `openpyxl` (`3.1.5` verified in `.venv`) for Excel workbooks. No new dependencies were added.

### Purpose & Sizes of All Five Phase 12 Scripts (`src/`)

| Script | Size (Bytes) | Role & Responsibilities |
|---|---:|---|
| [`src/prepare_csv_monthly.py`](../src/prepare_csv_monthly.py) | 20,044 | Unpivots `payments-monthly.csv` (`81 × 115`) across `57` paired metrics (`10` categories, `19` subtotals), preserves exact `value_inr` strings & `ECS`/`PPI` NULLs, scales `volume_lakh`/`value_crore` via `Decimal`, adds `2023-09-01` derived `ppi_all`, and marks `upi_ussd` & AePS alias duplicate |
| [`src/prepare_rbi_psi.py`](../src/prepare_rbi_psi.py) | 37,022 | Supports `--release sep2026`, `--release oct2026`, or `--release all`; runs two-pass `openpyxl` (`data_only=False` + `data_only=True`) across Parts I–V, verifies all `188` formulas per release (fails loudly on missing cached result), normalizes `#\|$` footnotes & `Jauuary 2025` typo, and writes `5` CSVs per release |
| [`src/prepare_npci_upi.py`](../src/prepare_npci_upi.py) | 9,439 | Reads `Product Statistics` (`A1:D13`), flags trailing `\t` tabs on Apr–Jun 2025 (`'Banks\|Volume'`) before trimming, validates Indian comma numbers, computes `volume_lakh = Decimal(volume_mn) * 10` (`2dp`), sorts ascending chronologically, and documents `INR crore (assumed)` |
| [`src/prepare_all_datasets.py`](../src/prepare_all_datasets.py) | 4,670 | Runs all `4` raw inputs sequentially into staging (`data/processed_staging/phase12/` by default) and asserts raw SHA-256 immutability before and after execution |
| [`src/validate_prepared_csvs.py`](../src/validate_prepared_csvs.py) | 15,757 | Strictly read-only validator checking raw hashes, `12`-file inventory, UTF-8 without BOM, CRLF line endings, schemas, key uniqueness, governance edge cases, and byte-level SHA-256 parity against canonical `data/processed/` |

---

## 3. Canonical Protection & PowerShell Usage Instructions

### Why `data/processed/` Is Never Overwritten
Every writer script resolves `--output` / `--output-dir` via `ensure_staging_output_path()` / `ensure_staging_dir()` and raises `ValueError: Refusing to write to protected directory ...` (exit code `1`) if the resolved path points inside `data/processed/` or `data/raw/`. No CLI flag exists to bypass this check or automatically overwrite canonical files.

### Copy-Pasteable Windows PowerShell Commands

Run all commands from the repository root (`G:\Data Analytics\Bharat-Digital-Payments-Analytics`) using `.venv`:

```powershell
# Optional: activate the virtual environment for the terminal session
.\.venv\Scripts\Activate.ps1

# 1. Regenerate all 12 staging CSVs into data/processed_staging/phase12/
.\.venv\Scripts\python.exe src\prepare_all_datasets.py

# 2. Or regenerate an individual source dataset into staging:
.\.venv\Scripts\python.exe src\prepare_csv_monthly.py
.\.venv\Scripts\python.exe src\prepare_rbi_psi.py --release sep2026
.\.venv\Scripts\python.exe src\prepare_rbi_psi.py --release oct2026
.\.venv\Scripts\python.exe src\prepare_npci_upi.py

# 3. Validate staging outputs and verify 12/12 byte parity against data/processed/
.\.venv\Scripts\python.exe src\validate_prepared_csvs.py
```

### Reading Validator Output (`validate_prepared_csvs.py`)
- **`[EXACT]` lines:** Printed per file when both byte size and SHA-256 match canonical `data/processed/<file>`.
- **`[DIFF]` lines:** Printed if any staged CSV diverges from canonical, showing both hashes and the first differing row/column (`find_first_cell_diff`).
- **`[PASS]` / `[FAIL]` summary lines:** Exit code `0` means `SUMMARY: 7/7 validation checks PASSED, 0 FAILED`; exit code `1` indicates any raw hash, inventory, schema, governance, or byte-parity failure.

---

## 4. Verification Evidence Summary (`Steps 2B & 2C`)

### 4.1 Raw Input SHA-256 Integrity (`4/4` Intact)

| Raw File (`data/raw/`) | Size (Bytes) | Verified SHA-256 (Unchanged Throughout Steps 2A–2D) |
|---|---:|---|
| `payments-monthly.csv` | 111,642 | `E0CBEA505FDAD683D1B0A6BA813ABDD870802A0D34C7AEA2B06088D1C37F5BA6` |
| `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` | 505,609 | `95DF8E48EE77C979CC73A2EA9762713DBD1FD1DE51F36AFEE322F5B11CD5A1E7` |
| `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` | 505,897 | `2F1A8B11F0618858E7F639DF9CA1E1509D4593EE2D3653740D5314811566230A` |
| `Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx` | 18,173 | `29EB9036EED9275C4EB8BD079299E68AF84BCB4EFAFB30671DA3B78E22AAB3EE` |

### 4.2 `12/12` Output Dimensions, Byte Parity (Step 2B) & 5-Way Determinism (Step 2C)

Every dataset below verified exact SHA-256 equality across `Canonical (data/processed/) == Approved Staging (data/processed_staging/phase12/) == Orchestrated Temp Run 1 == Orchestrated Temp Run 2 == Standalone Temp Run`:

| Output CSV | Dimensions | Size (Bytes) | 5-Way Verified SHA-256 | Parity Status |
|---|---:|---:|---|---|
| `csv_monthly_payments.csv` | `4,617 × 22` | 1,735,536 | `4BA99FDCC9357C3816438AF6E45324C0737C314AAE7C6E64F6E0BF65D7CE4A64` | **EXACT (5-Way)** |
| `rbi_psi_sep2026_payment_systems.csv` | `160 × 29` | 54,248 | `E579F1C97313354AB34D88D823C9DE37C06A7C85754E0CA69AF9CACB4FBF8D11` | **EXACT (5-Way)** |
| `rbi_psi_sep2026_channels.csv` | `60 × 29` | 22,516 | `5AD0DF236BAAD13B42966E635EBCD5933FC1D205B8BA02B0D36E5EF98253DF44` | **EXACT (5-Way)** |
| `rbi_psi_sep2026_infrastructure.csv` | `52 × 21` | 13,769 | `7217D85C6561F8996A6AF75ABD021D00F40849A49FE470D3DA97B35B5B5E06C7` | **EXACT (5-Way)** |
| `rbi_psi_sep2026_international.csv` | `30 × 23` | 7,972 | `C5280A31F2C89013341F1109716ECD98F8F915EE223CEDFC22790E177A0836A1` | **EXACT (5-Way)** |
| `rbi_psi_sep2026_frauds.csv` | `49 × 20` | 11,473 | `760CA664EB47D0D1DE2979C33D6825C5CC9AE8BCC114EA0B9A8849C4B18E6671` | **EXACT (5-Way)** |
| `rbi_psi_oct2026_payment_systems.csv` | `160 × 29` | 53,877 | `9C5325DB18436953B0E3BE64BBA050F151F06EC5DA662940F7D455EDB3723906` | **EXACT (5-Way)** |
| `rbi_psi_oct2026_channels.csv` | `60 × 29` | 22,330 | `BB04996B441D9A6844341DFA01D85AC38E2FD12A3099072543D538494C2652DF` | **EXACT (5-Way)** |
| `rbi_psi_oct2026_infrastructure.csv` | `52 × 21` | 13,672 | `F458803F059987E68740012FBED42889E8B12476D7DBC25F22D813F743E62EC7` | **EXACT (5-Way)** |
| `rbi_psi_oct2026_international.csv` | `30 × 23` | 7,946 | `18AF75703922A749B9FBDAAFDEE2EC0E33545549358A29D9C5E795FC049EB1D3` | **EXACT (5-Way)** |
| `rbi_psi_oct2026_frauds.csv` | `50 × 20` | 11,596 | `863BD23F020CA1E2A713C362758507B944F3D4CD926D21580E9491D8BD80BF7A` | **EXACT (5-Way)** |
| `npci_upi_monthly.csv` | `12 × 25` | 5,304 | `23521BE320BD1787ABD027BC13173B5C47B4548FEC523A3317A575304A5ED779` | **EXACT (5-Way)** |

### 4.3 Independent Control Checks (Step 2C)
- **Validator Zero-Mutation:** Running `validate_prepared_csvs.py` modified `0` of `102` non-git/non-venv workspace files (`exit 0`).
- **Staging Protection Guards:** `9/9` protected-path invocation tests (`data/processed`, `data/raw`, and subdirectories across all `4` writer scripts) exited non-zero cleanly without file changes.
- **Downstream Database & Power BI Files Untouched:** [`bharat_digital_payments.db`](../data/database/bharat_digital_payments.db) (`2,760,704` B), [`model.bim`](../powerbi/Bharat_Digital_Payments.Dataset/model.bim), and [`report.json`](../powerbi/Bharat_Digital_Payments.Report/report.json) remained bit-identical throughout verification.

---

## 5. Governance Rules, Edge Cases & Remaining Limitations

### Key Governance Edge Cases Verified
- **CSV Categories & Subtotals:** Contains **`10`** unique `category` values across `57` metrics (`19` subtotal metrics in actual CSV & [`sql/02_create_views.sql`](../sql/02_create_views.sql), superseding narrative `17` references in earlier notes), strictly preserving `125` `volume_txns` NULLs and `122` `value_inr` NULLs (`ecs_credit`, `ecs_debit`, `2023-09-01` `ppi_all`).
- **Derived PPI, Subset & Alias Guards:** `2023-09-01` `ppi_all` keeps `volume_txns` NULL while storing `614316238` in `derived_volume_txns`; `upi_ussd` carries `is_subset = True` (`81` rows); `micro_atm_aeps_cash_withdrawals` carries `is_alias_duplicate = True` (`81` rows).
- **RBI Part I `B.1.1`, Formulas & Revisions:** `B.1.1 Customer Transactions` retains `is_subtotal = True` in Part I base RBI CSVs (matching canonical baselines, while SQLite analytical view `v_monthly_payments_extended` sets `0`), `B.2.6.1` carries `is_subset = True`, Part III row `89` keeps `#\|$` sorted footnote flags, `Jauuary 2025` at `source_row = 147` is preserved verbatim alongside `January 2025`, all `188` formulas per release carry valid cached floats (`0` missing), and the `October 2026` release preserves the `+32.8581009003` ₹ crore Mobile Payments September revision.
- **NPCI Trailing Tabs & Assumed Currency:** Rows `13`, `12`, `11` (`Apr–Jun 2025`) record `had_trailing_whitespace = True` and `trailing_whitespace_fields = 'Banks\|Volume'` prior to trimming, `volume_lakh` retains 2 decimal places (`Decimal * 10`), and `value_currency_assumed = True` documents the omitted currency symbol.

### Remaining Limitations
1. **External Third-Party CSV Compilation:** Upstream compilation of `payments-monthly.csv` occurs outside this repository; Phase 12 begins reproducibility strictly at `data/raw/payments-monthly.csv`.
2. **Loud Failure on Missing Cached Excel Formula Values:** Because both verified RBI workbooks had `188/188` cached formula values and canonical SQLite schemas require `NOT NULL` numeric values, `prepare_rbi_psi.py` intentionally raises `ValueError` rather than guessing `0` or empty text if an unseen workbook contains un-cached formulas.
3. **Catalog Scope:** Canonical item catalogs, section labels, and metadata strings embedded in `prepare_csv_monthly.py`, `prepare_rbi_psi.py`, and `prepare_npci_upi.py` are validated specifically for the verified `Sep 2026` / `Oct 2026` RBI releases, `FY 2025–26` NPCI workbook, and `Nov 2019–Jul 2026` CSV schemas.

