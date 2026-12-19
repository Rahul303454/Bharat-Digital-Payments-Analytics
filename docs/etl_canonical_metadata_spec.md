# Phase 12 Canonical ETL Metadata & Serialization Specification

**Project:** Bharat Digital Payments Analytics (2019–2026)  
**Phase:** Phase 12 — Step 2A: Authoritative Metadata Specification for Reconstructing Phase 5 ETL  
**Status:** Frozen Read-Only Reference (No ETL scripts or processed CSV mutations performed in this step)

---

## 1. Purpose, Provenance & Baseline Target Inventory

This document freezes every canonical identifier, mapping, label normalization rule, provenance constant, NULL/flag rule, row-ordering convention, and exact numeric serialization rule required to reconstruct missing Phase 5 raw-to-processed ETL scripts deterministically.

### 1.1 Primary Workspace Evidence Sources
Every rule below was extracted directly from existing workspace artifacts (never guessed or invented):
1. All `12` tracked output CSVs under `data/processed/`
2. Database schema & views: [`sql/01_create_schema.sql`](../sql/01_create_schema.sql), [`sql/02_create_views.sql`](../sql/02_create_views.sql), [`sql/03_validation_queries.sql`](../sql/03_validation_queries.sql)
3. Database build & validation logic: [`src/build_database.py`](../src/build_database.py), [`src/validate_database.py`](../src/validate_database.py)
4. Phase 5 planning & preparation reports: [`docs/data_preparation_plan.md`](data_preparation_plan.md), [`docs/sqlite_database_design.md`](sqlite_database_design.md), [`reports/csv_preparation_report.md`](../reports/csv_preparation_report.md), [`reports/rbi_sep2026_preparation_report.md`](../reports/rbi_sep2026_preparation_report.md), [`reports/rbi_oct2026_preparation_report.md`](../reports/rbi_oct2026_preparation_report.md), [`reports/npci_upi_preparation_report.md`](../reports/npci_upi_preparation_report.md)

### 1.2 Baseline Raw Inputs (`data/raw/`)
Raw files are read-only and verified by SHA-256 checksum (matching [`src/validate_database.py`](../src/validate_database.py)):

| Raw Filename | Size (Bytes) | Verified SHA-256 | Source Classification |
| :--- | ---: | :--- | :--- |
| `payments-monthly.csv` | 111,642 | `E0CBEA505FDAD683D1B0A6BA813ABDD870802A0D34C7AEA2B06088D1C37F5BA6` | Third-party compiled RBI series (`compiled_csv_rbi`) |
| `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` | 505,609 | `95DF8E48EE77C979CC73A2EA9762713DBD1FD1DE51F36AFEE322F5B11CD5A1E7` | Official RBI PSI Release (`2026-09`) |
| `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` | 505,897 | `2F1A8B11F0618858E7F639DF9CA1E1509D4593EE2D3653740D5314811566230A` | Official RBI PSI Release (`2026-10`) |
| `Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx` | 18,173 | `29EB9036EED9275C4EB8BD079299E68AF84BCB4EFAFB30671DA3B78E22AAB3EE` | Official NPCI UPI Monthly (`npci_upi_official`) |

### 1.3 Target Processed Outputs (`data/processed/` — `12` CSVs)

| Output Filename | Raw Source | Rows | Cols | Size (Bytes) | Baseline SHA-256 |
| :--- | :--- | ---: | ---: | ---: | :--- |
| `csv_monthly_payments.csv` | `payments-monthly.csv` | 4,617 | 22 | 1,735,536 | `4BA99FDCC9357C3816438AF6E45324C0737C314AAE7C6E64F6E0BF65D7CE4A64` |
| `rbi_psi_sep2026_payment_systems.csv` | `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` | 160 | 29 | 54,248 | `E579F1C97313354AB34D88D823C9DE37C06A7C85754E0CA69AF9CACB4FBF8D11` |
| `rbi_psi_sep2026_channels.csv` | `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` | 60 | 29 | 22,516 | `5AD0DF236BAAD13B42966E635EBCD5933FC1D205B8BA02B0D36E5EF98253DF44` |
| `rbi_psi_sep2026_infrastructure.csv` | `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` | 52 | 21 | 13,769 | `7217D85C6561F8996A6AF75ABD021D00F40849A49FE470D3DA97B35B5B5E06C7` |
| `rbi_psi_sep2026_international.csv` | `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` | 30 | 23 | 7,972 | `C5280A31F2C89013341F1109716ECD98F8F915EE223CEDFC22790E177A0836A1` |
| `rbi_psi_sep2026_frauds.csv` | `PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX` | 49 | 20 | 11,473 | `760CA664EB47D0D1DE2979C33D6825C5CC9AE8BCC114EA0B9A8849C4B18E6671` |
| `rbi_psi_oct2026_payment_systems.csv` | `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` | 160 | 29 | 53,877 | `9C5325DB18436953B0E3BE64BBA050F151F06EC5DA662940F7D455EDB3723906` |
| `rbi_psi_oct2026_channels.csv` | `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` | 60 | 29 | 22,330 | `BB04996B441D9A6844341DFA01D85AC38E2FD12A3099072543D538494C2652DF` |
| `rbi_psi_oct2026_infrastructure.csv` | `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` | 52 | 21 | 13,672 | `F458803F059987E68740012FBED42889E8B12476D7DBC25F22D813F743E62EC7` |
| `rbi_psi_oct2026_international.csv` | `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` | 30 | 23 | 7,946 | `18AF75703922A749B9FBDAAFDEE2EC0E33545549358A29D9C5E795FC049EB1D3` |
| `rbi_psi_oct2026_frauds.csv` | `PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX` | 50 | 20 | 11,596 | `863BD23F020CA1E2A713C362758507B944F3D4CD926D21580E9491D8BD80BF7A` |
| `npci_upi_monthly.csv` | `Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx` | 12 | 25 | 5,304 | `23521BE320BD1787ABD027BC13173B5C47B4548FEC523A3317A575304A5ED779` |

---

## 2. Shared Encoding, Governance & Formatting Rules

1. **File Encoding & CSV Syntax:**
   - Encoding: `utf-8` **without BOM** (`b'repo'` leading header bytes across all `12` CSVs).
   - Line terminator: Windows CRLF (`\r\n`, `lineterminator='\r\n'`), yielding `rows + 1` CRLF sequences per file.
   - Quoting: standard minimal CSV quoting (`csv.QUOTE_MINIMAL`: fields containing commas, quotes, or newlines enclosed in double quotes).
   - NULL representation: empty field `""` (never `'0'`, `'NULL'`, or `'NaN'`).
   - Boolean serialization: capitalized `'True'` / `'False'` (later parsed via `parse_bool()` in [`src/build_database.py`](../src/build_database.py)).
2. **Indian Fiscal Year Rule:**
   - April–March fiscal calendar (`month >= 4 -> FY {year}-{(year + 1) % 100:02d}`, else `FY {year - 1}-{year % 100:02d}`).
   - Verified across all `81` months in CSV (`FY 2019-20` to `FY 2026-27`), all `50` fraud months in RBI Part V (`FY 2022-23` to `FY 2026-27`), all monthly/international RBI periods, and all `12` NPCI months (`FY 2025-26`).
