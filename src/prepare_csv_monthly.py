"""Reconstruct Phase 5 Step 1: prepare third-party monthly CSV payments dataset.

Reads data/raw/payments-monthly.csv read-only, validates input integrity and exact
57 paired columns across 81 months, reshapes to long format preserving NULLs,
Decimal precision, derived Sep 2023 PPI metadata, and Micro-ATM alias flags,
and writes UTF-8 CRLF CSV strictly to a staging directory.
"""

from __future__ import annotations

import argparse
import csv
from datetime import datetime
from decimal import Decimal, InvalidOperation
import hashlib
from pathlib import Path
import re

DEFAULT_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_INPUT = DEFAULT_ROOT / "data" / "raw" / "payments-monthly.csv"
DEFAULT_OUTPUT = DEFAULT_ROOT / "data" / "processed_staging" / "phase12" / "csv_monthly_payments.csv"

EXPECTED_RAW_SHA256 = "E0CBEA505FDAD683D1B0A6BA813ABDD870802A0D34C7AEA2B06088D1C37F5BA6"
SOURCE_NAME = "compiled_csv_rbi"
ORIGINAL_VOLUME_UNIT = "transactions"
ORIGINAL_VALUE_UNIT = "INR"

OUTPUT_COLUMNS: list[str] = [
    "report_month",
    "fiscal_year",
    "metric_code",
    "category",
    "instrument_name",
    "original_column_base",
    "original_volume_column",
    "original_value_column",
    "original_volume_unit",
    "original_value_unit",
    "is_subtotal",
    "is_subset",
    "is_alias_duplicate",
    "volume_txns",
    "value_inr",
    "volume_lakh",
    "value_crore",
    "derived_volume_txns",
    "is_derived_value",
    "derivation_note",
    "source_name",
    "source_file",
]

