# RBI October 2026 Workbook Preparation & Validation Report

**Project:** Bharat Digital Payments Analytics (2019–2026)  
**Phase:** Phase 5 — Data Preparation Implementation, Step 3  
**Input:** `data/raw/PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` (Sheet: `October 2026`, read-only)  
**Baseline Hash:** `2F1A8B11F0618858E7F639DF9CA1E1509D4593EE2D3653740D5314811566230A`

---

## 1. Output Files & Dimensions

All five sections of the RBI October 2026 report were extracted into separate UTF-8 CSV files in `data/processed/`, matching the exact column schemas of the September 2026 prepared files:

| Output File | Source Section | Rows | Cols | Size (Bytes) | Reporting Periods Covered |
| :--- | :--- | ---: | ---: | ---: | :--- |
| `rbi_psi_oct2026_payment_systems.csv` | Part I (`R10`–`R52`, `40` items) | 160 | 29 | 53,877 | `FY 2025-26`, `October 2025`, `September 2026`, `October 2026` |
| `rbi_psi_oct2026_channels.csv` | Part II (`R60`–`R75`, `15` items) | 60 | 29 | 22,330 | `FY 2025-26`, `October 2025`, `September 2026`, `October 2026` |
| `rbi_psi_oct2026_infrastructure.csv` | Part III (`R82`–`R94`, `13` items) | 52 | 21 | 13,672 | `As on March 2026` (`2026-03-31`), `October 2025`, `September 2026`, `October 2026` |
| `rbi_psi_oct2026_international.csv` | Part IV (`R101`–`R115`, `15` items) | 30 | 23 | 7,946 | `September 2026` (`2026-09-01`), `October 2026` (`2026-10-01`) |
| `rbi_psi_oct2026_frauds.csv` | Part V (`R119`–`R168`) | 50 | 20 | 11,596 | `September 2022` – `October 2026` (`50` consecutive months) |

---

## 2. Key Preparation & Formula Checks

1. **Two-Pass Excel Formula Handling (`openpyxl`):**
   - Pass 1 (`data_only=False`) identified **`188` formula cells** across the workbook and recorded `volume_is_formula` / `value_is_formula` / `is_formula` flags.
   - Pass 2 (`data_only=True`) verified **`0` missing cached formula results** (`missing_cached_formula = False` across all rows).
   - Independent Python recomputation of all `188` formula cells and all parent-child subtotal rows across Parts I–IV showed **`0` mismatches** (`> 1e-6`).
2. **Traceability, Metadata & Part I Disambiguation:**
   - `report_release = '2026-10'`, `is_provisional = True`, `source_name = 'rbi_psi_official'`, `source_file = 'PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX'`, `source_sheet = 'October 2026'`, `source_row`, and exact cell coordinates preserved on every row.
   - `original_label`, `footnote_flags`, and `footnote_notes` preserved; `B.2.6.1` (`2.6.1 of which USSD @`) flagged `is_subset = True`; Section A and B codes prefixed (`A.*`, `B.*`) with `0` duplicate keys.
   - Schema parity with the September 2026 CSVs verified (`True` across all 5 files).
3. **Part V (`Jauuary 2025`, `FTS`, and `October 2026` Addition):**
   - `raw_month_label = 'Jauuary 2025'` preserved verbatim at `source_row = 147` (`month_label_corrected = 'January 2025'`, `label_was_corrected = True`, `report_month = '2025-01-01'`).
   - `fts_raw` preserves `'0.127 bps'` notation alongside numeric `fts_bps`.
   - New row added in October release (`source_row = 168`, `2026-10-01`, `October 2026`): fraud volume `4.13` lakh, fraud value `599.25` ₹ crore, `one_in_x_fraudulent = 72,693.130242`, `fts_raw = '0.175 bps'` (`0.175`).

---

## 3. September 2026 vs. October 2026 Overlap Comparison

| Section & Overlapping Period | Items Compared | Differences Found | Exact Verified Findings |
| :--- | ---: | ---: | :--- |
| Part I (`FY 2025-26` & `September 2026`) | 40 × 2 | **0** | `max_abs_vol_diff = 0.0`, `max_abs_val_diff = 0.0` |
| Part II (`FY 2025-26`) | 15 | **0** | Exact match across all volumes and values |
| Part II (`September 2026`) | 15 | **3** | Volumes match (`0.0`); **Mobile Payments Value** revised upward in October release:<br>• `1 Mobile Payments (mobile app based)`: `3,977,993.548757` → `3,978,026.406858` Cr (`+32.858101 Cr`)<br>• `1.1 Intra-bank`: `744,123.874814` → `744,124.997279` Cr (`+1.122465 Cr`)<br>• `1.2 Inter-bank`: `3,233,869.673943` → `3,233,901.409579` Cr (`+31.735636 Cr`) |
| Part III (`As on March 2026` & `September 2026`) | 13 × 2 | **0** | Exact match across all infrastructure counts |
| Part IV (`September 2026`) | 15 | **0** | Exact match across all international volumes and values |
| Part V (`September 2022` – `September 2026`) | 49 months | **0** | `max_abs_diff = 0.0` across all 4 fraud columns; October adds `October 2026` (`50`th month) |

---

## 4. Validation Summary (All Passed)

| Check | Result | Status |
| :--- | :--- | :---: |
| Section separation, dimensions & schema parity | `160`, `60`, `52`, `30`, `50` rows; exact schema match with September 2026 CSVs | **PASS** |
| Unique composite keys & numeric missingness | `0` duplicate keys; `0` missing numeric values across all 5 files | **PASS** |
| Part V coverage & monthly continuity | `50` consecutive months (`2022-09-01` – `2026-10-01`), `1`-month step = `49` | **PASS** |
| Formula & cached-value consistency | `188/188` formulas recomputed; `0` missing cached values; `0` parent-child mismatches | **PASS** |
| Source-to-output consistency | `0` label mismatches; `max_abs_diff = 0.0` across all cells vs workbook | **PASS** |
| Raw workbook SHA-256 verification | `2F1A8B11F0618858E7F639DF9CA1E1509D4593EE2D3653740D5314811566230A` (`Match = True`) | **PASS** |

