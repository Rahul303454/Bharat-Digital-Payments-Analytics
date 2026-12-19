"""Reproducible SQLite database builder for Bharat Digital Payments Analytics."""

from __future__ import annotations

import argparse
import csv
from decimal import Decimal, InvalidOperation
import math
import os
from pathlib import Path
import sqlite3
from typing import Any

INT64_MIN = -(1 << 63)
INT64_MAX = (1 << 63) - 1

DEFAULT_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_DB = DEFAULT_ROOT / "data" / "database" / "bharat_digital_payments.db"


def read_csv_rows(path: Path) -> list[dict[str, str]]:
    """Read a UTF-8 CSV file preserving exact string values."""
    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        return list(csv.DictReader(handle))


def parse_bool(value: str) -> int:
    """Convert CSV boolean text to SQLite INTEGER 0/1."""
    normalized = value.strip().lower()
    if normalized in {"true", "1"}:
        return 1
    if normalized in {"false", "0"}:
        return 0
    raise ValueError(f"Invalid boolean value: {value!r}")


def parse_nullable_int(value: str) -> int | None:
    """Parse an optional exact integer string without float coercion."""
    stripped = value.strip()
    if stripped == "":
        return None
    dec = Decimal(stripped)
    if not dec.is_finite() or dec != dec.to_integral_value():
        raise ValueError(f"Expected integer string, got {value!r}")
    parsed = int(dec)
    if not (INT64_MIN <= parsed <= INT64_MAX):
        raise ValueError(f"Integer out of 64-bit signed range: {value!r}")
    return parsed


def parse_nullable_text(value: str) -> str | None:
    """Return stripped text or None when empty."""
    stripped = value.strip()
    return stripped if stripped != "" else None


def parse_exact_and_real(value: str, required: bool = False) -> tuple[str | None, float | None]:
    """Return exact decimal text and validated IEEE-754 float."""
    stripped = value.strip()
    if stripped == "":
        if required:
            raise ValueError("Required numeric value is empty")
        return None, None
    dec = Decimal(stripped)
    if not dec.is_finite():
        raise ValueError(f"Non-finite numeric value: {value!r}")
    real_val = float(dec)
    if not math.isfinite(real_val):
        raise ValueError(f"Non-finite float conversion: {value!r}")
    return stripped, real_val


def compute_value_paise(value_inr_exact: str | None) -> tuple[int | None, str | None]:
    """Convert INR decimal text to exact integer paise under strict validation."""
    if value_inr_exact is None or value_inr_exact == "":
        return None, None
    try:
        dec = Decimal(value_inr_exact)
    except InvalidOperation as exc:
        return None, f"Invalid decimal literal {value_inr_exact!r}: {exc}"

    if not dec.is_finite():
        return None, f"Non-finite decimal literal {value_inr_exact!r}"

    normalized = dec.normalize()
    exp = normalized.as_tuple().exponent
    if not isinstance(exp, int) or exp < -2:
        return None, f"More than 2 decimal places in {value_inr_exact!r}"

    paise_dec = dec * Decimal("100")
    if paise_dec != paise_dec.to_integral_value():
        return None, f"Scaled value is not integral in {value_inr_exact!r}"

    paise_int = int(paise_dec)
    if not (INT64_MIN <= paise_int <= INT64_MAX):
        return None, f"Scaled value {paise_int} exceeds signed 64-bit integer range"

    return paise_int, None


def mark_latest_release(rows: list[dict[str, str]], key_fields: tuple[str, ...]) -> list[tuple[dict[str, str], int]]:
    """Compute is_latest_release per business key across RBI releases."""
    latest_by_key: dict[tuple[str, ...], str] = {}
    for row in rows:
        key = tuple(row[field] for field in key_fields)
        release = row["report_release"]
        if key not in latest_by_key or release > latest_by_key[key]:
            latest_by_key[key] = release
    return [
        (row, 1 if row["report_release"] == latest_by_key[tuple(row[f] for f in key_fields)] else 0)
        for row in rows
    ]