3. **Source Separation & Precision Governance:**
   - Third-party compiled CSV, official RBI releases (`2026-09` and `2026-10`), and official NPCI UPI figures remain strictly separate across all `12` files.
   - `is_latest_release` is **not** stored in the processed RBI CSVs; it is computed deterministically at SQLite load time by `mark_latest_release()` in [`src/build_database.py`](../src/build_database.py).

---

## 3. Specification A — Third-Party Monthly CSV (`csv_monthly_payments.csv`)

**Input:** `data/raw/payments-monthly.csv` (`81` rows × `115` columns)  
**Output:** `data/processed/csv_monthly_payments.csv` (`4,617` rows × `22` columns)

### 3.1 Exact Output Schema (`22` Columns in Order)
`report_month, fiscal_year, metric_code, category, instrument_name, original_column_base, original_volume_column, original_value_column, original_volume_unit, original_value_unit, is_subtotal, is_subset, is_alias_duplicate, volume_txns, value_inr, volume_lakh, value_crore, derived_volume_txns, is_derived_value, derivation_note, source_name, source_file`

### 3.2 Provenance Constants
- `original_volume_unit`: `'transactions'`
- `original_value_unit`: `'INR'`
- `source_name`: `'compiled_csv_rbi'`
- `source_file`: `'payments-monthly.csv'`

### 3.3 Row Ordering, Nulls, Derivation & Serialization Rules
1. **Row Ordering:** Strictly ascending by `(report_month ASC, pair_index 1..57 ASC)` matching the exact left-to-right column-pair order in `payments-monthly.csv`.
2. **Numeric Serialization (Verified `0` mismatches against `csv_monthly_payments.csv`):**
   - `volume_txns`: pure base-10 integer string without `.0` (`Int64`), or `""` when missing.
   - `value_inr`: **verbatim string** from `payments-monthly.csv` (`0` differences across `4,495` non-null rows; satisfies `<= 2` decimal places required for `value_paise` in `build_database.py`), or `""` when missing.
   - `volume_lakh`: exact `Decimal(volume_txns) / Decimal('100000')` formatted with `format(dec, 'f')` and trailing fractional zeros/dot stripped (`s.rstrip('0').rstrip('.')` when `'.' in s`), or `""` when `volume_txns` is NULL.
   - `value_crore`: exact `Decimal(value_inr) / Decimal('10000000')` formatted identically (`0` mismatches; IEEE-754 `float` differs on `113` `volume_lakh` strings and `852` `value_crore` strings).
   - **Formatting note:** Integer results omit `.0` (e.g., `2612450000000` INR → `value_crore = '261245'`).
3. **Preserved NULL Counts (`volume_txns` = `125` total; `value_inr` = `122` total):**
   - `ecs_credit`: `47` nulls in `volume_txns` / `volume_lakh`; `46` nulls in `value_inr` / `value_crore`
   - `ecs_debit`: `77` nulls in `volume_txns` / `volume_lakh`; `76` nulls in `value_inr` / `value_crore`
   - `ppi_all`: `1` null in `volume_txns` / `volume_lakh` (`2023-09-01`); `0` nulls in `value_inr` / `value_crore`
4. **Derived PPI Row (`1` Row Only — `2023-09-01`, `ppi_all`):**
   - Base `volume_txns = ''`, `volume_lakh = ''` (preserved NULL)
   - `derived_volume_txns = '614316238'` (`492,709,723` `ppi_wallets` + `121,606,515` `ppi_cards_all`)
   - `is_derived_value = 'True'` (`'False'` on all other `4,616` rows)
   - Verbatim `derivation_note`: `'Derived from PPI wallets (492,709,723) + PPI cards (121,606,515) for 2023-09-01; base source value is NULL'` (`''` on all other `4,616` rows)
5. **Subtotal Discrepancies:** Source imbalances on `2020-03-01` and `2023-09-01`–`2023-12-01` are preserved without reconciliation adjustments (documented in [`reports/csv_preparation_report.md`](../reports/csv_preparation_report.md)).

### 3.4 Complete `10`-Category & `57`-Metric Canonical Catalog
Cross-check verified `0` mismatches between `csv_monthly_payments.csv` and `metric_map` in [`sql/02_create_views.sql`](../sql/02_create_views.sql). Notice there are **`10` unique `category` values** and **`19` `is_subtotal = True` metrics** (`1,539` rows):

- `Settlement Systems` (`7` metrics; pairs `1`–`7`)
- `Large-Value Payment Systems (FMI)` (`3` metrics; pairs `8`–`10`)
- `Retail Credit Transfers` (`9` metrics; pairs `11`–`19`)
- `Debit Transfers & Direct Debits` (`5` metrics; pairs `20`–`24`)
- `Card Payments` (`7` metrics; pairs `25`–`31`)
- `Prepaid Payment Instruments` (`5` metrics; pairs `32`–`36`)
- `Paper-Based Instruments` (`3` metrics; pairs `37`–`39`)
- `Aggregate Payment Totals` (`3` metrics; pairs `40`–`42`)
- `Payment Channels` (`6` metrics; pairs `43`–`48`)
- `Cash Withdrawals` (`9` metrics; pairs `49`–`57`)

Rule for `original_volume_column` and `original_value_column`: `f"{original_column_base}, number of transactions"` and `f"{original_column_base}, value"` across all `57` pairs (`0` exceptions).