# Canonical 57-metric catalog from docs/etl_canonical_metadata_spec.md (ordered 1..57).
# Each tuple: (metric_code, category, instrument_name, original_column_base, is_subtotal, is_subset, is_alias_duplicate)
METRIC_SPECS: tuple[tuple[str, str, str, str, bool, bool, bool], ...] = (
    ("ccil_operated_systems_all", "Settlement Systems", "CCIL-operated systems (government securities, forex, rupee derivatives)", "CCIL-operated systems (government securities, forex, rupee derivatives)", True, False, False),
    ("ccil_gsec_clearing", "Settlement Systems", "CCIL government securities clearing", "CCIL, government securities clearing", True, False, False),
    ("ccil_gsec_outright", "Settlement Systems", "CCIL government securities, outright trades", "CCIL, government securities, outright trades", False, False, False),
    ("ccil_gsec_repo", "Settlement Systems", "CCIL government securities, repo", "CCIL, government securities, repo", False, False, False),
    ("ccil_gsec_triparty_repo", "Settlement Systems", "CCIL government securities, tri-party repo", "CCIL, government securities, tri-party repo", False, False, False),
    ("ccil_forex_clearing", "Settlement Systems", "CCIL foreign exchange clearing", "CCIL, foreign exchange clearing", False, False, False),
    ("ccil_rupee_derivatives", "Settlement Systems", "CCIL rupee derivatives", "CCIL, rupee derivatives", False, False, False),
    ("rtgs_all", "Large-Value Payment Systems (FMI)", "RTGS, all (large-value transfers)", "RTGS, all (large-value transfers)", True, False, False),
    ("rtgs_customer", "Large-Value Payment Systems (FMI)", "RTGS, customer transactions", "RTGS, customer transactions", False, False, False),
    ("rtgs_interbank", "Large-Value Payment Systems (FMI)", "RTGS, interbank transactions", "RTGS, interbank transactions", False, False, False),
    ("retail_credit_transfers_all", "Retail Credit Transfers", "Retail credit transfers, all (AePS, APBS, ECS, IMPS, NACH, NEFT, UPI)", "Retail credit transfers, all (AePS, APBS, ECS, IMPS, NACH, NEFT, UPI)", True, False, False),
    ("aeps_fund_transfers", "Retail Credit Transfers", "AePS fund transfers (Aadhaar-enabled)", "AePS fund transfers (Aadhaar-enabled)", False, False, False),
    ("apbs", "Retail Credit Transfers", "APBS (Aadhaar payment bridge: subsidies and benefits)", "APBS (Aadhaar payment bridge: subsidies and benefits)", False, False, False),
    ("ecs_credit", "Retail Credit Transfers", "ECS credit", "ECS credit", False, False, False),
    ("imps", "Retail Credit Transfers", "IMPS (immediate payment service)", "IMPS (immediate payment service)", False, False, False),
    ("nach_credit", "Retail Credit Transfers", "NACH credit (bulk payouts: salaries, dividends, pensions)", "NACH credit (bulk payouts: salaries, dividends, pensions)", False, False, False),
    ("neft", "Retail Credit Transfers", "NEFT", "NEFT", False, False, False),
    ("upi", "Retail Credit Transfers", "UPI", "UPI", False, False, False),
    ("upi_ussd", "Retail Credit Transfers", "UPI over USSD (feature phones, no internet)", "UPI over USSD (feature phones, no internet)", False, True, False),
    ("debit_transfers_all", "Debit Transfers & Direct Debits", "Debit transfers and direct debits, all", "Debit transfers and direct debits, all", True, False, False),
    ("bhim_aadhaar_pay", "Debit Transfers & Direct Debits", "BHIM Aadhaar Pay", "BHIM Aadhaar Pay", False, False, False),
    ("ecs_debit", "Debit Transfers & Direct Debits", "ECS debit", "ECS debit", False, False, False),
    ("nach_debit", "Debit Transfers & Direct Debits", "NACH debit (EMIs, SIPs, bills paid by mandate)", "NACH debit (EMIs, SIPs, bills paid by mandate)", False, False, False),
    ("netc_fastag", "Debit Transfers & Direct Debits", "NETC (FASTag tolls, linked to a bank account)", "NETC (FASTag tolls, linked to a bank account)", False, False, False),
    ("card_payments_all", "Card Payments", "Card payments, all (excluding cash withdrawals)", "Card payments, all (excluding cash withdrawals)", True, False, False),
    ("credit_card_all", "Card Payments", "Credit card payments", "Credit card payments", True, False, False),
    ("credit_card_pos", "Card Payments", "Credit card payments at PoS terminals", "Credit card payments at PoS terminals", False, False, False),
    ("credit_card_other", "Card Payments", "Credit card payments, other (online and elsewhere)", "Credit card payments, other (online and elsewhere)", False, False, False),
    ("debit_card_all", "Card Payments", "Debit card payments", "Debit card payments", True, False, False),
    ("debit_card_pos", "Card Payments", "Debit card payments at PoS terminals", "Debit card payments at PoS terminals", False, False, False),
    ("debit_card_other", "Card Payments", "Debit card payments, other (online and elsewhere)", "Debit card payments, other (online and elsewhere)", False, False, False),
    ("ppi_all", "Prepaid Payment Instruments", "Prepaid payment instruments (wallets and prepaid cards), all", "Prepaid payment instruments (wallets and prepaid cards), all", True, False, False),
    ("ppi_wallets", "Prepaid Payment Instruments", "PPI wallets", "PPI wallets", False, False, False),
    ("ppi_cards_all", "Prepaid Payment Instruments", "PPI cards", "PPI cards", True, False, False),
    ("ppi_cards_pos", "Prepaid Payment Instruments", "PPI cards at PoS terminals", "PPI cards at PoS terminals", False, False, False),
    ("ppi_cards_other", "Prepaid Payment Instruments", "PPI cards, other", "PPI cards, other", False, False, False),
    ("paper_instruments_all", "Paper-Based Instruments", "Paper instruments (cheques and drafts), all", "Paper instruments (cheques and drafts), all", True, False, False),
    ("cts_cheques", "Paper-Based Instruments", "Cheque Truncation System (CTS, NPCI-managed)", "Cheque Truncation System (CTS, NPCI-managed)", False, False, False),
    ("paper_other", "Paper-Based Instruments", "Paper instruments, other", "Paper instruments, other", False, False, False),
    ("total_retail_payments", "Aggregate Payment Totals", "Total retail payments (credit transfers, debits, cards, PPIs, paper)", "Total retail payments (credit transfers, debits, cards, PPIs, paper)", True, False, False),
    ("total_payments", "Aggregate Payment Totals", "Total payments (RTGS and retail)", "Total payments (RTGS and retail)", True, False, False),
    ("total_digital_payments", "Aggregate Payment Totals", "Total digital payments (everything but paper)", "Total digital payments (everything but paper)", True, False, False),
    ("mobile_payments_all", "Payment Channels", "Mobile payments (mobile app based)", "Mobile payments (mobile app based)", True, False, False),
    ("mobile_payments_intra_bank", "Payment Channels", "Mobile payments, within the same bank", "Mobile payments, within the same bank", False, False, False),
    ("mobile_payments_inter_bank", "Payment Channels", "Mobile payments, between banks", "Mobile payments, between banks", False, False, False),
    ("internet_payments_all", "Payment Channels", "Internet payments (net banking, browser based)", "Internet payments (net banking, browser based)", True, False, False),
    ("internet_payments_intra_bank", "Payment Channels", "Internet payments, within the same bank", "Internet payments, within the same bank", False, False, False),
    ("internet_payments_inter_bank", "Payment Channels", "Internet payments, between banks", "Internet payments, between banks", False, False, False),
    ("atm_cash_withdrawals_all", "Cash Withdrawals", "Cash withdrawals at ATMs, all", "Cash withdrawals at ATMs, all", True, False, False),
    ("atm_cash_credit_card", "Cash Withdrawals", "Cash withdrawals at ATMs, using credit cards", "Cash withdrawals at ATMs, using credit cards", False, False, False),
    ("atm_cash_debit_card", "Cash Withdrawals", "Cash withdrawals at ATMs, using debit cards", "Cash withdrawals at ATMs, using debit cards", False, False, False),
    ("atm_cash_prepaid_card", "Cash Withdrawals", "Cash withdrawals at ATMs, using prepaid cards", "Cash withdrawals at ATMs, using prepaid cards", False, False, False),
    ("pos_cash_withdrawals_all", "Cash Withdrawals", "Cash withdrawals at PoS terminals, all", "Cash withdrawals at PoS terminals, all", True, False, False),
    ("pos_cash_debit_card", "Cash Withdrawals", "Cash withdrawals at PoS terminals, using debit cards", "Cash withdrawals at PoS terminals, using debit cards", False, False, False),
    ("pos_cash_prepaid_card", "Cash Withdrawals", "Cash withdrawals at PoS terminals, using prepaid cards", "Cash withdrawals at PoS terminals, using prepaid cards", False, False, False),
    ("micro_atm_cash_withdrawals", "Cash Withdrawals", "Cash withdrawals at micro ATMs (banking correspondents)", "Cash withdrawals at micro ATMs (banking correspondents)", True, False, False),
    ("micro_atm_aeps_cash_withdrawals", "Cash Withdrawals", "Cash withdrawals at micro ATMs, using AePS", "Cash withdrawals at micro ATMs, using AePS", False, False, True),
)


