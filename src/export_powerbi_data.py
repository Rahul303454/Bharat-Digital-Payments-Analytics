"""Reproducible read-only SQLite-to-CSV export script for Power BI Import Mode.

Reads only the approved analytical views/tables from
data/database/bharat_digital_payments.db in read-only URI mode and writes
UTF-8 CSVs plus export_manifest.csv into powerbi/data_model/.
"""

from __future__ import annotations

import argparse
import csv
from dataclasses import dataclass
from datetime import datetime, timezone
import hashlib
from pathlib import Path
import sqlite3
from typing import Sequence

DEFAULT_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_DB = DEFAULT_ROOT / "data" / "database" / "bharat_digital_payments.db"
DEFAULT_OUT_DIR = DEFAULT_ROOT / "powerbi" / "data_model"


@dataclass(frozen=True)
class ExportSpec:
    """Definition of a single SQLite source object exported for Power BI."""

    source_object: str
    source_type: str
    output_filename: str
    order_by: str


EXPORT_SPECS: tuple[ExportSpec, ...] = (
    ExportSpec(
        source_object="v_monthly_payments_extended",
        source_type="view",
        output_filename="v_monthly_payments_extended.csv",
        order_by="report_month, metric_code",
    ),
    ExportSpec(
        source_object="v_rbi_latest_frauds",
        source_type="view",
        output_filename="v_rbi_latest_frauds.csv",
        order_by="report_month",
    ),
    ExportSpec(
        source_object="v_rbi_latest_infrastructure",
        source_type="view",
        output_filename="v_rbi_latest_infrastructure.csv",
        order_by="snapshot_date, snapshot_label, item_code",
    ),
    ExportSpec(
        source_object="npci_upi_monthly",
        source_type="table",
        output_filename="npci_upi_monthly.csv",
        order_by="report_month",
    ),
    ExportSpec(
        source_object="v_upi_source_reconciliation",
        source_type="view",
        output_filename="v_upi_source_reconciliation.csv",
        order_by="report_month",
    ),
    ExportSpec(
        source_object="v_rbi_latest_payment_systems",
        source_type="view",
        output_filename="v_rbi_latest_payment_systems.csv",
        order_by="period_type, COALESCE(period_date, ''), period_label, item_code",
    ),
)


def sha256_file(path: Path) -> str:
    """Compute uppercase SHA-256 hex digest of a file."""
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest().upper()


def format_csv_cell(value: object) -> str:
    """Format a SQLite cell for CSV while preserving NULL as empty string."""
    if value is None:
        return ""
    return str(value)


def export_all(
    db_path: Path = DEFAULT_DB,
    out_dir: Path = DEFAULT_OUT_DIR,
    specs: Sequence[ExportSpec] = EXPORT_SPECS,
) -> list[dict[str, object]]:
    """Export configured SQLite views/tables read-only and emit manifest."""
    if not db_path.exists():
        raise FileNotFoundError(f"SQLite database not found: {db_path}")

    out_dir.mkdir(parents=True, exist_ok=True)
    db_uri = f"file:{db_path.resolve().as_posix()}?mode=ro"
    conn = sqlite3.connect(db_uri, uri=True)
    exported_at_utc = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    manifest_rows: list[dict[str, object]] = []

    try:
        for spec in specs:
            schema_cols = [
                row[1]
                for row in conn.execute(f'PRAGMA table_info("{spec.source_object}")').fetchall()
            ]
            if not schema_cols:
                raise RuntimeError(f"Source object has no columns or is missing: {spec.source_object}")

            source_count = conn.execute(
                f'SELECT COUNT(*) FROM "{spec.source_object}"'
            ).fetchone()[0]

            cursor = conn.execute(
                f'SELECT * FROM "{spec.source_object}" ORDER BY {spec.order_by}'
            )
            query_cols = [desc[0] for desc in cursor.description]
            if query_cols != schema_cols:
                raise RuntimeError(
                    f"Column mismatch on {spec.source_object}: {query_cols} != {schema_cols}"
                )

            out_path = out_dir / spec.output_filename
            row_count = 0
            null_count = 0

            with out_path.open("w", encoding="utf-8", newline="") as handle:
                writer = csv.writer(handle, lineterminator="\n")
                writer.writerow(query_cols)
                for db_row in cursor:
                    row_count += 1
                    formatted_row: list[str] = []
                    for cell in db_row:
                        if cell is None:
                            null_count += 1
                        formatted_row.append(format_csv_cell(cell))
                    writer.writerow(formatted_row)

            if row_count != source_count:
                raise RuntimeError(
                    f"Row count mismatch on {spec.source_object}: exported {row_count}, expected {source_count}"
                )

            manifest_rows.append(
                {
                    "source_object": spec.source_object,
                    "source_type": spec.source_type,
                    "output_file": spec.output_filename,
                    "row_count": row_count,
                    "column_count": len(query_cols),
                    "null_cell_count": null_count,
                    "sha256_csv": sha256_file(out_path),
                    "exported_at_utc": exported_at_utc,
                }
            )
    finally:
        conn.close()

    manifest_path = out_dir / "export_manifest.csv"
    manifest_fields = [
        "source_object",
        "source_type",
        "output_file",
        "row_count",
        "column_count",
        "null_cell_count",
        "sha256_csv",
        "exported_at_utc",
    ]
    with manifest_path.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=manifest_fields, lineterminator="\n")
        writer.writeheader()
        writer.writerows(manifest_rows)

    return manifest_rows


def main() -> int:
    parser = argparse.ArgumentParser(description="Export approved SQLite views for Power BI.")
    parser.add_argument("--db", type=Path, default=DEFAULT_DB, help="Path to SQLite database.")
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT_DIR, help="Output folder for CSVs.")
    args = parser.parse_args()

    manifest = export_all(db_path=args.db, out_dir=args.out)
    print(f"Exported {len(manifest)} SQLite objects to {args.out}:")
    for item in manifest:
        print(
            f"  - {item['source_object']} ({item['source_type']}) -> {item['output_file']}: "
            f"{item['row_count']} rows x {item['column_count']} cols, "
            f"NULLs={item['null_cell_count']}"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