| # | `metric_code` | `category` | `instrument_name` | `original_column_base` | `is_subtotal` | `is_subset` | `is_alias_duplicate` | RBI Map (`v_monthly_payments_extended`) |
| :-: | :--- | :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| 1 | `ccil_operated_systems_all` | `Settlement Systems` | `CCIL-operated systems (government securities, forex, rupee derivatives)` | `CCIL-operated systems (government securities, forex, rupee derivatives)` | True | False | False | `Part I:A.1` |
| 2 | `ccil_gsec_clearing` | `Settlement Systems` | `CCIL government securities clearing` | `CCIL, government securities clearing` | True | False | False | `Part I:A.1.1` |
| 3 | `ccil_gsec_outright` | `Settlement Systems` | `CCIL government securities, outright trades` | `CCIL, government securities, outright trades` | False | False | False | `Part I:A.1.1.1` |
| 4 | `ccil_gsec_repo` | `Settlement Systems` | `CCIL government securities, repo` | `CCIL, government securities, repo` | False | False | False | `Part I:A.1.1.2` |
| 5 | `ccil_gsec_triparty_repo` | `Settlement Systems` | `CCIL government securities, tri-party repo` | `CCIL, government securities, tri-party repo` | False | False | False | `Part I:A.1.1.3` |
| 6 | `ccil_forex_clearing` | `Settlement Systems` | `CCIL foreign exchange clearing` | `CCIL, foreign exchange clearing` | False | False | False | `Part I:A.1.2` |
| 7 | `ccil_rupee_derivatives` | `Settlement Systems` | `CCIL rupee derivatives` | `CCIL, rupee derivatives` | False | False | False | `Part I:A.1.3` |
| 8 | `rtgs_all` | `Large-Value Payment Systems (FMI)` | `RTGS, all (large-value transfers)` | `RTGS, all (large-value transfers)` | True | False | False | `Part I:B.1` |
| 9 | `rtgs_customer` | `Large-Value Payment Systems (FMI)` | `RTGS, customer transactions` | `RTGS, customer transactions` | False | False | False | `Part I:B.1.1` |
| 10 | `rtgs_interbank` | `Large-Value Payment Systems (FMI)` | `RTGS, interbank transactions` | `RTGS, interbank transactions` | False | False | False | `Part I:B.1.2` |
| 11 | `retail_credit_transfers_all` | `Retail Credit Transfers` | `Retail credit transfers, all (AePS, APBS, ECS, IMPS, NACH, NEFT, UPI)` | `Retail credit transfers, all (AePS, APBS, ECS, IMPS, NACH, NEFT, UPI)` | True | False | False | `Part I:B.2` |
| 12 | `aeps_fund_transfers` | `Retail Credit Transfers` | `AePS fund transfers (Aadhaar-enabled)` | `AePS fund transfers (Aadhaar-enabled)` | False | False | False | `Part I:B.2.1` |
| 13 | `apbs` | `Retail Credit Transfers` | `APBS (Aadhaar payment bridge: subsidies and benefits)` | `APBS (Aadhaar payment bridge: subsidies and benefits)` | False | False | False | `Part I:B.2.2` |
| 14 | `ecs_credit` | `Retail Credit Transfers` | `ECS credit` | `ECS credit` | False | False | False | `NULL` (`has_rbi_equivalent=0`) |
| 15 | `imps` | `Retail Credit Transfers` | `IMPS (immediate payment service)` | `IMPS (immediate payment service)` | False | False | False | `Part I:B.2.3` |
| 16 | `nach_credit` | `Retail Credit Transfers` | `NACH credit (bulk payouts: salaries, dividends, pensions)` | `NACH credit (bulk payouts: salaries, dividends, pensions)` | False | False | False | `Part I:B.2.4` |
| 17 | `neft` | `Retail Credit Transfers` | `NEFT` | `NEFT` | False | False | False | `Part I:B.2.5` |
| 18 | `upi` | `Retail Credit Transfers` | `UPI` | `UPI` | False | False | False | `Part I:B.2.6` |
| 19 | `upi_ussd` | `Retail Credit Transfers` | `UPI over USSD (feature phones, no internet)` | `UPI over USSD (feature phones, no internet)` | False | True | False | `Part I:B.2.6.1` |
| 20 | `debit_transfers_all` | `Debit Transfers & Direct Debits` | `Debit transfers and direct debits, all` | `Debit transfers and direct debits, all` | True | False | False | `Part I:B.3` |
| 21 | `bhim_aadhaar_pay` | `Debit Transfers & Direct Debits` | `BHIM Aadhaar Pay` | `BHIM Aadhaar Pay` | False | False | False | `Part I:B.3.1` |
| 22 | `ecs_debit` | `Debit Transfers & Direct Debits` | `ECS debit` | `ECS debit` | False | False | False | `NULL` (`has_rbi_equivalent=0`) |
| 23 | `nach_debit` | `Debit Transfers & Direct Debits` | `NACH debit (EMIs, SIPs, bills paid by mandate)` | `NACH debit (EMIs, SIPs, bills paid by mandate)` | False | False | False | `Part I:B.3.2` |
| 24 | `netc_fastag` | `Debit Transfers & Direct Debits` | `NETC (FASTag tolls, linked to a bank account)` | `NETC (FASTag tolls, linked to a bank account)` | False | False | False | `Part I:B.3.3` |
| 25 | `card_payments_all` | `Card Payments` | `Card payments, all (excluding cash withdrawals)` | `Card payments, all (excluding cash withdrawals)` | True | False | False | `Part I:B.4` |
| 26 | `credit_card_all` | `Card Payments` | `Credit card payments` | `Credit card payments` | True | False | False | `Part I:B.4.1` |
| 27 | `credit_card_pos` | `Card Payments` | `Credit card payments at PoS terminals` | `Credit card payments at PoS terminals` | False | False | False | `Part I:B.4.1.1` |
| 28 | `credit_card_other` | `Card Payments` | `Credit card payments, other (online and elsewhere)` | `Credit card payments, other (online and elsewhere)` | False | False | False | `Part I:B.4.1.2` |
| 29 | `debit_card_all` | `Card Payments` | `Debit card payments` | `Debit card payments` | True | False | False | `Part I:B.4.2` |
| 30 | `debit_card_pos` | `Card Payments` | `Debit card payments at PoS terminals` | `Debit card payments at PoS terminals` | False | False | False | `Part I:B.4.2.1` |
| 31 | `debit_card_other` | `Card Payments` | `Debit card payments, other (online and elsewhere)` | `Debit card payments, other (online and elsewhere)` | False | False | False | `Part I:B.4.2.2` |
| 32 | `ppi_all` | `Prepaid Payment Instruments` | `Prepaid payment instruments (wallets and prepaid cards), all` | `Prepaid payment instruments (wallets and prepaid cards), all` | True | False | False | `Part I:B.5` |
| 33 | `ppi_wallets` | `Prepaid Payment Instruments` | `PPI wallets` | `PPI wallets` | False | False | False | `Part I:B.5.1` |
| 34 | `ppi_cards_all` | `Prepaid Payment Instruments` | `PPI cards` | `PPI cards` | True | False | False | `Part I:B.5.2` |
| 35 | `ppi_cards_pos` | `Prepaid Payment Instruments` | `PPI cards at PoS terminals` | `PPI cards at PoS terminals` | False | False | False | `Part I:B.5.2.1` |
| 36 | `ppi_cards_other` | `Prepaid Payment Instruments` | `PPI cards, other` | `PPI cards, other` | False | False | False | `Part I:B.5.2.2` |
| 37 | `paper_instruments_all` | `Paper-Based Instruments` | `Paper instruments (cheques and drafts), all` | `Paper instruments (cheques and drafts), all` | True | False | False | `Part I:B.6` |
| 38 | `cts_cheques` | `Paper-Based Instruments` | `Cheque Truncation System (CTS, NPCI-managed)` | `Cheque Truncation System (CTS, NPCI-managed)` | False | False | False | `Part I:B.6.1` |
| 39 | `paper_other` | `Paper-Based Instruments` | `Paper instruments, other` | `Paper instruments, other` | False | False | False | `Part I:B.6.2` |
| 40 | `total_retail_payments` | `Aggregate Payment Totals` | `Total retail payments (credit transfers, debits, cards, PPIs, paper)` | `Total retail payments (credit transfers, debits, cards, PPIs, paper)` | True | False | False | `Part I:TOTAL_RETAIL` |
| 41 | `total_payments` | `Aggregate Payment Totals` | `Total payments (RTGS and retail)` | `Total payments (RTGS and retail)` | True | False | False | `Part I:TOTAL_PAYMENTS` |
| 42 | `total_digital_payments` | `Aggregate Payment Totals` | `Total digital payments (everything but paper)` | `Total digital payments (everything but paper)` | True | False | False | `Part I:TOTAL_DIGITAL` |
| 43 | `mobile_payments_all` | `Payment Channels` | `Mobile payments (mobile app based)` | `Mobile payments (mobile app based)` | True | False | False | `Part II:1` |
| 44 | `mobile_payments_intra_bank` | `Payment Channels` | `Mobile payments, within the same bank` | `Mobile payments, within the same bank` | False | False | False | `Part II:1.1` |
| 45 | `mobile_payments_inter_bank` | `Payment Channels` | `Mobile payments, between banks` | `Mobile payments, between banks` | False | False | False | `Part II:1.2` |
| 46 | `internet_payments_all` | `Payment Channels` | `Internet payments (net banking, browser based)` | `Internet payments (net banking, browser based)` | True | False | False | `Part II:2` |
| 47 | `internet_payments_intra_bank` | `Payment Channels` | `Internet payments, within the same bank` | `Internet payments, within the same bank` | False | False | False | `Part II:2.1` |
| 48 | `internet_payments_inter_bank` | `Payment Channels` | `Internet payments, between banks` | `Internet payments, between banks` | False | False | False | `Part II:2.2` |
| 49 | `atm_cash_withdrawals_all` | `Cash Withdrawals` | `Cash withdrawals at ATMs, all` | `Cash withdrawals at ATMs, all` | True | False | False | `Part II:3` |
| 50 | `atm_cash_credit_card` | `Cash Withdrawals` | `Cash withdrawals at ATMs, using credit cards` | `Cash withdrawals at ATMs, using credit cards` | False | False | False | `Part II:3.1` |
| 51 | `atm_cash_debit_card` | `Cash Withdrawals` | `Cash withdrawals at ATMs, using debit cards` | `Cash withdrawals at ATMs, using debit cards` | False | False | False | `Part II:3.2` |
| 52 | `atm_cash_prepaid_card` | `Cash Withdrawals` | `Cash withdrawals at ATMs, using prepaid cards` | `Cash withdrawals at ATMs, using prepaid cards` | False | False | False | `Part II:3.3` |
| 53 | `pos_cash_withdrawals_all` | `Cash Withdrawals` | `Cash withdrawals at PoS terminals, all` | `Cash withdrawals at PoS terminals, all` | True | False | False | `Part II:4` |
| 54 | `pos_cash_debit_card` | `Cash Withdrawals` | `Cash withdrawals at PoS terminals, using debit cards` | `Cash withdrawals at PoS terminals, using debit cards` | False | False | False | `Part II:4.1` |
| 55 | `pos_cash_prepaid_card` | `Cash Withdrawals` | `Cash withdrawals at PoS terminals, using prepaid cards` | `Cash withdrawals at PoS terminals, using prepaid cards` | False | False | False | `Part II:4.2` |
| 56 | `micro_atm_cash_withdrawals` | `Cash Withdrawals` | `Cash withdrawals at micro ATMs (banking correspondents)` | `Cash withdrawals at micro ATMs (banking correspondents)` | True | False | False | `Part II:5` |
| 57 | `micro_atm_aeps_cash_withdrawals` | `Cash Withdrawals` | `Cash withdrawals at micro ATMs, using AePS` | `Cash withdrawals at micro ATMs, using AePS` | False | False | True | `Part II:5.1` |

