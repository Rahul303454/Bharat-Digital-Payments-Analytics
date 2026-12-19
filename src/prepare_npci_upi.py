"""Reconstruct Phase 5 Step 4: prepare official NPCI UPI monthly dataset.

Reads data/raw/Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx
read-only, detects trailing tabs on Apr-Jun 2025 cells before trimming, validates
Indian comma-formatted strings, converts values via exact Decimal arithmetic,
sorts chronologically ascending, and writes UTF-8 CRLF CSV strictly to staging.
"""

from __future__ import annotations

import argparse
import csv
from datetime import datetime
from decimal import Decimal
import hashlib
from pathlib import Path
import re
import openpyxl

DEFAULT_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_INPUT = (
    DEFAULT_ROOT
    / "data"
    / "raw"
    / "Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx"
)
DEFAULT_OUTPUT = DEFAULT_ROOT / "data" / "processed_staging" / "phase12" / "npci_upi_monthly.csv"

EXPECTED_RAW_SHA256 = "29EB9036EED9275C4EB8BD079299E68AF84BCB4EFAFB30671DA3B78E22AAB3EE"
SOURCE_SHEET = "Product Statistics"
SOURCE_NAME = "npci_upi_official"
BANKS_UNIT = "banks"
VOLUME_UNIT = "millions"
VALUE_UNIT = "INR crore (assumed)"
VALUE_CURRENCY_ASSUMED = True
VALUE_UNIT_NOTE = (
    "Source header prints 'Value (In Cr.)' without explicit currency symbol; INR crore assumed"
)

EXPECTED_HEADERS = (
    "Month",
    "No. of Banks live on UPI",
    "Volume (In Mn.)",
    "Value (In Cr.)",
)

OUTPUT_COLUMNS: list[str] = [
    "report_month",
    "fiscal_year",
    "original_month_label",
    "live_banks_count",
    "volume_mn",
    "volume_lakh",
    "value_crore",
    "banks_unit",
    "volume_unit",
    "value_unit",
    "value_currency_assumed",
    "value_unit_note",
    "raw_banks_text",
    "raw_volume_text",
    "raw_value_text",
    "had_trailing_whitespace",
    "trailing_whitespace_fields",
    "original_month_header",
    "original_banks_header",
    "original_volume_header",
    "original_value_header",
    "source_sheet",
    "source_row",
    "source_name",
    "source_file",
]

INDIAN_NUMBER_PATTERN = re.compile(r"^\d{1,3}(,\d{2,3})*(\.\d+)?$")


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


def parse_indian_number(raw_cell: object, field_label: str, row_idx: int) -> tuple[str, str, bool]:
    """Check trailing whitespace, strip commas, and return (clean_raw_text, decimal_str, had_ws)."""
    if raw_cell is None:
        raise ValueError(f"Unexpected blank NPCI cell for {field_label} at row {row_idx}")
    raw_str = str(raw_cell)
    had_ws = raw_str != raw_str.rstrip()
    trimmed = raw_str.strip()
    if not INDIAN_NUMBER_PATTERN.fullmatch(trimmed):
        raise ValueError(f"Invalid Indian numeric format {trimmed!r} in {field_label} row {row_idx}")
    numeric_str = trimmed.replace(",", "")
    return trimmed, numeric_str, had_ws


