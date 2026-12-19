"""Read-only validator comparing staging Phase 12 CSVs against canonical baselines.

Performs strictly read-only checks on:
1. Raw input SHA-256 immutability (4 raw files).
2. Staging directory file inventory (exact 12 expected CSVs, 0 missing, 0 extra).
3. Encoding (UTF-8 without BOM) and Windows CRLF line ending counts.
4. Structural schemas (exact row count, column count, column names, and order).
5. Key uniqueness and canonical row ordering rules across all 12 outputs.
6. Governance invariants (NULLs, derived Sep 2023 PPI, USSD subset, AePS alias,
   RBI B.1.1 subtotal, 188 formulas per release, Jauuary 2025 correction,
   Sep->Oct Mobile Payments revisions, and NPCI trailing whitespace/unit flags).
7. Cell-by-cell and byte-level SHA-256 parity against data/processed/.
"""

from __future__ import annotations

import argparse
import csv
from decimal import Decimal
import hashlib
from pathlib import Path
import sys

DEFAULT_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_RAW_DIR = DEFAULT_ROOT / "data" / "raw"
DEFAULT_STAGING_DIR = DEFAULT_ROOT / "data" / "processed_staging" / "phase12"
DEFAULT_CANONICAL_DIR = DEFAULT_ROOT / "data" / "processed"

EXPECTED_RAW_HASHES: dict[str, str] = {
    "payments-monthly.csv": "E0CBEA505FDAD683D1B0A6BA813ABDD870802A0D34C7AEA2B06088D1C37F5BA6",
    "PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX": "95DF8E48EE77C979CC73A2EA9762713DBD1FD1DE51F36AFEE322F5B11CD5A1E7",
    "PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX": "2F1A8B11F0618858E7F639DF9CA1E1509D4593EE2D3653740D5314811566230A",
    "Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx": "29EB9036EED9275C4EB8BD079299E68AF84BCB4EFAFB30671DA3B78E22AAB3EE",
}

EXPECTED_FILES: dict[str, tuple[int, int, tuple[str, ...]]] = {
    "csv_monthly_payments.csv": (4617, 22, ("report_month", "metric_code")),
    "rbi_psi_sep2026_payment_systems.csv": (160, 29, ("report_release", "period_label", "item_code")),
    "rbi_psi_sep2026_channels.csv": (60, 29, ("report_release", "period_label", "item_code")),
    "rbi_psi_sep2026_infrastructure.csv": (52, 21, ("report_release", "snapshot_label", "item_code")),
    "rbi_psi_sep2026_international.csv": (30, 23, ("report_release", "report_month", "item_code")),
    "rbi_psi_sep2026_frauds.csv": (49, 20, ("report_release", "report_month")),
    "rbi_psi_oct2026_payment_systems.csv": (160, 29, ("report_release", "period_label", "item_code")),
    "rbi_psi_oct2026_channels.csv": (60, 29, ("report_release", "period_label", "item_code")),
    "rbi_psi_oct2026_infrastructure.csv": (52, 21, ("report_release", "snapshot_label", "item_code")),
    "rbi_psi_oct2026_international.csv": (30, 23, ("report_release", "report_month", "item_code")),
    "rbi_psi_oct2026_frauds.csv": (50, 20, ("report_release", "report_month")),
    "npci_upi_monthly.csv": (12, 25, ("report_month",)),
}


def sha256_file(path: Path) -> str:
    """Compute uppercase SHA-256 hex digest of a file."""
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest().upper()


def read_csv_raw(path: Path) -> tuple[list[str], list[list[str]]]:
    """Read UTF-8 CSV headers and rows strictly as raw strings."""
    with path.open("r", encoding="utf-8", newline="") as handle:
        reader = csv.reader(handle)
        headers = next(reader)
        rows = list(reader)
    return headers, rows


def find_first_cell_diff(staging_path: Path, canonical_path: Path) -> str:
    """Locate the first exact header, row count, or cell difference between two CSVs."""
    s_hdr, s_rows = read_csv_raw(staging_path)
    c_hdr, c_rows = read_csv_raw(canonical_path)
    if s_hdr != c_hdr:
        return f"header mismatch: staging={s_hdr} vs canonical={c_hdr}"
    if len(s_rows) != len(c_rows):
        return f"row count mismatch: staging={len(s_rows)} vs canonical={len(c_rows)}"
    for r_idx, (sr, cr) in enumerate(zip(s_rows, c_rows), start=1):
        if sr != cr:
            for c_idx, (sv, cv) in enumerate(zip(sr, cr)):
                if sv != cv:
                    return (
                        f"row={r_idx}, col={s_hdr[c_idx]} ({c_idx}): "
                        f"staging={sv!r} vs canonical={cv!r}"
                    )
    return "no cell diff (encoding or line-ending byte diff)"


