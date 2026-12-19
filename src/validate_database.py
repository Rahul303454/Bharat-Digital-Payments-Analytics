"""Independent validation suite for Bharat Digital Payments SQLite database."""

from __future__ import annotations

import csv
from decimal import Decimal
import hashlib
from pathlib import Path
import sqlite3
import sys

INT64_MIN = -(1 << 63)
INT64_MAX = (1 << 63) - 1

EXPECTED_TABLES = {
    "csv_monthly_payments": 4617,
    "rbi_psi_payment_systems": 320,
    "rbi_psi_channels": 120,
    "rbi_psi_infrastructure": 104,
    "rbi_psi_international": 60,
    "rbi_psi_frauds": 99,
    "npci_upi_monthly": 12,
}

EXPECTED_VIEWS = {
    "v_rbi_latest_payment_systems": 240,
    "v_rbi_latest_channels": 90,
    "v_rbi_latest_infrastructure": 78,
    "v_rbi_latest_international": 45,
    "v_rbi_latest_frauds": 50,
    "v_monthly_payments_extended": 4782,
    "v_upi_source_reconciliation": 12,
}

EXPECTED_RAW_HASHES = {
    "payments-monthly.csv": "E0CBEA505FDAD683D1B0A6BA813ABDD870802A0D34C7AEA2B06088D1C37F5BA6",
    "Product-Statistics-UPI-Product-statistics-upi-2025-26-Monthly.xlsx": "29EB9036EED9275C4EB8BD079299E68AF84BCB4EFAFB30671DA3B78E22AAB3EE",
    "PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX": "95DF8E48EE77C979CC73A2EA9762713DBD1FD1DE51F36AFEE322F5B11CD5A1E7",
    "PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX": "2F1A8B11F0618858E7F639DF9CA1E1509D4593EE2D3653740D5314811566230A",
}


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            h.update(chunk)
    return h.hexdigest().upper()