def load_csv_monthly_payments(conn: sqlite3.Connection, processed_dir: Path) -> tuple[int, list[str]]:
    """Load csv_monthly_payments.csv with exact decimal strings and paise validation."""
    rows = read_csv_rows(processed_dir / "csv_monthly_payments.csv")
    paise_notes: list[str] = []
    payload: list[tuple[Any, ...]] = []

    for row in rows:
        val_exact, val_real = parse_exact_and_real(row["value_inr"])
        vol_lakh_exact, vol_lakh_real = parse_exact_and_real(row["volume_lakh"])
        val_crore_exact, val_crore_real = parse_exact_and_real(row["value_crore"])
        paise_val, paise_reason = compute_value_paise(val_exact)
        if paise_reason is not None:
            paise_notes.append(f"{row['report_month']} | {row['metric_code']}: {paise_reason}")

        payload.append(
            (
                row["report_month"],
                row["fiscal_year"],
                row["metric_code"],
                row["category"],
                row["instrument_name"],
                row["original_column_base"],
                row["original_volume_column"],
                row["original_value_column"],
                row["original_volume_unit"],
                row["original_value_unit"],
                parse_bool(row["is_subtotal"]),
                parse_bool(row["is_subset"]),
                parse_bool(row["is_alias_duplicate"]),
                parse_nullable_int(row["volume_txns"]),
                val_real,
                val_exact,
                paise_val,
                vol_lakh_real,
                vol_lakh_exact,
                val_crore_real,
                val_crore_exact,
                parse_nullable_int(row["derived_volume_txns"]),
                parse_bool(row["is_derived_value"]),
                parse_nullable_text(row["derivation_note"]),
                row["source_name"],
                row["source_file"],
            )
        )

    conn.executemany(
        """
        INSERT INTO csv_monthly_payments (
            report_month, fiscal_year, metric_code, category, instrument_name,
            original_column_base, original_volume_column, original_value_column,
            original_volume_unit, original_value_unit, is_subtotal, is_subset,
            is_alias_duplicate, volume_txns, value_inr, value_inr_exact,
            value_paise, volume_lakh, volume_lakh_exact, value_crore,
            value_crore_exact, derived_volume_txns, is_derived_value,
            derivation_note, source_name, source_file
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        payload,
    )
    return len(payload), paise_notes


def load_rbi_part1_or_2(
    conn: sqlite3.Connection,
    table_name: str,
    rows: list[dict[str, str]],
) -> int:
    """Load combined Sep+Oct RBI Part I or Part II rows into the target table."""
    tagged = mark_latest_release(rows, ("period_label", "item_code"))
    payload: list[tuple[Any, ...]] = []

    for row, is_latest in tagged:
        vol_exact, vol_real = parse_exact_and_real(row["volume_lakh"], required=True)
        val_exact, val_real = parse_exact_and_real(row["value_crore"], required=True)
        payload.append(
            (
                row["report_release"],
                is_latest,
                parse_bool(row["is_provisional"]),
                row["period_type"],
                row["period_label"],
                parse_nullable_text(row["period_date"]),
                row["fiscal_year"],
                row["section"],
                parse_nullable_text(row["subsection"]),
                row["item_code"],
                row["item_name"],
                row["original_label"],
                parse_bool(row["is_subtotal"]),
                parse_bool(row["is_subset"]),
                parse_nullable_text(row["footnote_flags"]),
                parse_nullable_text(row["footnote_notes"]),
                vol_real,
                vol_exact,
                val_real,
                val_exact,
                row["volume_unit"],
                row["value_unit"],
                row["source_part"],
                row["source_sheet"],
                int(row["source_row"]),
                row["source_volume_cell"],
                row["source_value_cell"],
                parse_bool(row["volume_is_formula"]),
                parse_bool(row["value_is_formula"]),
                parse_bool(row["missing_cached_formula"]),
                row["source_name"],
                row["source_file"],
            )
        )

    conn.executemany(
        f"""
        INSERT INTO {table_name} (
            report_release, is_latest_release, is_provisional, period_type,
            period_label, period_date, fiscal_year, section, subsection,
            item_code, item_name, original_label, is_subtotal, is_subset,
            footnote_flags, footnote_notes, volume_lakh, volume_lakh_exact,
            value_crore, value_crore_exact, volume_unit, value_unit,
            source_part, source_sheet, source_row, source_volume_cell,
            source_value_cell, volume_is_formula, value_is_formula,
            missing_cached_formula, source_name, source_file
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        payload,
    )
    return len(payload)


def load_rbi_infrastructure(conn: sqlite3.Connection, processed_dir: Path) -> int:
    """Load combined Sep+Oct RBI Part III infrastructure rows."""
    rows = read_csv_rows(processed_dir / "rbi_psi_sep2026_infrastructure.csv")
    rows.extend(read_csv_rows(processed_dir / "rbi_psi_oct2026_infrastructure.csv"))
    tagged = mark_latest_release(rows, ("snapshot_label", "item_code"))
    payload: list[tuple[Any, ...]] = []

    for row, is_latest in tagged:
        cnt_exact, cnt_real = parse_exact_and_real(row["infra_count_lakh"], required=True)
        payload.append(
            (
                row["report_release"],
                is_latest,
                parse_bool(row["is_provisional"]),
                row["period_type"],
                row["snapshot_label"],
                row["snapshot_date"],
                row["item_code"],
                row["item_name"],
                row["original_label"],
                parse_bool(row["is_subtotal"]),
                parse_nullable_text(row["footnote_flags"]),
                parse_nullable_text(row["footnote_notes"]),
                cnt_real,
                cnt_exact,
                row["unit"],
                row["source_part"],
                row["source_sheet"],
                int(row["source_row"]),
                row["source_cell"],
                parse_bool(row["is_formula"]),
                parse_bool(row["missing_cached_formula"]),
                row["source_name"],
                row["source_file"],
            )
        )

    conn.executemany(
        """
        INSERT INTO rbi_psi_infrastructure (
            report_release, is_latest_release, is_provisional, period_type,
            snapshot_label, snapshot_date, item_code, item_name, original_label,
            is_subtotal, footnote_flags, footnote_notes, infra_count_lakh,
            infra_count_lakh_exact, unit, source_part, source_sheet, source_row,
            source_cell, is_formula, missing_cached_formula, source_name,
            source_file
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        payload,
    )
    return len(payload)


def load_rbi_international(conn: sqlite3.Connection, processed_dir: Path) -> int:
    """Load combined Sep+Oct RBI Part IV international rows."""
    rows = read_csv_rows(processed_dir / "rbi_psi_sep2026_international.csv")
    rows.extend(read_csv_rows(processed_dir / "rbi_psi_oct2026_international.csv"))
    tagged = mark_latest_release(rows, ("report_month", "item_code"))
    payload: list[tuple[Any, ...]] = []

    for row, is_latest in tagged:
        vol_exact, vol_real = parse_exact_and_real(row["volume_lakh"], required=True)
        val_exact, val_real = parse_exact_and_real(row["value_crore"], required=True)
        payload.append(
            (
                row["report_release"],
                is_latest,
                parse_bool(row["is_provisional"]),
                row["report_month"],
                row["fiscal_year"],
                row["period_label"],
                row["item_code"],
                row["item_name"],
                row["original_label"],
                parse_bool(row["is_subtotal"]),
                vol_real,
                vol_exact,
                val_real,
                val_exact,
                row["volume_unit"],
                row["value_unit"],
                row["source_part"],
                row["source_sheet"],
                int(row["source_row"]),
                row["source_volume_cell"],
                row["source_value_cell"],
                parse_bool(row["volume_is_formula"]),
                parse_bool(row["value_is_formula"]),
                parse_bool(row["missing_cached_formula"]),
                row["source_name"],
                row["source_file"],
            )
        )

    conn.executemany(
        """
        INSERT INTO rbi_psi_international (
            report_release, is_latest_release, is_provisional, report_month,
            fiscal_year, period_label, item_code, item_name, original_label,
            is_subtotal, volume_lakh, volume_lakh_exact, value_crore,
            value_crore_exact, volume_unit, value_unit, source_part,
            source_sheet, source_row, source_volume_cell, source_value_cell,
            volume_is_formula, value_is_formula, missing_cached_formula,
            source_name, source_file
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        payload,
    )
    return len(payload)


def load_rbi_frauds(conn: sqlite3.Connection, processed_dir: Path) -> int:
    """Load combined Sep+Oct RBI Part V fraud rows."""
    rows = read_csv_rows(processed_dir / "rbi_psi_sep2026_frauds.csv")
    rows.extend(read_csv_rows(processed_dir / "rbi_psi_oct2026_frauds.csv"))
    tagged = mark_latest_release(rows, ("report_month",))
    payload: list[tuple[Any, ...]] = []

    for row, is_latest in tagged:
        fvol_exact, fvol_real = parse_exact_and_real(row["fraud_volume_lakh"], required=True)
        fval_exact, fval_real = parse_exact_and_real(row["fraud_value_crore"], required=True)
        oix_exact, oix_real = parse_exact_and_real(row["one_in_x_fraudulent"], required=True)
        fts_exact, fts_real = parse_exact_and_real(row["fts_bps"], required=True)
        payload.append(
            (
                row["report_release"],
                is_latest,
                parse_bool(row["is_provisional"]),
                row["report_month"],
                row["fiscal_year"],
                row["raw_month_label"],
                row["month_label_corrected"],
                parse_bool(row["label_was_corrected"]),
                fvol_real,
                fvol_exact,
                fval_real,
                fval_exact,
                oix_real,
                oix_exact,
                row["fts_raw"],
                fts_real,
                fts_exact,
                row["volume_unit"],
                row["value_unit"],
                row["fts_unit"],
                row["source_part"],
                row["source_sheet"],
                int(row["source_row"]),
                row["source_name"],
                row["source_file"],
            )
        )

    conn.executemany(
        """
        INSERT INTO rbi_psi_frauds (
            report_release, is_latest_release, is_provisional, report_month,
            fiscal_year, raw_month_label, month_label_corrected,
            label_was_corrected, fraud_volume_lakh, fraud_volume_lakh_exact,
            fraud_value_crore, fraud_value_crore_exact, one_in_x_fraudulent,
            one_in_x_exact, fts_raw, fts_bps, fts_bps_exact, volume_unit,
            value_unit, fts_unit, source_part, source_sheet, source_row,
            source_name, source_file
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        payload,
    )
    return len(payload)


def load_npci_upi(conn: sqlite3.Connection, processed_dir: Path) -> int:
    """Load official NPCI UPI monthly statistics."""
    rows = read_csv_rows(processed_dir / "npci_upi_monthly.csv")
    payload: list[tuple[Any, ...]] = []

    for row in rows:
        vmn_exact, vmn_real = parse_exact_and_real(row["volume_mn"], required=True)
        vlk_exact, vlk_real = parse_exact_and_real(row["volume_lakh"], required=True)
        vcr_exact, vcr_real = parse_exact_and_real(row["value_crore"], required=True)
        live_banks = parse_nullable_int(row["live_banks_count"])
        if live_banks is None:
            raise ValueError(f"Unexpected NULL live_banks_count on {row['report_month']}")

        payload.append(
            (
                row["report_month"],
                row["fiscal_year"],
                row["original_month_label"],
                live_banks,
                vmn_real,
                vmn_exact,
                vlk_real,
                vlk_exact,
                vcr_real,
                vcr_exact,
                row["banks_unit"],
                row["volume_unit"],
                row["value_unit"],
                parse_bool(row["value_currency_assumed"]),
                row["value_unit_note"],
                row["raw_banks_text"],
                row["raw_volume_text"],
                row["raw_value_text"],
                parse_bool(row["had_trailing_whitespace"]),
                parse_nullable_text(row["trailing_whitespace_fields"]),
                row["original_month_header"],
                row["original_banks_header"],
                row["original_volume_header"],
                row["original_value_header"],
                row["source_sheet"],
                int(row["source_row"]),
                row["source_name"],
                row["source_file"],
            )
        )

    conn.executemany(
        """
        INSERT INTO npci_upi_monthly (
            report_month, fiscal_year, original_month_label, live_banks_count,
            volume_mn, volume_mn_exact, volume_lakh, volume_lakh_exact,
            value_crore, value_crore_exact, banks_unit, volume_unit,
            value_unit, value_currency_assumed, value_unit_note,
            raw_banks_text, raw_volume_text, raw_value_text,
            had_trailing_whitespace, trailing_whitespace_fields,
            original_month_header, original_banks_header,
            original_volume_header, original_value_header, source_sheet,
            source_row, source_name, source_file
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        payload,
    )
    return len(payload)


def build_database(project_root: Path, db_path: Path) -> dict[str, Any]:
    """Build SQLite database atomically from prepared CSVs and SQL scripts."""
    processed_dir = project_root / "data" / "processed"
    schema_sql = (project_root / "sql" / "01_create_schema.sql").read_text(encoding="utf-8")
    views_sql = (project_root / "sql" / "02_create_views.sql").read_text(encoding="utf-8")

    db_path.parent.mkdir(parents=True, exist_ok=True)
    tmp_path = db_path.with_suffix(".db.tmp")
    if tmp_path.exists():
        tmp_path.unlink()

    counts: dict[str, int] = {}
    paise_notes: list[str] = []

    try:
        conn = sqlite3.connect(str(tmp_path))
        conn.executescript(schema_sql)

        with conn:
            counts["csv_monthly_payments"], paise_notes = load_csv_monthly_payments(conn, processed_dir)

            ps_rows = read_csv_rows(processed_dir / "rbi_psi_sep2026_payment_systems.csv")
            ps_rows.extend(read_csv_rows(processed_dir / "rbi_psi_oct2026_payment_systems.csv"))
            counts["rbi_psi_payment_systems"] = load_rbi_part1_or_2(conn, "rbi_psi_payment_systems", ps_rows)

            ch_rows = read_csv_rows(processed_dir / "rbi_psi_sep2026_channels.csv")
            ch_rows.extend(read_csv_rows(processed_dir / "rbi_psi_oct2026_channels.csv"))
            counts["rbi_psi_channels"] = load_rbi_part1_or_2(conn, "rbi_psi_channels", ch_rows)

            counts["rbi_psi_infrastructure"] = load_rbi_infrastructure(conn, processed_dir)
            counts["rbi_psi_international"] = load_rbi_international(conn, processed_dir)
            counts["rbi_psi_frauds"] = load_rbi_frauds(conn, processed_dir)
            counts["npci_upi_monthly"] = load_npci_upi(conn, processed_dir)

        conn.executescript(views_sql)
        integrity = conn.execute("PRAGMA integrity_check;").fetchone()[0]
        if integrity != "ok":
            raise RuntimeError(f"SQLite integrity check failed: {integrity}")
        conn.close()

        os.replace(tmp_path, db_path)
    except Exception:
        if tmp_path.exists():
            tmp_path.unlink()
        raise

    return {
        "database_path": str(db_path),
        "size_bytes": db_path.stat().st_size,
        "table_counts": counts,
        "paise_fallback_notes": paise_notes,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Build Bharat Digital Payments SQLite database.")
    parser.add_argument("--root", type=Path, default=DEFAULT_ROOT, help="Project root directory")
    parser.add_argument("--db", type=Path, default=DEFAULT_DB, help="Output SQLite database path")
    args = parser.parse_args()

    result = build_database(args.root.resolve(), args.db.resolve())
    print(f"Database built: {result['database_path']} ({result['size_bytes']} bytes)")
    for table, count in result["table_counts"].items():
        print(f"  {table}: {count}")
    if result["paise_fallback_notes"]:
        print("Paise fallback notes:")
        for note in result["paise_fallback_notes"]:
            print(f"  - {note}")
    else:
        print("Paise exact validation: 0 fallbacks needed (all non-NULL INR values exact in paise).")


if __name__ == "__main__":
    main()