---

## 4. Specification B — Official RBI Workbooks (`September 2026` & `October 2026`)

Both workbooks share identical Part I–IV row structures (`source_row` `10..115`), formula cell sets (`188` formulas per release: `112` Part I + `40` Part II + `12` Part III + `24` Part IV; `0` missing cached values; `0` formulas in Part V), footnote texts (`R168`/`R170`), and CSV column schemas.

### 4.1 Release Provenance Constants

| Attribute | September 2026 Release | October 2026 Release |
| :--- | :--- | :--- |
| `report_release` | `'2026-09'` | `'2026-10'` |
| `source_sheet` | `'September 2026'` | `'October 2026'` |
| `source_file` | `'PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX'` | `'PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX'` |
| `source_name` | `'rbi_psi_official'` | `'rbi_psi_official'` |
| `is_provisional` | `'True'` | `'True'` |
| Part V row span | `119..167` (`49` months) | `119..168` (`50` months) |
| Footnotes / Notes rows | `R168`, `R172` | `R170`, `R174` |

### 4.2 Two-Pass Formula, Cached-Value & Numeric Serialization Rules
1. **Two-Pass Excel Extraction (`openpyxl`):**
   - Pass 1 (`data_only=False`): inspect `isinstance(val, str) and val.startswith('=')` to set `volume_is_formula`, `value_is_formula`, or `is_formula` (`True` / `False`). Zero formula cells exist outside flagged Part I–IV formula rows.
   - Pass 2 (`data_only=True`): read cached numeric values; set `missing_cached_formula = (is_formula and cached_value is None)`. Both releases have `0` missing cached values.
   - **Numeric String Parity Rule:** All RBI Parts I–IV quantitative columns (`volume_lakh`, `value_crore`, `infra_count_lakh`) and Part V columns (`fraud_volume_lakh`, `fraud_value_crore`, `one_in_x_fraudulent`) serialize verbatim via **`str(cached_cell_value)`** (`0` string mismatches across all `10` CSVs). Part V `fts_bps` serializes via **`str(float(fts_raw.removesuffix(' bps').strip()))`** (`'0.240 bps'` → `'0.24'`, `'0.140 bps'` → `'0.14'`).
2. **Row Ordering:**
   - Parts I–IV: **`source_row` ascending (outer) × period column `C..F` (inner)**.
   - Part V: **`source_row` ascending** (`2022-09-01` chronologically upward).
3. **Separator Note (`R168` / `R170` Footnotes):**
   - Official RBI workbook cell text puts a space in `$ : Inclusion...`; normalized CSV `footnote_notes` removes the extra space (`$: Inclusion separately initiated from November 2019 - would have been part of other items hitherto.`).
   - Multi-symbol rows sort flags canonically and join notes with `' | '`. Observed mapping across Parts I–III (`''` where absent):

| `footnote_flags` | `footnote_notes` |
| :--- | :--- |
| `@` | `@: New inclusion w.e.f. November 2019` |
| `$` | `$: Inclusion separately initiated from November 2019 - would have been part of other items hitherto.` |
| `*` | `*: New inclusion w.e.f. September 2020; Includes only static UPI QR Code` |
| `#\|$` | `#: Data reported by Co-operative Banks, LABs and RRBs included with effect from Dec 2021. \| $: Inclusion separately initiated from November 2019 - would have been part of other items hitherto.` |

### 4.3 Period Column Mappings (Parts I–IV)

**Part I (`payment_systems`, `160` rows = `40 × 4`) & Part II (`channels`, `60` rows = `15 × 4`):**

| Vol Col | Val Col | Sep 2026 (`period_type` / `period_label` / `period_date` / `fiscal_year`) | Oct 2026 (`period_type` / `period_label` / `period_date` / `fiscal_year`) |
| :---: | :---: | :--- | :--- |
| `C` | `G` | `fiscal_year` / `'FY 2025-26'` / `''` / `'FY 2025-26'` | `fiscal_year` / `'FY 2025-26'` / `''` / `'FY 2025-26'` |
| `D` | `H` | `monthly` / `'September 2025'` / `'2025-09-01'` / `'FY 2025-26'` | `monthly` / `'October 2025'` / `'2025-10-01'` / `'FY 2025-26'` |
| `E` | `I` | `monthly` / `'August 2026'` / `'2026-08-01'` / `'FY 2026-27'` | `monthly` / `'September 2026'` / `'2026-09-01'` / `'FY 2026-27'` |
| `F` | `J` | `monthly` / `'September 2026'` / `'2026-09-01'` / `'FY 2026-27'` | `monthly` / `'October 2026'` / `'2026-10-01'` / `'FY 2026-27'` |

