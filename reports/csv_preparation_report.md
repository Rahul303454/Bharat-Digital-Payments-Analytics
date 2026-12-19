# CSV Preparation & Validation Report (`csv_monthly_payments.csv`)

**Project:** Bharat Digital Payments Analytics (2019–2026)  
**Phase:** Phase 5 — Data Preparation Implementation, Step 1  
**Input:** `data/raw/payments-monthly.csv` (`81` rows × `115` columns, read-only)  
**Output:** `data/processed/csv_monthly_payments.csv` (`4,617` rows × `22` columns, UTF-8)

---

## 1. Transformation Summary

- Reshaped all `81` monthly rows and all `57` paired transaction-count/value columns into a tidy normalized table (`81 × 57 = 4,617` records) without dropping any source row or metric.
- Standardized `report_month` to ISO `YYYY-MM-DD` and derived Indian April–March `fiscal_year` (`FY 2019-20` to `FY 2026-27`).
- Preserved full source traceability (`metric_code`, `category`, `instrument_name`, `original_column_base`, `original_volume_column`, `original_value_column`, `original_volume_unit = 'transactions'`, `original_value_unit = 'INR'`, `source_name = 'compiled_csv_rbi'`, `source_file = 'payments-monthly.csv'`).
- Preserved original-unit values (`volume_txns` as nullable `Int64`, `value_inr` as `float64`) alongside RBI-compatible scaled columns (`volume_lakh = volume_txns / 100_000`, `value_crore = value_inr / 10_000_000`) computed via `decimal.Decimal` with zero intermediate rounding.

---

## 2. Schema Overview (`22` Columns)

| Column | Type | Nullable | Purpose |
| :--- | :--- | :---: | :--- |
| `report_month` | `string` (`YYYY-MM-DD`) | No | Monthly reporting date (`2019-11-01` – `2026-07-01`) |
| `fiscal_year` | `string` | No | Indian fiscal year (`FY 2019-20` – `FY 2026-27`) |
| `metric_code` | `string` | No | Canonical metric identifier (`57` unique codes) |
| `category` | `string` | No | Payment domain group |
| `instrument_name` | `string` | No | Clean metric/instrument label |
| `original_column_base` | `string` | No | Exact raw header prefix before metric type |
| `original_volume_column` | `string` | No | Exact raw transaction-count column name |
| `original_value_column` | `string` | No | Exact raw value column name |
| `original_volume_unit` | `string` | No | `'transactions'` |
| `original_value_unit` | `string` | No | `'INR'` |
| `is_subtotal` | `bool` | No | Marks parent/aggregate series (`17` metrics) |
| `is_subset` | `bool` | No | Marks `"of which"` subset (`upi_ussd` under `upi`) |
| `is_alias_duplicate` | `bool` | No | `True` only for `micro_atm_aeps_cash_withdrawals` (excluded from aggregates) |
| `volume_txns` | `Int64` | Yes | Observed transaction count (nullable integer) |
| `value_inr` | `float64` | Yes | Observed monetary value in ₹1 |
| `volume_lakh` | `float64` | Yes | Scaled transaction volume (`volume_txns / 100_000`) |
| `value_crore` | `float64` | Yes | Scaled monetary value (`value_inr / 10_000_000`) |
| `derived_volume_txns` | `Int64` | Yes | `614316238` only for `2023-09-01` `ppi_all`; `NULL` elsewhere |
| `is_derived_value` | `bool` | No | `True` only for `2023-09-01` `ppi_all` (`1` row) |
| `derivation_note` | `string` | Yes | Derivation explanation where `is_derived_value = True` |
| `source_name` | `string` | No | `'compiled_csv_rbi'` |
| `source_file` | `string` | No | `'payments-monthly.csv'` |

---

## 3. Validation Check Results (All Passed)

| Check | Expected | Measured Result | Status |
| :--- | :--- | :--- | :---: |
| Monthly coverage & count | `81` unique months (`2019-11-01` – `2026-07-01`) | `81` unique months (`2019-11-01` – `2026-07-01`) | Pass |
| Metric & row completeness | `57` metrics × `81` months = `4,617` rows | `57` metrics, `4,617` rows × `22` cols | Pass |
| Duplicate dates / keys | `0` duplicate `(report_month, metric_code)` | `0` duplicates | Pass |
| Missingness preservation (`volume_txns`) | `ecs_credit`: `47`, `ecs_debit`: `77`, `ppi_all`: `1` | `{'ecs_credit': 47, 'ecs_debit': 77, 'ppi_all': 1}` | Pass |
| Missingness preservation (`value_inr`) | `ecs_credit`: `46`, `ecs_debit`: `76` | `{'ecs_credit': 46, 'ecs_debit': 76}` | Pass |
| `2023-09-01` PPI derivation | Base `volume_txns = NULL`; `derived_volume_txns = 614316238`, `is_derived_value = True` | Verified exact match on `2023-09-01` `ppi_all` | Pass |
| Micro-ATM duplicate retention | Both series identical & retained; `micro_atm_aeps_cash_withdrawals` flagged `is_alias_duplicate = True` | Exact match = `True`; alias flagged on `1` series (`81` rows) | Pass |
| Integer & precision validation | Exact `Int64` parity; `0` precision loss vs `Decimal` | Exact `Int64` parity = `True`; max abs/rel diff = `0.0` | Pass |
| Read-back validation | Clean `pandas.read_csv` with strict schema dtypes | Read back `(4617, 22)` with zero type errors | Pass |

---

## 4. Documented Subtotal Discrepancies (Preserved As-Is)

Published totals were **not** forced to balance; the following source discrepancies from `payments-monthly.csv` remain preserved and documented:
- **`2023-09-01`:** `ppi_all` `volume_txns` is `NULL` while `Total retail payments` (`13,199,038,216`) includes the missing `614,316,238` (`ppi_wallets + ppi_cards`). `Debit card payments, txns` (`183,904,344`) differs from `PoS + other` (`183,934,149`) by `-29,805`.
- **`2023-10-01`:** `Mobile payments, value` differs from `same bank + between banks` by `-2,571.10`; `Cash withdrawals at ATMs, value` differs from `credit + debit + prepaid` by `-98.99`.
- **`2023-11-01`:** `PPI all, value` differs from `wallets + cards` by `-10.03`; `PPI cards, value` differs from `PoS + other` by `+2.54`; `Total retail payments, value` differs from component sum by `+7.52`.
- **`2023-12-01`:** `Mobile payments, txns` differs from `same bank + between banks` by `+4`; `Debit card, value` differs from `PoS + other` by `+11.05`; `PPI all, value` differs from `wallets + cards` by `-8.40`; `Total retail payments, value` differs from component sum by `+33.47`.
- **`2020-03-01`:** `ECS debit` has `value_inr = 1,000,000` while `volume_txns` is `NULL`.