def sha256_file(path: Path) -> str:
    """Compute uppercase SHA-256 hex digest of a file."""
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest().upper()


def ensure_staging_output_path(output_path: Path, project_root: Path = DEFAULT_ROOT) -> Path:
    """Refuse writes to raw or canonical processed directories to protect committed data."""
    resolved = output_path.resolve()
    forbidden_dirs = (
        (project_root / "data" / "raw").resolve(),
        (project_root / "data" / "processed").resolve(),
    )
    for protected in forbidden_dirs:
        if resolved == protected or protected in resolved.parents:
            raise ValueError(
                f"Refusing to write to protected directory {protected}; specify a staging path instead."
            )
    return resolved


def compute_fiscal_year(iso_date: str) -> str:
    """Convert ISO YYYY-MM-DD month date into Indian April-March FY string."""
    year_str, month_str, _ = iso_date.split("-")
    year, month = int(year_str), int(month_str)
    fy_start = year if month >= 4 else year - 1
    return f"FY {fy_start}-{(fy_start + 1) % 100:02d}"


def format_decimal_trimmed(dec: Decimal) -> str:
    """Render fixed-point Decimal string with trailing fractional zeros and dot stripped."""
    text = format(dec, "f")
    if "." in text:
        text = text.rstrip("0").rstrip(".")
    return "0" if text in ("", "-0") else text


