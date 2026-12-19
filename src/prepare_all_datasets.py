"""Orchestrate Phase 12 raw-to-processed reconstruction into an isolated staging folder.

Runs prepare_csv_monthly, prepare_rbi_psi (sep2026 and oct2026), and
prepare_npci_upi against data/raw/ and emits all 12 UTF-8 CRLF CSVs strictly
into a staging directory (default: data/processed_staging/phase12/), refusing
any target path inside canonical data/processed/ or data/raw/.
"""

from __future__ import annotations

import argparse
from pathlib import Path
import sys

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from prepare_csv_monthly import DEFAULT_INPUT as CSV_DEFAULT_INPUT, run_prepare_csv_monthly
from prepare_npci_upi import DEFAULT_INPUT as NPCI_DEFAULT_INPUT, run_prepare_npci_upi
from prepare_rbi_psi import DEFAULT_RAW_DIR, ensure_staging_dir, prepare_rbi_release, sha256_file

DEFAULT_ROOT = SCRIPT_DIR.parent
DEFAULT_STAGING_DIR = DEFAULT_ROOT / "data" / "processed_staging" / "phase12"


def run_all(
    raw_dir: Path = DEFAULT_RAW_DIR,
    staging_dir: Path = DEFAULT_STAGING_DIR,
    verify_raw_hashes: bool = True,
    project_root: Path = DEFAULT_ROOT,
) -> dict[str, object]:
    """Execute all 4 raw dataset ETL pipelines into staging_dir and verify raw integrity."""
    safe_staging = ensure_staging_dir(staging_dir, project_root)
    safe_staging.mkdir(parents=True, exist_ok=True)

    raw_files = (
        raw_dir / CSV_DEFAULT_INPUT.name,
        raw_dir / "PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX",
        raw_dir / "PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX",
        raw_dir / NPCI_DEFAULT_INPUT.name,
    )
    raw_before = {p.name: sha256_file(p) for p in raw_files}

    csv_res = run_prepare_csv_monthly(
        input_path=raw_files[0],
        output_path=safe_staging / "csv_monthly_payments.csv",
        verify_raw_hash=verify_raw_hashes,
        project_root=project_root,
    )
    sep_res = prepare_rbi_release(
        release="sep2026",
        output_dir=safe_staging,
        verify_raw_hash=verify_raw_hashes,
        raw_dir=raw_dir,
        project_root=project_root,
    )
    oct_res = prepare_rbi_release(
        release="oct2026",
        output_dir=safe_staging,
        verify_raw_hash=verify_raw_hashes,
        raw_dir=raw_dir,
        project_root=project_root,
    )
    npci_res = run_prepare_npci_upi(
        input_path=raw_files[3],
        output_path=safe_staging / "npci_upi_monthly.csv",
        verify_raw_hash=verify_raw_hashes,
        project_root=project_root,
    )

    raw_after = {p.name: sha256_file(p) for p in raw_files}
    if raw_before != raw_after:
        raise RuntimeError("Raw input SHA-256 changed during execution!")

    generated: list[dict[str, object]] = [
        {
            "path": csv_res["output_path"],
            "rows": csv_res["rows"],
            "cols": csv_res["cols"],
            "bytes": csv_res["output_bytes"],
            "sha256": csv_res["output_sha256"],
        },
        *sep_res["outputs"],
        *oct_res["outputs"],
        {
            "path": npci_res["output_path"],
            "rows": npci_res["rows"],
            "cols": npci_res["cols"],
            "bytes": npci_res["output_bytes"],
            "sha256": npci_res["output_sha256"],
        },
    ]

    return {
        "staging_dir": str(safe_staging),
        "raw_hashes_before": raw_before,
        "raw_hashes_after": raw_after,
        "outputs": generated,
    }


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Run all reconstructed Phase 5 ETL scripts into an isolated staging directory."
    )
    parser.add_argument("--raw-dir", type=Path, default=DEFAULT_RAW_DIR, help="Read-only raw dataset folder")
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=DEFAULT_STAGING_DIR,
        help="Staging output folder (refuses canonical data/processed/)",
    )
    parser.add_argument(
        "--skip-raw-hash-check",
        action="store_true",
        help="Skip verifying raw input SHA-256 checksums before preparation",
    )
    args = parser.parse_args()

    summary = run_all(
        raw_dir=args.raw_dir.resolve(),
        staging_dir=args.output_dir.resolve(),
        verify_raw_hashes=not args.skip_raw_hash_check,
    )
    print(f"Staging directory: {summary['staging_dir']}")
    print(f"Generated {len(summary['outputs'])} CSV outputs:")
    for item in summary["outputs"]:
        print(
            f"  - {Path(str(item['path'])).name:38s} | {item['rows']:>5d}x{item['cols']:<2d} "
            f"| {item['bytes']:>9d} bytes | {item['sha256']}"
        )


if __name__ == "__main__":
    main()