**Part III (`infrastructure`, `52` rows = `13 × 4`):**

| Cell Col | Sep 2026 (`period_type` / `snapshot_label` / `snapshot_date`) | Oct 2026 (`period_type` / `snapshot_label` / `snapshot_date`) |
| :---: | :--- | :--- |
| `C` | `as_on_date` / `'As on March 2026'` / `'2026-03-31'` | `as_on_date` / `'As on March 2026'` / `'2026-03-31'` |
| `D` | `monthly` / `'September 2025'` / `'2025-09-01'` | `monthly` / `'October 2025'` / `'2025-10-01'` |
| `E` | `monthly` / `'August 2026'` / `'2026-08-01'` | `monthly` / `'September 2026'` / `'2026-09-01'` |
| `F` | `monthly` / `'September 2026'` / `'2026-09-01'` | `monthly` / `'October 2026'` / `'2026-10-01'` |

**Part IV (`international`, `30` rows = `15 × 2`):**

| Vol Col | Val Col | Sep 2026 (`report_month` / `fiscal_year` / `period_label`) | Oct 2026 (`report_month` / `fiscal_year` / `period_label`) |
| :---: | :---: | :--- | :--- |
| `C` | `E` | `'2026-08-01'` / `'FY 2026-27'` / `'August 2026'` | `'2026-09-01'` / `'FY 2026-27'` / `'September 2026'` |
| `D` | `F` | `'2026-09-01'` / `'FY 2026-27'` / `'September 2026'` | `'2026-10-01'` / `'FY 2026-27'` / `'October 2026'` |

### 4.4 Part I — Payment Systems (`rbi_psi_{sep,oct}2026_payment_systems.csv`, `29` Columns)
**Columns:** `report_release, is_provisional, period_type, period_label, period_date, fiscal_year, section, subsection, item_code, item_name, original_label, is_subtotal, is_subset, footnote_flags, footnote_notes, volume_lakh, value_crore, volume_unit, value_unit, source_part, source_sheet, source_row, source_volume_cell, source_value_cell, volume_is_formula, value_is_formula, missing_cached_formula, source_name, source_file`  
**Units & Part:** `volume_unit = 'lakh'`, `value_unit = 'INR crore'`, `source_part = 'Part I'`. Note workbook section/subsection header rows `R8, R9, R17, R18, R22` are excluded from data rows.  
**Observed Subtotal Edge Case:** `B.1.1` (`Customer Transactions`, row `20`) has `is_subtotal = True` even though neither volume nor value is a formula and [`sql/02_create_views.sql`](../sql/02_create_views.sql) classifies `rtgs_customer` (`B.1.1`) as `is_subtotal = 0`. Thus Part I base CSVs contain `15` subtotal items (`14` formula items + `B.1.1`).

| `source_row` | `section` | `subsection` | `item_code` | `item_name` | `original_label` | `is_subtotal` | `is_subset` | `footnote_flags` | Formula (`vol`/`val`) |
| :-: | :--- | :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| 10 | `A. Settlement Systems` | `Financial Market Infrastructures (FMIs)` | `A.1` | `CCIL Operated Systems` | `1 CCIL Operated Systems` | True | False | `` | True / True |
| 11 | `A. Settlement Systems` | `Financial Market Infrastructures (FMIs)` | `A.1.1` | `Govt. Securities Clearing` | `1.1 Govt. Securities Clearing` | True | False | `` | True / True |
| 12 | `A. Settlement Systems` | `Financial Market Infrastructures (FMIs)` | `A.1.1.1` | `Outright` | `1.1.1 Outright` | False | False | `` | False / False |
| 13 | `A. Settlement Systems` | `Financial Market Infrastructures (FMIs)` | `A.1.1.2` | `Repo` | `1.1.2 Repo` | False | False | `` | False / False |
| 14 | `A. Settlement Systems` | `Financial Market Infrastructures (FMIs)` | `A.1.1.3` | `Tri-party Repo` | `1.1.3 Tri-party Repo` | False | False | `` | False / False |
| 15 | `A. Settlement Systems` | `Financial Market Infrastructures (FMIs)` | `A.1.2` | `Forex Clearing` | `1.2 Forex Clearing` | False | False | `` | False / False |
| 16 | `A. Settlement Systems` | `Financial Market Infrastructures (FMIs)` | `A.1.3` | `Rupee Derivatives` | `1.3 Rupee Derivatives @` | False | False | `@` | False / False |
| 19 | `B. Payment Systems` | `I Financial Market Infrastructures (FMIs)` | `B.1` | `Credit Transfers - RTGS` | `1 Credit Transfers - RTGS` | True | False | `` | True / True |
| 20 | `B. Payment Systems` | `I Financial Market Infrastructures (FMIs)` | `B.1.1` | `Customer Transactions` | `1.1 Customer Transactions` | True | False | `` | False / False |
| 21 | `B. Payment Systems` | `I Financial Market Infrastructures (FMIs)` | `B.1.2` | `Interbank Transactions` | `1.2 Interbank Transactions` | False | False | `` | False / False |
| 23 | `B. Payment Systems` | `II Retail` | `B.2` | `Credit Transfers - Retail` | `2 Credit Transfers - Retail` | True | False | `` | True / True |
| 24 | `B. Payment Systems` | `II Retail` | `B.2.1` | `AePS (Fund Transfers)` | `2.1 AePS (Fund Transfers) @` | False | False | `@` | False / False |
| 25 | `B. Payment Systems` | `II Retail` | `B.2.2` | `APBS` | `2.2 APBS $` | False | False | `$` | False / False |
| 26 | `B. Payment Systems` | `II Retail` | `B.2.3` | `IMPS` | `2.3 IMPS` | False | False | `` | False / False |
| 27 | `B. Payment Systems` | `II Retail` | `B.2.4` | `NACH Cr` | `2.4 NACH Cr $` | False | False | `$` | False / False |
| 28 | `B. Payment Systems` | `II Retail` | `B.2.5` | `NEFT` | `2.5 NEFT` | False | False | `` | False / False |
| 29 | `B. Payment Systems` | `II Retail` | `B.2.6` | `UPI` | `2.6 UPI @` | False | False | `@` | False / False |
| 30 | `B. Payment Systems` | `II Retail` | `B.2.6.1` | `of which USSD` | `2.6.1 of which USSD @` | False | True | `@` | False / False |
| 31 | `B. Payment Systems` | `II Retail` | `B.3` | `Debit Transfers and Direct Debits` | `3 Debit Transfers and Direct Debits ` | True | False | `` | True / True |
| 32 | `B. Payment Systems` | `II Retail` | `B.3.1` | `BHIM Aadhaar Pay` | `3.1 BHIM Aadhaar Pay @` | False | False | `@` | False / False |
| 33 | `B. Payment Systems` | `II Retail` | `B.3.2` | `NACH Dr` | `3.2 NACH Dr $` | False | False | `$` | False / False |
| 34 | `B. Payment Systems` | `II Retail` | `B.3.3` | `NETC (linked to bank account)` | `3.3 NETC (linked to bank account) @` | False | False | `@` | False / False |
| 35 | `B. Payment Systems` | `II Retail` | `B.4` | `Card Payments` | `4 Card Payments` | True | False | `` | True / True |
| 36 | `B. Payment Systems` | `II Retail` | `B.4.1` | `Credit Cards` | `4.1 Credit Cards ` | True | False | `` | True / True |
| 37 | `B. Payment Systems` | `II Retail` | `B.4.1.1` | `PoS based` | `4.1.1 PoS based $` | False | False | `$` | False / False |
| 38 | `B. Payment Systems` | `II Retail` | `B.4.1.2` | `Others` | `4.1.2 Others $` | False | False | `$` | False / False |
| 39 | `B. Payment Systems` | `II Retail` | `B.4.2` | `Debit Cards` | `4.2 Debit Cards` | True | False | `` | True / True |
| 40 | `B. Payment Systems` | `II Retail` | `B.4.2.1` | `PoS based` | `4.2.1 PoS based $` | False | False | `$` | False / False |
| 41 | `B. Payment Systems` | `II Retail` | `B.4.2.2` | `Others` | `4.2.2 Others $` | False | False | `$` | False / False |
| 42 | `B. Payment Systems` | `II Retail` | `B.5` | `Prepaid Payment Instruments` | `5 Prepaid Payment Instruments` | True | False | `` | True / True |
| 43 | `B. Payment Systems` | `II Retail` | `B.5.1` | `Wallets` | `5.1 Wallets` | False | False | `` | False / False |
| 44 | `B. Payment Systems` | `II Retail` | `B.5.2` | `Cards` | `5.2 Cards` | True | False | `` | True / True |
| 45 | `B. Payment Systems` | `II Retail` | `B.5.2.1` | `PoS based` | `5.2.1 PoS based $` | False | False | `$` | False / False |
| 46 | `B. Payment Systems` | `II Retail` | `B.5.2.2` | `Others` | `5.2.2 Others  $` | False | False | `$` | False / False |
| 47 | `B. Payment Systems` | `II Retail` | `B.6` | `Paper-based Instruments` | `6 Paper-based Instruments` | True | False | `` | True / True |
| 48 | `B. Payment Systems` | `II Retail` | `B.6.1` | `CTS (NPCI Managed)` | `6.1 CTS (NPCI Managed)` | False | False | `` | False / False |
| 49 | `B. Payment Systems` | `II Retail` | `B.6.2` | `Others` | `6.2 Others ` | False | False | `` | False / False |
| 50 | `B. Payment Systems` | `II Retail` | `TOTAL_RETAIL` | `Total Retail Payments (2+3+4+5+6)` | `Total Retail Payments (2+3+4+5+6)` | True | False | `` | True / True |
| 51 | `B. Payment Systems` | `II Retail` | `TOTAL_PAYMENTS` | `Total Payments (1+2+3+4+5+6)` | `Total Payments (1+2+3+4+5+6)` | True | False | `` | True / True |
| 52 | `B. Payment Systems` | `II Retail` | `TOTAL_DIGITAL` | `Total Digital Payments (1+2+3+4+5)` | `Total Digital Payments (1+2+3+4+5)` | True | False | `` | True / True |