def validate_staging(
    raw_dir: Path = DEFAULT_RAW_DIR,
    staging_dir: Path = DEFAULT_STAGING_DIR,
    canonical_dir: Path = DEFAULT_CANONICAL_DIR,
) -> int:
    """Run full read-only validation and byte-level parity audit on staging CSVs."""
    checks: list[tuple[str, bool, str]] = []

    def record(name: str, ok: bool, detail: str) -> None:
        checks.append((name, ok, detail))
        tag = "PASS" if ok else "FAIL"
        print(f"[{tag}] {name}: {detail}")

    # 1. Raw file SHA-256 immutability
    raw_errs: list[str] = []
    for fname, exp_hash in EXPECTED_RAW_HASHES.items():
        p = raw_dir / fname
        if not p.exists():
            raw_errs.append(f"missing:{fname}")
        else:
            act = sha256_file(p)
            if act != exp_hash:
                raw_errs.append(f"hash:{fname}={act}")
    record("Raw inputs SHA-256 intact (4 files)", len(raw_errs) == 0, f"issues={raw_errs}")

    # 2. Exact file inventory (0 missing, 0 extra)
    if not staging_dir.exists():
        record("Staging inventory (12 CSVs)", False, f"directory missing: {staging_dir}")
        return 1
    actual_names = {p.name for p in staging_dir.iterdir() if p.is_file()}
    missing = sorted(set(EXPECTED_FILES.keys()) - actual_names)
    extra = sorted(actual_names - set(EXPECTED_FILES.keys()))
    record(
        "Staging file inventory (12 expected, 0 extra)",
        not missing and not extra,
        f"missing={missing}, extra={extra}",
    )

    # 3. Structural, BOM, CRLF, column order, uniqueness & byte-level parity
    struct_errs: list[str] = []
    parity_errs: list[str] = []

    print("\n=== PER-FILE PARITY SUMMARY ===")
    for fname, (exp_rows, exp_cols, pk_cols) in EXPECTED_FILES.items():
        s_path = staging_dir / fname
        c_path = canonical_dir / fname
        if not s_path.exists() or not c_path.exists():
            struct_errs.append(f"missing_pair:{fname}")
            continue

        raw_bytes = s_path.read_bytes()
        has_bom = raw_bytes.startswith(b"\xef\xbb\xbf")
        crlf_count = raw_bytes.count(b"\r\n")
        lf_count = raw_bytes.count(b"\n")
        s_hdr, s_rows = read_csv_raw(s_path)
        c_hdr, _ = read_csv_raw(c_path)

        with s_path.open("r", encoding="utf-8", newline="") as fh:
            s_dicts = list(csv.DictReader(fh))
        seen_keys: set[tuple[str, ...]] = set()
        dups = 0
        for rec in s_dicts:
            k = tuple(rec[c] for c in pk_cols)
            if k in seen_keys:
                dups += 1
            seen_keys.add(k)

        struct_ok = (
            not has_bom
            and crlf_count == exp_rows + 1
            and lf_count == crlf_count
            and len(s_rows) == exp_rows
            and len(s_hdr) == exp_cols
            and s_hdr == c_hdr
            and dups == 0
        )
        if not struct_ok:
            struct_errs.append(
                f"{fname}(bom={has_bom}, crlf={crlf_count}/{exp_rows+1}, lf={lf_count}, "
                f"rows={len(s_rows)}/{exp_rows}, cols={len(s_hdr)}/{exp_cols}, hdr_eq={s_hdr==c_hdr}, dups={dups})"
            )

        s_hash = sha256_file(s_path)
        c_hash = sha256_file(c_path)
        parity_match = s_hash == c_hash and s_path.stat().st_size == c_path.stat().st_size
        if not parity_match:
            diff_detail = find_first_cell_diff(s_path, c_path)
            parity_errs.append(f"{fname}: {diff_detail}")
            print(f"[DIFF] {fname}: staging_sha={s_hash} canonical_sha={c_hash} ({diff_detail})")
        else:
            print(
                f"[EXACT] {fname:38s} | {len(s_rows):>4d}x{len(s_hdr):<2d} | "
                f"{s_path.stat().st_size:>9d} B | sha256={s_hash}"
            )

    print("")
    record(
        "Encoding (no BOM), CRLF, schemas & unique keys (12 files)",
        len(struct_errs) == 0,
        f"errors={struct_errs}",
    )

    # 4. CSV governance & Decimal invariants
    csv_dicts = list(csv.DictReader((staging_dir / "csv_monthly_payments.csv").open(encoding="utf-8", newline="")))
    vol_nulls = sum(1 for r in csv_dicts if r["volume_txns"] == "")
    val_nulls = sum(1 for r in csv_dicts if r["value_inr"] == "")
    cats = {r["category"] for r in csv_dicts}
    mcs = {r["metric_code"] for r in csv_dicts}
    derived = [r for r in csv_dicts if r["is_derived_value"] == "True"]
    ussd = [r for r in csv_dicts if r["metric_code"] == "upi_ussd"]
    alias = [r for r in csv_dicts if r["metric_code"] == "micro_atm_aeps_cash_withdrawals"]
    subs_csv = {r["metric_code"] for r in csv_dicts if r["is_subtotal"] == "True"}
    csv_gov_ok = (
        len(mcs) == 57
        and len(cats) == 10
        and len(subs_csv) == 19
        and vol_nulls == 125
        and val_nulls == 122
        and len(derived) == 1
        and derived[0]["report_month"] == "2023-09-01"
        and derived[0]["metric_code"] == "ppi_all"
        and derived[0]["volume_txns"] == ""
        and derived[0]["derived_volume_txns"] == "614316238"
        and all(r["is_subset"] == "True" for r in ussd)
        and len(ussd) == 81
        and all(r["is_alias_duplicate"] == "True" for r in alias)
        and len(alias) == 81
    )
    record(
        "CSV governance (57 metrics, 10 cats, 19 subtotals, NULLs, derived PPI, USSD, AePS alias)",
        csv_gov_ok,
        f"mcs={len(mcs)}, cats={len(cats)}, subs={len(subs_csv)}, vol_nulls={vol_nulls}, val_nulls={val_nulls}",
    )

    # 5. RBI governance, formulas, B.1.1 subtotal, typos & Sep->Oct revision check
    sep_ps = list(csv.DictReader((staging_dir / "rbi_psi_sep2026_payment_systems.csv").open(encoding="utf-8", newline="")))
    sep_ch = list(csv.DictReader((staging_dir / "rbi_psi_sep2026_channels.csv").open(encoding="utf-8", newline="")))
    sep_inf = list(csv.DictReader((staging_dir / "rbi_psi_sep2026_infrastructure.csv").open(encoding="utf-8", newline="")))
    sep_intl = list(csv.DictReader((staging_dir / "rbi_psi_sep2026_international.csv").open(encoding="utf-8", newline="")))
    sep_fr = list(csv.DictReader((staging_dir / "rbi_psi_sep2026_frauds.csv").open(encoding="utf-8", newline="")))

    oct_ps = list(csv.DictReader((staging_dir / "rbi_psi_oct2026_payment_systems.csv").open(encoding="utf-8", newline="")))
    oct_ch = list(csv.DictReader((staging_dir / "rbi_psi_oct2026_channels.csv").open(encoding="utf-8", newline="")))
    oct_inf = list(csv.DictReader((staging_dir / "rbi_psi_oct2026_infrastructure.csv").open(encoding="utf-8", newline="")))
    oct_intl = list(csv.DictReader((staging_dir / "rbi_psi_oct2026_international.csv").open(encoding="utf-8", newline="")))
    oct_fr = list(csv.DictReader((staging_dir / "rbi_psi_oct2026_frauds.csv").open(encoding="utf-8", newline="")))

    def count_rbi_formulas(ps, ch, inf, intl):
        return (
            sum(int(r["volume_is_formula"] == "True") + int(r["value_is_formula"] == "True") for r in ps)
            + sum(int(r["volume_is_formula"] == "True") + int(r["value_is_formula"] == "True") for r in ch)
            + sum(int(r["is_formula"] == "True") for r in inf)
            + sum(int(r["volume_is_formula"] == "True") + int(r["value_is_formula"] == "True") for r in intl)
        )

    sep_f_cnt = count_rbi_formulas(sep_ps, sep_ch, sep_inf, sep_intl)
    oct_f_cnt = count_rbi_formulas(oct_ps, oct_ch, oct_inf, oct_intl)
    miss_f = sum(
        1
        for rows in (sep_ps, sep_ch, sep_inf, sep_intl, oct_ps, oct_ch, oct_inf, oct_intl)
        for r in rows
        if r["missing_cached_formula"] == "True"
    )
    b11_subs = [r["is_subtotal"] for r in sep_ps + oct_ps if r["item_code"] == "B.1.1"]
    ussd_rbi = [r["is_subset"] for r in sep_ps + oct_ps if r["item_code"] == "B.2.6.1"]
    inf89_notes = [r["footnote_flags"] for r in sep_inf + oct_inf if r["item_code"] == "3.1"]
    fr_corr_sep = [r for r in sep_fr if r["label_was_corrected"] == "True"]
    fr_corr_oct = [r for r in oct_fr if r["label_was_corrected"] == "True"]

    sep_mob = {r["item_code"]: Decimal(r["value_crore"]) for r in sep_ch if r["period_label"] == "September 2026" and r["item_code"] in ("1", "1.1", "1.2")}
    oct_mob = {r["item_code"]: Decimal(r["value_crore"]) for r in oct_ch if r["period_label"] == "September 2026" and r["item_code"] in ("1", "1.1", "1.2")}
    mob_deltas = {k: oct_mob[k] - sep_mob[k] for k in ("1", "1.1", "1.2")}
    rbi_gov_ok = (
        sep_f_cnt == 188
        and oct_f_cnt == 188
        and miss_f == 0
        and b11_subs == ["True"] * 8
        and ussd_rbi == ["True"] * 8
        and inf89_notes == ["#|$"] * 8
        and len(fr_corr_sep) == 1
        and len(fr_corr_oct) == 1
        and fr_corr_sep[0]["raw_month_label"] == "Jauuary 2025"
        and fr_corr_sep[0]["month_label_corrected"] == "January 2025"
        and mob_deltas == {
            "1": Decimal("32.8581009003"),
            "1.1": Decimal("1.1224652"),
            "1.2": Decimal("31.7356357"),
        }
    )
    record(
        "RBI governance (188 formulas/rel, B.1.1 subtotal, #|$ notes, Jauuary typo, Sep->Oct revisions)",
        rbi_gov_ok,
        f"formulas=({sep_f_cnt},{oct_f_cnt}), miss={miss_f}, mob_delta_1={mob_deltas['1']}",
    )

    # 6. NPCI governance checks
    npci = list(csv.DictReader((staging_dir / "npci_upi_monthly.csv").open(encoding="utf-8", newline="")))
    ws_rows = [r for r in npci if r["had_trailing_whitespace"] == "True"]
    npci_ok = (
        [r["report_month"] for r in npci] == sorted(r["report_month"] for r in npci)
        and [r["report_month"] for r in ws_rows] == ["2025-04-01", "2025-05-01", "2025-06-01"]
        and all(r["trailing_whitespace_fields"] == "Banks|Volume" for r in ws_rows)
        and all(r["value_currency_assumed"] == "True" for r in npci)
        and all(r["value_unit"] == "INR crore (assumed)" for r in npci)
        and all(Decimal(r["volume_lakh"]) == Decimal(r["volume_mn"]) * Decimal("10") and r["volume_lakh"].endswith("0") for r in npci)
    )
    record(
        "NPCI governance (chronological, Apr-Jun tabs, Decimal * 10, currency assumption)",
        npci_ok,
        f"rows={len(npci)}, ws_rows={len(ws_rows)}",
    )

    # 7. Byte-level SHA-256 parity across all 12 files
    record(
        "Byte-level SHA-256 parity vs canonical data/processed/ (12 files)",
        len(parity_errs) == 0,
        f"mismatches={len(parity_errs)}" + (f" detail={parity_errs}" if parity_errs else ""),
    )

    passed = sum(1 for _, ok, _ in checks if ok)
    print(f"\nSUMMARY: {passed}/{len(checks)} validation checks PASSED, {len(checks) - passed} FAILED")
    return 0 if passed == len(checks) else 1


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Validate staged Phase 12 CSV outputs and verify byte-level parity with data/processed/."
    )
    parser.add_argument("--raw-dir", type=Path, default=DEFAULT_RAW_DIR, help="Raw inputs directory")
    parser.add_argument("--staging-dir", type=Path, default=DEFAULT_STAGING_DIR, help="Staging CSV directory")
    parser.add_argument("--canonical-dir", type=Path, default=DEFAULT_CANONICAL_DIR, help="Canonical data/processed/ directory")
    args = parser.parse_args()

    sys.exit(
        validate_staging(
            raw_dir=args.raw_dir.resolve(),
            staging_dir=args.staging_dir.resolve(),
            canonical_dir=args.canonical_dir.resolve(),
        )
    )


if __name__ == "__main__":
    main()