def parse_nullable_int_string(raw_val: str, context: str) -> tuple[int | None, str]:
    """Validate optional non-negative integer string and return (int_or_None, csv_text)."""
    stripped = raw_val.strip()
    if stripped == "":
        return None, ""
    if not re.fullmatch(r"\d+", stripped):
        try:
            dec = Decimal(stripped)
        except InvalidOperation as exc:
            raise ValueError(f"Invalid integer value {raw_val!r} at {context}") from exc
        if not dec.is_finite() or dec != dec.to_integral_value() or dec < 0:
            raise ValueError(f"Expected non-negative integer at {context}, got {raw_val!r}")
        return int(dec), str(int(dec))
    return int(stripped), stripped


def parse_nullable_decimal_string(raw_val: str, context: str) -> tuple[Decimal | None, str]:
    """Validate optional non-negative decimal string while preserving verbatim representation."""
    stripped = raw_val.strip()
    if stripped == "":
        return None, ""
    try:
        dec = Decimal(stripped)
    except InvalidOperation as exc:
        raise ValueError(f"Invalid decimal value {raw_val!r} at {context}") from exc
    if not dec.is_finite() or dec < 0:
        raise ValueError(f"Expected non-negative finite decimal at {context}, got {raw_val!r}")
    return dec, stripped