### 4.5 Part II — Payment Modes & Channels (`rbi_psi_{sep,oct}2026_channels.csv`, `29` Columns)
**Columns:** Same `29` columns as Part I (`subsection = ''`, `source_part = 'Part II'`, `volume_unit = 'lakh'`, `value_unit = 'INR crore'`). Rows `59, 66` are section headers (`'A. Other Payment Channels'`, `'B. ATMs'`). Note trailing periods after `'3.'`, `'4.'`, `'5.'` in `original_label` are stripped from both `item_code` and `item_name`.

| `source_row` | `section` | `item_code` | `item_name` | `original_label` | `is_subtotal` | `is_subset` | `footnote_flags` | Formula (`vol`/`val`) |
| :-: | :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| 60 | `A. Other Payment Channels` | `1` | `Mobile Payments (mobile app based)` | `1 Mobile Payments (mobile app based) ` | True | False | `` | True / True |
| 61 | `A. Other Payment Channels` | `1.1` | `Intra-bank` | `1.1 Intra-bank $` | False | False | `$` | False / False |
| 62 | `A. Other Payment Channels` | `1.2` | `Inter-bank` | `1.2 Inter-bank $` | False | False | `$` | False / False |
| 63 | `A. Other Payment Channels` | `2` | `Internet Payments (Netbanking / internet browser based)` | `2 Internet Payments (Netbanking / internet browser based) @` | True | False | `@` | True / True |
| 64 | `A. Other Payment Channels` | `2.1` | `Intra-bank` | `2.1 Intra-bank @` | False | False | `@` | False / False |
| 65 | `A. Other Payment Channels` | `2.2` | `Inter-bank` | `2.2 Inter-bank @` | False | False | `@` | False / False |
| 67 | `B. ATMs` | `3` | `Cash Withdrawal at ATMs` | `3. Cash Withdrawal at ATMs $` | True | False | `$` | True / True |
| 68 | `B. ATMs` | `3.1` | `Using Credit Cards` | `3.1 Using Credit Cards $` | False | False | `$` | False / False |
| 69 | `B. ATMs` | `3.2` | `Using Debit Cards` | `3.2 Using Debit Cards $` | False | False | `$` | False / False |
| 70 | `B. ATMs` | `3.3` | `Using Pre-paid Cards` | `3.3 Using Pre-paid Cards $` | False | False | `$` | False / False |
| 71 | `B. ATMs` | `4` | `Cash Withdrawal at PoS` | `4. Cash Withdrawal at PoS $` | True | False | `$` | True / True |
| 72 | `B. ATMs` | `4.1` | `Using Debit Cards` | `4.1 Using Debit Cards $` | False | False | `$` | False / False |
| 73 | `B. ATMs` | `4.2` | `Using Pre-paid Cards` | `4.2 Using Pre-paid Cards $` | False | False | `$` | False / False |
| 74 | `B. ATMs` | `5` | `Cash Withdrawal at Micro ATMs` | `5. Cash Withdrawal at Micro ATMs @` | True | False | `@` | True / True |
| 75 | `B. ATMs` | `5.1` | `AePS` | `5.1 AePS @` | False | False | `@` | False / False |

**Revision Audit Preservation (`Mobile Payments` `September 2026`):** `rbi_psi_oct2026_channels.csv` updates September 2026 Part II values relative to `rbi_psi_sep2026_channels.csv` by `+32.8581009003` (`item_code='1'`), `+1.1224652` (`item_code='1.1'`), and `+31.7356357` (`item_code='1.2'`) ₹ crore (exact Decimal deltas verified in [`src/validate_database.py`](../src/validate_database.py)).

### 4.6 Part III — Payment Infrastructures (`rbi_psi_{sep,oct}2026_infrastructure.csv`, `21` Columns)
**Columns:** `report_release, is_provisional, period_type, snapshot_label, snapshot_date, item_code, item_name, original_label, is_subtotal, footnote_flags, footnote_notes, infra_count_lakh, unit, source_part, source_sheet, source_row, source_cell, is_formula, missing_cached_formula, source_name, source_file`  
**Constants:** `unit = 'lakh'`, `source_part = 'Part III'`.