def run_prepare_npci_upi(
    input_path: Path = DEFAULT_INPUT,
    output_path: Path = DEFAULT_OUTPUT,
    verify_raw_hash: bool = True,
    project_root: Path = DEFAULT_ROOT,
) -> dict[str, object]:
    """Extract, clean, chronologically sort, and write NPCI UPI monthly staging CSV."""
    if not input_path.exists():
        raise FileNotFoundError(f"Raw NPCI workbook not found: {input_path}")

    raw_sha256 = sha256_file(input_path)
    if verify_raw_hash and raw_sha256 != EXPECTED_RAW_SHA256:
        raise ValueError(
            f"Raw SHA-256 mismatch for {input_path.name}: expected {EXPECTED_RAW_SHA256}, got {raw_sha256}"
        )

    safe_output = ensure_staging_output_path(output_path, project_root)
    safe_output.parent.mkdir(parents=True, exist_ok=True)

    wb = openpyxl.load_workbook(input_path, read_only=True, data_only=True)
    try:
        if SOURCE_SHEET not in wb.sheetnames:
            raise ValueError(f"Expected sheet {SOURCE_SHEET!r}, found {wb.sheetnames}")
        ws = wb[SOURCE_SHEET]
        all_rows = list(ws.iter_rows(min_row=1, max_row=13, min_col=1, max_col=4, values_only=True))
    finally:
        wb.close()

    headers = tuple(str(cell).strip() if cell is not None else "" for cell in all_rows[0])
    if headers != EXPECTED_HEADERS:
        raise ValueError(f"Unexpected NPCI headers: expected {EXPECTED_HEADERS}, got {headers}")

    parsed_records: list[tuple[str, list[str]]] = []
    seen_months: set[str] = set()

    for offset, row_vals in enumerate(all_rows[1:], start=2):
        month_raw = row_vals[0]
        if month_raw is None:
            raise ValueError(f"Unexpected blank Month cell at row {offset}")
        original_month_label = str(month_raw).strip()
        dt = datetime.strptime(original_month_label, "%B-%Y")
        report_month = dt.strftime("%Y-%m-%d")
        if report_month in seen_months:
            raise ValueError(f"Duplicate NPCI month encountered: {report_month}")
        seen_months.add(report_month)
        fiscal_year = compute_fiscal_year(report_month)

        raw_banks_text, banks_num_str, ws_banks = parse_indian_number(row_vals[1], "Banks", offset)
        raw_vol_text, vol_num_str, ws_vol = parse_indian_number(row_vals[2], "Volume", offset)
        raw_val_text, val_num_str, ws_val = parse_indian_number(row_vals[3], "Value", offset)

        ws_fields = [
            label
            for label, flagged in (("Banks", ws_banks), ("Volume", ws_vol), ("Value", ws_val))
            if flagged
        ]
        had_ws = len(ws_fields) > 0
        ws_fields_str = "|".join(ws_fields)

        live_banks_count = int(banks_num_str)
        vol_mn_dec = Decimal(vol_num_str)
        # Keep exact 2-decimal fixed precision when converting Mn to lakh (* 10).
        vol_lakh_dec = vol_mn_dec * Decimal("10")
        val_crore_dec = Decimal(val_num_str)

        record_row = [
            report_month,
            fiscal_year,
            original_month_label,
            str(live_banks_count),
            format(vol_mn_dec, "f"),
            format(vol_lakh_dec, "f"),
            format(val_crore_dec, "f"),
            BANKS_UNIT,
            VOLUME_UNIT,
            VALUE_UNIT,
            str(VALUE_CURRENCY_ASSUMED),
            VALUE_UNIT_NOTE,
            raw_banks_text,
            raw_vol_text,
            raw_val_text,
            str(had_ws),
            ws_fields_str,
            headers[0],
            headers[1],
            headers[2],
            headers[3],
            SOURCE_SHEET,
            str(offset),
            SOURCE_NAME,
            input_path.name,
        ]
        parsed_records.append((report_month, record_row))

    # Source sheet is reverse-chronological; emit rows sorted ascending by report_month.
    parsed_records.sort(key=lambda item: item[0])
    out_rows = [row for _, row in parsed_records]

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
        description="Reconstruct npci_upi_monthly.csv from raw NPCI UPI Excel workbook into staging."
    )
    parser.add_argument("--input", type=Path, default=DEFAULT_INPUT, help="Path to raw NPCI .xlsx file")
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

    result = run_prepare_npci_upi(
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