def run_prepare_csv_monthly(
    input_path: Path = DEFAULT_INPUT,
    output_path: Path = DEFAULT_OUTPUT,
    verify_raw_hash: bool = True,
    project_root: Path = DEFAULT_ROOT,
) -> dict[str, object]:
    """Transform wide payments-monthly.csv into normalized long-format staging CSV."""
    if not input_path.exists():
        raise FileNotFoundError(f"Raw CSV input not found: {input_path}")

    raw_sha256 = sha256_file(input_path)
    if verify_raw_hash and raw_sha256 != EXPECTED_RAW_SHA256:
        raise ValueError(
            f"Raw SHA-256 mismatch for {input_path.name}: expected {EXPECTED_RAW_SHA256}, got {raw_sha256}"
        )

    safe_output = ensure_staging_output_path(output_path, project_root)
    safe_output.parent.mkdir(parents=True, exist_ok=True)

    # Read exact text cells without pandas float/NaN coercion on nullable integers or decimals.
    with input_path.open("r", encoding="utf-8", newline="") as handle:
        reader = csv.DictReader(handle)
        fieldnames = list(reader.fieldnames or [])
        expected_headers = ["date"]
        for _, _, _, base, *_ in METRIC_SPECS:
            expected_headers.append(f"{base}, number of transactions")
            expected_headers.append(f"{base}, value")
        if fieldnames != expected_headers:
            raise ValueError("Input CSV columns do not match expected 115-column canonical order")
        raw_rows = list(reader)

    if not raw_rows:
        raise ValueError("Input CSV contains zero data rows")

    seen_dates: set[str] = set()
    out_rows: list[list[str]] = []

    for row in raw_rows:
        report_month = row["date"].strip()
        datetime.strptime(report_month, "%Y-%m-%d")
        if report_month in seen_dates:
            raise ValueError(f"Duplicate report_month encountered: {report_month}")
        seen_dates.add(report_month)
        fiscal_year = compute_fiscal_year(report_month)

        # Extract Sep 2023 PPI components strictly for separate derived reporting.
        wallets_col = "PPI wallets, number of transactions"
        cards_col = "PPI cards, number of transactions"
        sep2023_derived_txns: int | None = None
        sep2023_note = ""
        if report_month == "2023-09-01":
            wallets_int, _ = parse_nullable_int_string(row[wallets_col], f"{report_month} ppi_wallets")
            cards_int, _ = parse_nullable_int_string(row[cards_col], f"{report_month} ppi_cards_all")
            if wallets_int is None or cards_int is None:
                raise ValueError("Expected non-NULL PPI component counts for 2023-09-01 derivation")
            sep2023_derived_txns = wallets_int + cards_int
            sep2023_note = (
                f"Derived from PPI wallets ({wallets_int:,}) + PPI cards ({cards_int:,}) "
                f"for 2023-09-01; base source value is NULL"
            )

        for metric_code, category, instrument_name, col_base, is_sub, is_subset, is_alias in METRIC_SPECS:
            vol_col = f"{col_base}, number of transactions"
            val_col = f"{col_base}, value"
            vol_int, vol_text = parse_nullable_int_string(row[vol_col], f"{report_month} {metric_code} vol")
            val_dec, val_text = parse_nullable_decimal_string(row[val_col], f"{report_month} {metric_code} val")

            # Scale via Decimal to match exact fixed-point division (avoiding binary float noise).
            vol_lakh_text = (
                format_decimal_trimmed(Decimal(vol_int) / Decimal("100000")) if vol_int is not None else ""
            )
            val_crore_text = (
                format_decimal_trimmed(val_dec / Decimal("10000000")) if val_dec is not None else ""
            )

            derived_text = ""
            is_derived_text = "False"
            note_text = ""
            if report_month == "2023-09-01" and metric_code == "ppi_all":
                if vol_int is not None:
                    raise ValueError("Expected 2023-09-01 ppi_all base volume_txns to remain NULL")
                derived_text = str(sep2023_derived_txns)
                is_derived_text = "True"
                note_text = sep2023_note

            out_rows.append(
                [
                    report_month,
                    fiscal_year,
                    metric_code,
                    category,
                    instrument_name,
                    col_base,
                    vol_col,
                    val_col,
                    ORIGINAL_VOLUME_UNIT,
                    ORIGINAL_VALUE_UNIT,
                    str(is_sub),
                    str(is_subset),
                    str(is_alias),
                    vol_text,
                    val_text,
                    vol_lakh_text,
                    val_crore_text,
                    derived_text,
                    is_derived_text,
                    note_text,
                    SOURCE_NAME,
                    input_path.name,
                ]
            )

    # Preserve strictly ascending (report_month, raw pair index) order using UTF-8 CRLF.
    with safe_output.open("w", encoding="utf-8", newline="") as out_handle:
        writer = csv.writer(out_handle, lineterminator="\r\n", quoting=csv.QUOTE_MINIMAL)
        writer.writerow(OUTPUT_COLUMNS)
        writer.writerows(out_rows)

    return {
        "input_path": str(input_path),
        "input_sha256": raw_sha256,
        "output_path": str(safe_output),
        "output_sha256": sha256_file(safe_output),
        "output_bytes": safe_output.stat().st_size,
        "rows": len(out_rows),
        "cols": len(OUTPUT_COLUMNS),
    }


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Reconstruct csv_monthly_payments.csv from raw payments-monthly.csv into staging."
    )
    parser.add_argument("--input", type=Path, default=DEFAULT_INPUT, help="Path to raw payments-monthly.csv")
    parser.add_argument(
        "--output",
        type=Path,
        default=DEFAULT_OUTPUT,
        help="Staging output CSV path (refuses canonical data/processed/)",
    )
    parser.add_argument(
        "--skip-raw-hash-check",
        action="store_true",
        help="Skip verifying raw input SHA-256 against the Phase 4 baseline checksum",
    )
    args = parser.parse_args()

    result = run_prepare_csv_monthly(
        input_path=args.input.resolve(),
        output_path=args.output.resolve(),
        verify_raw_hash=not args.skip_raw_hash_check,
    )
    print(
        f"Prepared {result['output_path']} ({result['rows']}x{result['cols']}, "
        f"{result['output_bytes']} bytes, sha256={result['output_sha256']})"
    )


if __name__ == "__main__":
    main()