| `source_row` | `item_code` | `item_name` | `original_label` | `is_subtotal` | `footnote_flags` | `is_formula` |
| :-: | :--- | :--- | :--- | :---: | :---: | :---: |
| 82 | `1` | `Number of Cards` | `1 Number of Cards ` | True | `` | True |
| 83 | `1.1` | `Credit Cards` | `1.1 Credit Cards` | False | `` | False |
| 84 | `1.2` | `Debit Cards` | `1.2 Debit Cards` | False | `` | False |
| 85 | `2` | `Number of PPIs` | `2 Number of PPIs @` | True | `@` | True |
| 86 | `2.1` | `Wallets` | `2.1 Wallets @` | False | `@` | False |
| 87 | `2.2` | `Cards` | `2.2 Cards @` | False | `@` | False |
| 88 | `3` | `Number of ATMs and CRMs` | `3 Number of ATMs and CRMs` | True | `` | True |
| 89 | `3.1` | `Bank owned ATMs and CRMs` | `3.1 Bank owned ATMs$ and CRMs#` | False | `#\|$` | False |
| 90 | `3.2` | `White Label ATMs` | `3.2 White Label ATMs $` | False | `$` | False |
| 91 | `4` | `Number of Micro ATMs` | `4 Number of Micro ATMs @` | False | `@` | False |
| 92 | `5` | `Number of PoS Terminals` | `5 Number of PoS Terminals ` | False | `` | False |
| 93 | `6` | `Bharat QR` | `6 Bharat QR @` | False | `@` | False |
| 94 | `7` | `UPI QR` | `7 UPI QR *` | False | `*` | False |

### 4.7 Part IV — International Payment Modes (`rbi_psi_{sep,oct}2026_international.csv`, `23` Columns)
**Columns:** `report_release, is_provisional, report_month, fiscal_year, period_label, item_code, item_name, original_label, is_subtotal, volume_lakh, value_crore, volume_unit, value_unit, source_part, source_sheet, source_row, source_volume_cell, source_value_cell, volume_is_formula, value_is_formula, missing_cached_formula, source_name, source_file`  
**Constants:** `volume_unit = 'lakh'`, `value_unit = 'INR crore'`, `source_part = 'Part IV'`. Note trailing periods on `'1.'`, `'2.'`, `'3.'` are stripped in `item_code` / `item_name`.

| `source_row` | `item_code` | `item_name` | `original_label` | `is_subtotal` | Formula (`vol`/`val`) |
| :-: | :--- | :--- | :--- | :---: | :---: |
| 101 | `1` | `Card Payments` | `1. Card Payments` | True | True / True |
| 102 | `1.1` | `Credit Cards` | `1.1 Credit Cards ` | True | True / True |
| 103 | `1.1.1` | `PoS based` | `1.1.1 PoS based ` | False | False / False |
| 104 | `1.1.2` | `Online` | `1.1.2 Online ` | False | False / False |
| 105 | `1.2` | `Debit Cards` | `1.2 Debit Cards` | True | True / True |
| 106 | `1.2.1` | `PoS based` | `1.2.1 PoS based ` | False | False / False |
| 107 | `1.2.2` | `Online` | `1.2.2 Online ` | False | False / False |
| 108 | `2` | `Prepaid Payment Instruments` | `2. Prepaid Payment Instruments` | True | True / True |
| 109 | `2.1` | `PoS based` | `2.1 PoS based ` | False | False / False |
| 110 | `2.2` | `Online` | `2.2 Online ` | False | False / False |
| 111 | `3` | `Cash Withdrawal at ATMs` | `3. Cash Withdrawal at ATMs ` | True | True / True |
| 112 | `3.1` | `Using Credit Cards` | `3.1 Using Credit Cards ` | False | False / False |
| 113 | `3.2` | `Using Debit Cards` | `3.2 Using Debit Cards` | False | False / False |
| 114 | `3.3` | `Using PPIs` | `3.3 Using PPIs` | False | False / False |
| 115 | `TOTAL_INTERNATIONAL` | `Total International Payments` | `Total International Payments` | True | True / True |

### 4.8 Part V — Domestic Payment Frauds (`rbi_psi_{sep,oct}2026_frauds.csv`, `20` Columns)
**Columns:** `report_release, is_provisional, report_month, fiscal_year, raw_month_label, month_label_corrected, label_was_corrected, fraud_volume_lakh, fraud_value_crore, one_in_x_fraudulent, fts_raw, fts_bps, volume_unit, value_unit, fts_unit, source_part, source_sheet, source_row, source_name, source_file`  
**Constants:** `volume_unit = 'lakh'`, `value_unit = 'INR crore'`, `fts_unit = 'bps'`, `source_part = 'Part V'`.

**Source Column Mapping (`R119..R167` Sep / `R119..R168` Oct):**
- Col `B`: `raw_month_label` (`Jauuary 2025` at `source_row = 147` maps via explicit typo dictionary `{'Jauuary': 'January'}` → `month_label_corrected = 'January 2025'`, `label_was_corrected = True`, `report_month = '2025-01-01'`; all other `48`/`49` rows keep `month_label_corrected == raw_month_label`, `label_was_corrected = False`).
- Col `C`: `fraud_volume_lakh` (`str(cell.value)`)
- Col `D`: `fraud_value_crore` (`str(cell.value)`)
- Col `E`: `one_in_x_fraudulent` (`str(cell.value)`)
- Col `F`: `fts_raw` (`str(cell.value).strip()`, e.g., `'0.140 bps'`); `fts_bps = str(float(fts_raw.removesuffix(' bps').strip()))` (note trailing `'0'` dropped on `7` rows: `2024-05-01`, `2024-08-01`, `2025-01-01`, `2025-07-01`, `2025-09-01`, `2025-12-01`, `2026-06-01`).

---

## 5. Specification C — Official NPCI UPI Monthly (`npci_upi_monthly.csv`)

**Input:** `data/raw/Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx` (Sheet: `Product Statistics`, `A1:D13`)  
**Output:** `data/processed/npci_upi_monthly.csv` (`12` rows × `25` columns)

### 5.1 Exact Output Schema (`25` Columns in Order)
`report_month, fiscal_year, original_month_label, live_banks_count, volume_mn, volume_lakh, value_crore, banks_unit, volume_unit, value_unit, value_currency_assumed, value_unit_note, raw_banks_text, raw_volume_text, raw_value_text, had_trailing_whitespace, trailing_whitespace_fields, original_month_header, original_banks_header, original_volume_header, original_value_header, source_sheet, source_row, source_name, source_file`

### 5.2 Constant Provenance, Header & Assumption Strings
- `banks_unit`: `'banks'`
- `volume_unit`: `'millions'`
- `value_unit`: `'INR crore (assumed)'`
- `value_currency_assumed`: `'True'`
- `value_unit_note`: `"Source header prints 'Value (In Cr.)' without explicit currency symbol; INR crore assumed"`
- `original_month_header`: `'Month'`
- `original_banks_header`: `'No. of Banks live on UPI'`
- `original_volume_header`: `'Volume (In Mn.)'`
- `original_value_header`: `'Value (In Cr.)'`
- `source_sheet`: `'Product Statistics'`
- `source_name`: `'npci_upi_official'`
- `source_file`: `'Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx'`