def read_csv_rows(path: Path) -> list[dict[str, str]]:
    with path.open("r", encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def check_real_parity(exact_text: str, real_val: float, label: str) -> None:
    dec = Decimal(exact_text)
    dec_float = Decimal(str(real_val))
    if dec == 0:
        if real_val != 0.0:
            raise AssertionError(f"{label}: expected 0.0, got {real_val}")
    else:
        rel_err = abs(dec - dec_float) / abs(dec)
        if rel_err > Decimal("1e-12"):
            raise AssertionError(f"{label}: rel_err={rel_err} > 1e-12 (exact={exact_text}, real={real_val})")


def run_validation(root: Path) -> int:
    db_path = root / "data" / "database" / "bharat_digital_payments.db"
    processed_dir = root / "data" / "processed"
    raw_dir = root / "data" / "raw"

    results: list[tuple[str, bool, str]] = []

    def record(name: str, passed: bool, detail: str) -> None:
        results.append((name, passed, detail))
        status = "PASS" if passed else "FAIL"
        print(f"[{status}] {name}: {detail}")

    conn = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)
    conn.row_factory = sqlite3.Row

    integ = conn.execute("PRAGMA integrity_check;").fetchone()[0]
    record("PRAGMA integrity_check", integ == "ok", f"result={integ}")

    for table, expected in EXPECTED_TABLES.items():
        cnt = conn.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
        record(f"Table count {table}", cnt == expected, f"actual={cnt}, expected={expected}")

    pk_checks = {
        "csv_monthly_payments": "report_month, metric_code",
        "rbi_psi_payment_systems": "report_release, period_label, item_code",
        "rbi_psi_channels": "report_release, period_label, item_code",
        "rbi_psi_infrastructure": "report_release, snapshot_label, item_code",
        "rbi_psi_international": "report_release, report_month, item_code",
        "rbi_psi_frauds": "report_release, report_month",
        "npci_upi_monthly": "report_month",
    }
    dup_total = 0
    for table, pk_cols in pk_checks.items():
        dups = conn.execute(
            f"SELECT COUNT(*) FROM (SELECT {pk_cols}, COUNT(*) c FROM {table} GROUP BY {pk_cols} HAVING c > 1)"
        ).fetchone()[0]
        dup_total += dups
    record("Primary key uniqueness (7 tables)", dup_total == 0, f"duplicate_pk_groups={dup_total}")

    for view, expected in EXPECTED_VIEWS.items():
        cnt = conn.execute(f"SELECT COUNT(*) FROM {view}").fetchone()[0]
        record(f"View count {view}", cnt == expected, f"actual={cnt}, expected={expected}")

    csv_nulls = conn.execute(
        """
        SELECT
            SUM(CASE WHEN volume_txns IS NULL THEN 1 ELSE 0 END) AS v_nulls,
            SUM(CASE WHEN value_inr IS NULL THEN 1 ELSE 0 END) AS val_nulls,
            SUM(CASE WHEN value_paise IS NULL THEN 1 ELSE 0 END) AS p_nulls,
            SUM(CASE WHEN derived_volume_txns IS NOT NULL THEN 1 ELSE 0 END) AS derived_cnt
        FROM csv_monthly_payments
        """
    ).fetchone()
    null_ok = (
        csv_nulls["v_nulls"] == 125
        and csv_nulls["val_nulls"] == 122
        and csv_nulls["p_nulls"] == 122
        and csv_nulls["derived_cnt"] == 1
    )
    record(
        "CSV NULL & PPI derived preservation",
        null_ok,
        f"vol_nulls={csv_nulls['v_nulls']}, val_nulls={csv_nulls['val_nulls']}, "
        f"paise_nulls={csv_nulls['p_nulls']}, derived_rows={csv_nulls['derived_cnt']}",
    )

    ppi_row = conn.execute(
        """
        SELECT volume_txns, volume_lakh, derived_volume_txns, is_derived_value
        FROM csv_monthly_payments
        WHERE report_month = '2023-09-01' AND metric_code = 'ppi_all'
        """
    ).fetchone()
    ppi_ok = (
        ppi_row["volume_txns"] is None
        and ppi_row["volume_lakh"] is None
        and ppi_row["derived_volume_txns"] == 614316238
        and ppi_row["is_derived_value"] == 1
    )
    record("Sep 2023 PPI base NULL + derived separate", ppi_ok, dict(ppi_row).__str__())

    rbi_fy_nulls = conn.execute(
        "SELECT (SELECT COUNT(*) FROM rbi_psi_payment_systems WHERE period_date IS NULL) AS p1, "
        "(SELECT COUNT(*) FROM rbi_psi_channels WHERE period_date IS NULL) AS p2"
    ).fetchone()
    record(
        "RBI FY 2025-26 period_date NULLs",
        rbi_fy_nulls["p1"] == 80 and rbi_fy_nulls["p2"] == 30,
        f"part1_nulls={rbi_fy_nulls['p1']}, part2_nulls={rbi_fy_nulls['p2']}",
    )

    csv_src = {(r["report_month"], r["metric_code"]): r for r in read_csv_rows(processed_dir / "csv_monthly_payments.csv")}
    csv_db = conn.execute(
        "SELECT report_month, metric_code, value_inr, value_inr_exact, value_paise, "
        "volume_lakh, volume_lakh_exact, value_crore, value_crore_exact FROM csv_monthly_payments"
    ).fetchall()
    paise_checked = 0
    for row in csv_db:
        src = csv_src[(row["report_month"], row["metric_code"])]
        if src["value_inr"] == "":
            assert row["value_inr"] is None and row["value_inr_exact"] is None and row["value_paise"] is None
        else:
            assert row["value_inr_exact"] == src["value_inr"]
            dec = Decimal(row["value_inr_exact"])
            exp = dec.normalize().as_tuple().exponent
            assert isinstance(exp, int) and exp >= -2, f"Unexpected >2 decimals: {row['value_inr_exact']}"
            expected_paise = int(dec * Decimal("100"))
            assert INT64_MIN <= expected_paise <= INT64_MAX
            assert row["value_paise"] == expected_paise
            check_real_parity(row["value_inr_exact"], row["value_inr"], "csv.value_inr")
            paise_checked += 1
        if row["volume_lakh_exact"] is not None:
            assert row["volume_lakh_exact"] == src["volume_lakh"]
            check_real_parity(row["volume_lakh_exact"], row["volume_lakh"], "csv.volume_lakh")
        if row["value_crore_exact"] is not None:
            assert row["value_crore_exact"] == src["value_crore"]
            check_real_parity(row["value_crore_exact"], row["value_crore"], "csv.value_crore")
    record("CSV exact TEXT / paise / REAL parity", paise_checked == 4495, f"paise_exact_rows={paise_checked}")

    rbi_exact_checked = 0
    for rel, fname in [("2026-09", "rbi_psi_sep2026_payment_systems.csv"), ("2026-10", "rbi_psi_oct2026_payment_systems.csv")]:
        for src in read_csv_rows(processed_dir / fname):
            db_row = conn.execute(
                "SELECT volume_lakh, volume_lakh_exact, value_crore, value_crore_exact "
                "FROM rbi_psi_payment_systems WHERE report_release=? AND period_label=? AND item_code=?",
                (rel, src["period_label"], src["item_code"]),
            ).fetchone()
            assert db_row["volume_lakh_exact"] == src["volume_lakh"]
            assert db_row["value_crore_exact"] == src["value_crore"]
            check_real_parity(db_row["volume_lakh_exact"], db_row["volume_lakh"], "rbi_ps.vol")
            check_real_parity(db_row["value_crore_exact"], db_row["value_crore"], "rbi_ps.val")
            rbi_exact_checked += 1
    for rel, fname in [("2026-09", "rbi_psi_sep2026_channels.csv"), ("2026-10", "rbi_psi_oct2026_channels.csv")]:
        for src in read_csv_rows(processed_dir / fname):
            db_row = conn.execute(
                "SELECT volume_lakh, volume_lakh_exact, value_crore, value_crore_exact "
                "FROM rbi_psi_channels WHERE report_release=? AND period_label=? AND item_code=?",
                (rel, src["period_label"], src["item_code"]),
            ).fetchone()
            assert db_row["volume_lakh_exact"] == src["volume_lakh"]
            assert db_row["value_crore_exact"] == src["value_crore"]
            check_real_parity(db_row["volume_lakh_exact"], db_row["volume_lakh"], "rbi_ch.vol")
            check_real_parity(db_row["value_crore_exact"], db_row["value_crore"], "rbi_ch.val")
            rbi_exact_checked += 1
    for rel, fname in [("2026-09", "rbi_psi_sep2026_infrastructure.csv"), ("2026-10", "rbi_psi_oct2026_infrastructure.csv")]:
        for src in read_csv_rows(processed_dir / fname):
            db_row = conn.execute(
                "SELECT infra_count_lakh, infra_count_lakh_exact "
                "FROM rbi_psi_infrastructure WHERE report_release=? AND snapshot_label=? AND item_code=?",
                (rel, src["snapshot_label"], src["item_code"]),
            ).fetchone()
            assert db_row["infra_count_lakh_exact"] == src["infra_count_lakh"]
            check_real_parity(db_row["infra_count_lakh_exact"], db_row["infra_count_lakh"], "rbi_inf.cnt")
            rbi_exact_checked += 1
    for rel, fname in [("2026-09", "rbi_psi_sep2026_international.csv"), ("2026-10", "rbi_psi_oct2026_international.csv")]:
        for src in read_csv_rows(processed_dir / fname):
            db_row = conn.execute(
                "SELECT volume_lakh, volume_lakh_exact, value_crore, value_crore_exact "
                "FROM rbi_psi_international WHERE report_release=? AND report_month=? AND item_code=?",
                (rel, src["report_month"], src["item_code"]),
            ).fetchone()
            assert db_row["volume_lakh_exact"] == src["volume_lakh"]
            assert db_row["value_crore_exact"] == src["value_crore"]
            check_real_parity(db_row["volume_lakh_exact"], db_row["volume_lakh"], "rbi_intl.vol")
            check_real_parity(db_row["value_crore_exact"], db_row["value_crore"], "rbi_intl.val")
            rbi_exact_checked += 1
    for rel, fname in [("2026-09", "rbi_psi_sep2026_frauds.csv"), ("2026-10", "rbi_psi_oct2026_frauds.csv")]:
        for src in read_csv_rows(processed_dir / fname):
            db_row = conn.execute(
                "SELECT fraud_volume_lakh, fraud_volume_lakh_exact, fraud_value_crore, fraud_value_crore_exact, "
                "one_in_x_fraudulent, one_in_x_exact, fts_bps, fts_bps_exact, fts_raw, raw_month_label "
                "FROM rbi_psi_frauds WHERE report_release=? AND report_month=?",
                (rel, src["report_month"]),
            ).fetchone()
            assert db_row["fraud_volume_lakh_exact"] == src["fraud_volume_lakh"]
            assert db_row["fraud_value_crore_exact"] == src["fraud_value_crore"]
            assert db_row["one_in_x_exact"] == src["one_in_x_fraudulent"]
            assert db_row["fts_bps_exact"] == src["fts_bps"]
            assert db_row["fts_raw"] == src["fts_raw"]
            assert db_row["raw_month_label"] == src["raw_month_label"]
            check_real_parity(db_row["fraud_value_crore_exact"], db_row["fraud_value_crore"], "rbi_fr.val")
            rbi_exact_checked += 1
    for src in read_csv_rows(processed_dir / "npci_upi_monthly.csv"):
        db_row = conn.execute(
            "SELECT live_banks_count, volume_mn_exact, volume_lakh_exact, value_crore_exact, value_currency_assumed "
            "FROM npci_upi_monthly WHERE report_month=?",
            (src["report_month"],),
        ).fetchone()
        assert db_row["live_banks_count"] == int(src["live_banks_count"])
        assert db_row["volume_mn_exact"] == src["volume_mn"]
        assert db_row["volume_lakh_exact"] == src["volume_lakh"]
        assert db_row["value_crore_exact"] == src["value_crore"]
        assert db_row["value_currency_assumed"] == 1
        rbi_exact_checked += 1
    record("RBI & NPCI source-to-DB exact parity", rbi_exact_checked == 715, f"rows_verified={rbi_exact_checked}")

    revs = conn.execute(
        """
        SELECT item_code,
            MAX(CASE WHEN report_release='2026-09' THEN value_crore_exact END) AS v_sep,
            MAX(CASE WHEN report_release='2026-10' THEN value_crore_exact END) AS v_oct
        FROM rbi_psi_channels
        WHERE period_label = 'September 2026' AND item_code IN ('1', '1.1', '1.2')
        GROUP BY item_code ORDER BY item_code
        """
    ).fetchall()
    exact_deltas = {r["item_code"]: Decimal(r["v_oct"]) - Decimal(r["v_sep"]) for r in revs}
    deltas = {k: str(v) for k, v in exact_deltas.items()}
    rounded_6 = {k: str(v.quantize(Decimal("0.000001"))) for k, v in exact_deltas.items()}
    rev_ok = (
        exact_deltas.get("1") == Decimal("32.8581009003")
        and exact_deltas.get("1.1") == Decimal("1.1224652")
        and exact_deltas.get("1.2") == Decimal("31.7356357")
        and rounded_6 == {"1": "32.858101", "1.1": "1.122465", "1.2": "31.735636"}
    )
    latest_ch_val = conn.execute(
        "SELECT value_crore_exact, report_release FROM v_rbi_latest_channels WHERE period_label='September 2026' AND item_code='1'"
    ).fetchone()
    record(
        "RBI Sep-to-Oct Mobile Payments revisions",
        rev_ok and latest_ch_val["report_release"] == "2026-10",
        f"exact_deltas={deltas}, rounded_6dp={rounded_6}, latest_release={latest_ch_val['report_release']}",
    )

    latest_dups = 0
    for view, key_cols in [
        ("v_rbi_latest_payment_systems", "period_label, item_code"),
        ("v_rbi_latest_channels", "period_label, item_code"),
        ("v_rbi_latest_infrastructure", "snapshot_label, item_code"),
        ("v_rbi_latest_international", "report_month, item_code"),
        ("v_rbi_latest_frauds", "report_month"),
        ("v_monthly_payments_extended", "report_month, metric_code"),
        ("v_upi_source_reconciliation", "report_month"),
    ]:
        latest_dups += conn.execute(
            f"SELECT COUNT(*) FROM (SELECT {key_cols}, COUNT(*) c FROM {view} GROUP BY {key_cols} HAVING c > 1)"
        ).fetchone()[0]
    record("Zero unintended double-counting across all 7 views", latest_dups == 0, f"duplicate_view_keys={latest_dups}")

    ext_stats = conn.execute(
        "SELECT COUNT(DISTINCT report_month) AS months, MIN(report_month) AS mn, MAX(report_month) AS mx "
        "FROM v_monthly_payments_extended"
    ).fetchone()
    ecs_stats = conn.execute(
        "SELECT metric_code, COUNT(*) AS cnt, MAX(report_month) AS mx, MAX(has_rbi_equivalent) AS rbi_eq "
        "FROM v_monthly_payments_extended WHERE metric_code IN ('ecs_credit', 'ecs_debit') GROUP BY metric_code"
    ).fetchall()
    aeps_stats = conn.execute(
        "SELECT COUNT(*) AS cnt, MIN(is_alias_duplicate) AS min_a, MAX(is_alias_duplicate) AS max_a "
        "FROM v_monthly_payments_extended WHERE metric_code = 'micro_atm_aeps_cash_withdrawals'"
    ).fetchone()
    aug_oct_ecs = conn.execute(
        "SELECT COUNT(*) FROM v_monthly_payments_extended WHERE metric_code IN ('ecs_credit', 'ecs_debit') AND report_month >= '2026-08-01'"
    ).fetchone()[0]
    ext_ok = (
        ext_stats["months"] == 84
        and ext_stats["mn"] == "2019-11-01"
        and ext_stats["mx"] == "2026-10-01"
        and all(r["cnt"] == 81 and r["mx"] == "2026-07-01" and r["rbi_eq"] == 0 for r in ecs_stats)
        and aug_oct_ecs == 0
        and aeps_stats["cnt"] == 84
        and aeps_stats["min_a"] == 1
        and aeps_stats["max_a"] == 1
    )
    record(
        "Extended view 84 months + ECS + AePS alias",
        ext_ok,
        f"months={ext_stats['months']}, aug_oct_ecs={aug_oct_ecs}, aeps_rows={aeps_stats['cnt']} (alias={aeps_stats['min_a']})",
    )

    upi_rec = conn.execute(
        "SELECT COUNT(*) AS cnt, "
        "SUM(CASE WHEN rbi_volume_lakh IS NOT NULL THEN 1 ELSE 0 END) AS rbi_overlap "
        "FROM v_upi_source_reconciliation"
    ).fetchone()
    record(
        "UPI reconciliation view",
        upi_rec["cnt"] == 12 and upi_rec["rbi_overlap"] == 2,
        f"rows={upi_rec['cnt']}, rbi_monthly_overlap_rows={upi_rec['rbi_overlap']}",
    )

    hash_mismatches = []
    for fname, expected_hash in EXPECTED_RAW_HASHES.items():
        actual = sha256_file(raw_dir / fname)
        if actual != expected_hash:
            hash_mismatches.append((fname, actual))
    record("Raw datasets SHA-256 intact (4 files)", len(hash_mismatches) == 0, f"mismatches={hash_mismatches}")

    conn.close()
    failed = sum(1 for _, ok, _ in results if not ok)
    print(f"\nSUMMARY: {len(results) - failed}/{len(results)} checks PASSED, {failed} FAILED")
    return 1 if failed else 0


if __name__ == "__main__":
    default_root = Path(__file__).resolve().parent.parent
    sys.exit(run_validation(default_root))