### 5.3 Cleaning, Whitespace Audit & Decimal Rules
1. **Row Ordering:** Raw sheet is reverse-chronological (`row 2 = March-2026` down to `row 13 = April-2025`). Output sorts chronologically ascending by `report_month` (`source_row` `13` down to `2`).
2. **Trailing Whitespace Audit:**
   - Before stripping, detect trailing `\t` / whitespace on columns `B` (`Banks`), `C` (`Volume`), `D` (`Value`).
   - `raw_banks_text`, `raw_volume_text`, `raw_value_text` store the **stripped** Indian comma-formatted text strings (e.g., raw `'668\t'` becomes `raw_banks_text = '668'`).
   - If whitespace existed on `B` and `C`, set `had_trailing_whitespace = 'True'` and `trailing_whitespace_fields = 'Banks|Volume'`; otherwise `'False'` and `''`.
3. **Numeric Parsing & Serialization:**
   - Validate Indian comma-grouped strings with `r'^\d{1,3}(,\d{2,3})*(\.\d+)?$'` and strip commas.
   - `live_banks_count`: pure integer string (`int`).
   - `volume_mn`: `Decimal(stripped_volume)` preserving exact source decimal places (`2` decimal places).
   - `volume_lakh`: `str(Decimal(volume_mn) * Decimal('10'))`, keeping `2` decimal places (e.g., `'17893.42' * Decimal('10') -> '178934.20'`).
   - `value_crore`: `Decimal(stripped_value)` preserving exact source decimal places (`2` decimal places).

### 5.4 Complete `12`-Row Provenance & Verification Table

| `source_row` | `report_month` | `fiscal_year` | `original_month_label` | `raw_banks_text` | `raw_volume_text` | `volume_mn` | `volume_lakh` | `raw_value_text` | `value_crore` | `had_trailing_whitespace` | `trailing_whitespace_fields` |
| :-: | :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | :---: | :--- |
| 13 | `2025-04-01` | `FY 2025-26` | `April-2025` | `668` | `17,893.42` | `17893.42` | `178934.20` | `23,94,925.87` | `2394925.87` | True | `Banks\|Volume` |
| 12 | `2025-05-01` | `FY 2025-26` | `May-2025` | `673` | `18,677.46` | `18677.46` | `186774.60` | `25,14,297.01` | `2514297.01` | True | `Banks\|Volume` |
| 11 | `2025-06-01` | `FY 2025-26` | `June-2025` | `675` | `18,395.01` | `18395.01` | `183950.10` | `24,03,930.69` | `2403930.69` | True | `Banks\|Volume` |
| 10 | `2025-07-01` | `FY 2025-26` | `July-2025` | `684` | `19,467.95` | `19467.95` | `194679.50` | `25,08,498.09` | `2508498.09` | False | `` |
| 9 | `2025-08-01` | `FY 2025-26` | `August-2025` | `688` | `20,008.31` | `20008.31` | `200083.10` | `24,85,472.91` | `2485472.91` | False | `` |
| 8 | `2025-09-01` | `FY 2025-26` | `September-2025` | `686` | `19,633.43` | `19633.43` | `196334.30` | `24,89,736.54` | `2489736.54` | False | `` |
| 7 | `2025-10-01` | `FY 2025-26` | `October-2025` | `683` | `20,700.92` | `20700.92` | `207009.20` | `27,27,790.68` | `2727790.68` | False | `` |
| 6 | `2025-11-01` | `FY 2025-26` | `November-2025` | `684` | `20,466.98` | `20466.98` | `204669.80` | `26,31,632.63` | `2631632.63` | False | `` |
| 5 | `2025-12-01` | `FY 2025-26` | `December-2025` | `685` | `21,634.67` | `21634.67` | `216346.70` | `27,96,712.73` | `2796712.73` | False | `` |
| 4 | `2026-01-01` | `FY 2025-26` | `January-2026` | `691` | `21,703.44` | `21703.44` | `217034.40` | `28,33,481.22` | `2833481.22` | False | `` |
| 3 | `2026-02-01` | `FY 2025-26` | `February-2026` | `694` | `20,394.18` | `20394.18` | `203941.80` | `26,84,229.29` | `2684229.29` | False | `` |
| 2 | `2026-03-01` | `FY 2025-26` | `March-2026` | `705` | `22,641.11` | `22641.11` | `226411.10` | `29,52,542.05` | `2952542.05` | False | `` |

---

## 6. Documented Ambiguities, Conflicts & Spec Discrepancies

Every minor conflict uncovered across planning documents, reports, and actual outputs is recorded explicitly below:

1. **CSV `category` Count (`10` Actual vs. `8` Mentioned Earlier):** Actual `csv_monthly_payments.csv` and [`sql/02_create_views.sql`](../sql/02_create_views.sql) contain **`10` unique categories** summing to `57` metrics (`Settlement Systems`, `Large-Value Payment Systems (FMI)`, `Retail Credit Transfers`, `Debit Transfers & Direct Debits`, `Card Payments`, `Prepaid Payment Instruments`, `Paper-Based Instruments`, `Aggregate Payment Totals`, `Payment Channels`, `Cash Withdrawals`). Reconstructed ETL scripts must use all **`10`** canonical categories.
2. **CSV `is_subtotal` Count (`19` Actual vs. `17` Prose Notes):** [`reports/csv_preparation_report.md`](../reports/csv_preparation_report.md) line 33 and [`docs/sqlite_database_design.md`](sqlite_database_design.md) line 48 refer to `17` subtotal metrics in narrative text, whereas actual `csv_monthly_payments.csv` and `metric_map` in [`sql/02_create_views.sql`](../sql/02_create_views.sql) both contain **`19`** `is_subtotal = True` metrics (`14` in Part I + `5` in Part II).
3. **RBI Part I `B.1.1` (`Customer Transactions`) Subtotal Conflict:** Base CSVs `rbi_psi_{sep,oct}2026_payment_systems.csv` mark `B.1.1` as `is_subtotal = True` (yielding `15` Part I subtotals even though `B.1.1` has `volume_is_formula = False`), whereas `csv_monthly_payments.csv` (`rtgs_customer`) and `v_monthly_payments_extended` (`metric_map`) mark `B.1.1` as `is_subtotal = False`/`0`. Preserve `True` in Part I base RBI CSVs for exact baseline parity.
4. **Draft Plan Omissions vs. Actual Outputs:** [`docs/data_preparation_plan.md`](data_preparation_plan.md) Section 9 proposed `is_latest_release` on RBI CSVs and a separate `cross_source_reconciliation.csv`. Neither exists in `data/processed/`; `is_latest_release` is computed during SQLite ingestion in [`src/build_database.py`](../src/build_database.py) and reconciliation is exposed via `v_upi_source_reconciliation`.
5. **Dataset-Specific Number Serialization Styles:** Three serialization styles coexist across `data/processed/`: normalized fixed `Decimal` with trimmed trailing zeros (`csv_monthly_payments.csv`), `Decimal * Decimal('10')` keeping 2 decimal places (`npci_upi_monthly.csv`), and cached Excel `float` string formatting via `str(val)` / `str(float(...))` (`rbi_psi_*.csv` including `fts_bps`). Reconstructed scripts must match each dataset's observed serializer verbatim to achieve SHA-256 parity.
6. **Unobserved Missing-Cached-Formula Handling:** Both RBI workbooks have `0` missing cached formula values (`188/188` cached present in each). While [`sql/01_create_schema.sql`](../sql/01_create_schema.sql) requires `NOT NULL` on RBI quantitative columns, how a future workbook with `cached_value is None` would be handled (abort vs blank string) is unresolved by existing CSV evidence and should fail loudly by default.

