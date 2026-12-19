"""Reconstruct Phase 5 Steps 2 & 3: prepare official RBI PSI workbooks (Parts I-V).

Supports --release sep2026 and --release oct2026 (or all). Reads the raw RBI
Payment System Indicators Excel workbook using two-pass openpyxl loading
(data_only=False for formula detection, data_only=True for cached numeric
values), enforces zero guessed fallbacks if a cached formula value is missing,
normalizes footnotes and the Part V 'Jauuary 2025' typo while preserving raw
labels, and writes 5 UTF-8 CRLF CSVs per release strictly into staging.
"""

from __future__ import annotations

import argparse
import csv
from dataclasses import dataclass
from datetime import datetime
import hashlib
import math
from pathlib import Path
import re
import openpyxl
from openpyxl.utils import column_index_from_string, get_column_letter

DEFAULT_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_RAW_DIR = DEFAULT_ROOT / "data" / "raw"
DEFAULT_OUTPUT_DIR = DEFAULT_ROOT / "data" / "processed_staging" / "phase12"

SOURCE_NAME = "rbi_psi_official"
IS_PROVISIONAL = True
CANONICAL_FOOTNOTE_ORDER = ("#", "$", "*", "@")
MONTH_TYPO_MAP = {"Jauuary": "January"}
FTS_PATTERN = re.compile(r"^\d+(\.\d+)?\s*bps$")


@dataclass(frozen=True)
class ReleaseConfig:
    """Release-specific coordinates, period mappings, and expected baselines."""

    key: str
    report_release: str
    source_file: str
    expected_sha256: str
    source_sheet: str
    output_prefix: str
    footnote_row: int
    notes_row: int
    part5_end_row: int
    expected_part5_rows: int
    part12_periods: tuple[tuple[str, str, str, str, str, str], ...]
    part3_snapshots: tuple[tuple[str, str, str, str], ...]
    part4_periods: tuple[tuple[str, str, str, str, str], ...]


RELEASE_CONFIGS: dict[str, ReleaseConfig] = {
    "sep2026": ReleaseConfig(
        key="sep2026",
        report_release="2026-09",
        source_file="PSI0920261A41E53EAAEF41EDA7FCB4049F0055DF.XLSX",
        expected_sha256="95DF8E48EE77C979CC73A2EA9762713DBD1FD1DE51F36AFEE322F5B11CD5A1E7",
        source_sheet="September 2026",
        output_prefix="rbi_psi_sep2026",
        footnote_row=168,
        notes_row=172,
        part5_end_row=167,
        expected_part5_rows=49,
        part12_periods=(
            ("fiscal_year", "FY 2025-26", "", "FY 2025-26", "C", "G"),
            ("monthly", "September 2025", "2025-09-01", "FY 2025-26", "D", "H"),
            ("monthly", "August 2026", "2026-08-01", "FY 2026-27", "E", "I"),
            ("monthly", "September 2026", "2026-09-01", "FY 2026-27", "F", "J"),
        ),
        part3_snapshots=(
            ("as_on_date", "As on March 2026", "2026-03-31", "C"),
            ("monthly", "September 2025", "2025-09-01", "D"),
            ("monthly", "August 2026", "2026-08-01", "E"),
            ("monthly", "September 2026", "2026-09-01", "F"),
        ),
        part4_periods=(
            ("2026-08-01", "FY 2026-27", "August 2026", "C", "E"),
            ("2026-09-01", "FY 2026-27", "September 2026", "D", "F"),
        ),
    ),
    "oct2026": ReleaseConfig(
        key="oct2026",
        report_release="2026-10",
        source_file="PSI102026A94B6E29544A42288EFDBC9617C96807.XLSX",
        expected_sha256="2F1A8B11F0618858E7F639DF9CA1E1509D4593EE2D3653740D5314811566230A",
        source_sheet="October 2026",
        output_prefix="rbi_psi_oct2026",
        footnote_row=170,
        notes_row=174,
        part5_end_row=168,
        expected_part5_rows=50,
        part12_periods=(
            ("fiscal_year", "FY 2025-26", "", "FY 2025-26", "C", "G"),
            ("monthly", "October 2025", "2025-10-01", "FY 2025-26", "D", "H"),
            ("monthly", "September 2026", "2026-09-01", "FY 2026-27", "E", "I"),
            ("monthly", "October 2026", "2026-10-01", "FY 2026-27", "F", "J"),
        ),
        part3_snapshots=(
            ("as_on_date", "As on March 2026", "2026-03-31", "C"),
            ("monthly", "October 2025", "2025-10-01", "D"),
            ("monthly", "September 2026", "2026-09-01", "E"),
            ("monthly", "October 2026", "2026-10-01", "F"),
        ),
        part4_periods=(
            ("2026-09-01", "FY 2026-27", "September 2026", "C", "E"),
            ("2026-10-01", "FY 2026-27", "October 2026", "D", "F"),
        ),
    ),
}

PART12_COLUMNS: list[str] = [
    "report_release",
    "is_provisional",
    "period_type",
    "period_label",
    "period_date",
    "fiscal_year",
    "section",
    "subsection",
    "item_code",
    "item_name",
    "original_label",
    "is_subtotal",
    "is_subset",
    "footnote_flags",
    "footnote_notes",
    "volume_lakh",
    "value_crore",
    "volume_unit",
    "value_unit",
    "source_part",
    "source_sheet",
    "source_row",
    "source_volume_cell",
    "source_value_cell",
    "volume_is_formula",
    "value_is_formula",
    "missing_cached_formula",
    "source_name",
    "source_file",
]

PART3_COLUMNS: list[str] = [
    "report_release",
    "is_provisional",
    "period_type",
    "snapshot_label",
    "snapshot_date",
    "item_code",
    "item_name",
    "original_label",
    "is_subtotal",
    "footnote_flags",
    "footnote_notes",
    "infra_count_lakh",
    "unit",
    "source_part",
    "source_sheet",
    "source_row",
    "source_cell",
    "is_formula",
    "missing_cached_formula",
    "source_name",
    "source_file",
]

PART4_COLUMNS: list[str] = [
    "report_release",
    "is_provisional",
    "report_month",
    "fiscal_year",
    "period_label",
    "item_code",
    "item_name",
    "original_label",
    "is_subtotal",
    "volume_lakh",
    "value_crore",
    "volume_unit",
    "value_unit",
    "source_part",
    "source_sheet",
    "source_row",
    "source_volume_cell",
    "source_value_cell",
    "volume_is_formula",
    "value_is_formula",
    "missing_cached_formula",
    "source_name",
    "source_file",
]

PART5_COLUMNS: list[str] = [
    "report_release",
    "is_provisional",
    "report_month",
    "fiscal_year",
    "raw_month_label",
    "month_label_corrected",
    "label_was_corrected",
    "fraud_volume_lakh",
    "fraud_value_crore",
    "one_in_x_fraudulent",
    "fts_raw",
    "fts_bps",
    "volume_unit",
    "value_unit",
    "fts_unit",
    "source_part",
    "source_sheet",
    "source_row",
    "source_name",
    "source_file",
]

# Canonical Part I items (source_row, section, subsection, item_code, item_name, original_label, is_subtotal, is_subset, footnote_flags).
# Note: B.1.1 (Customer Transactions) is flagged is_subtotal=True per docs/etl_canonical_metadata_spec.md Sec 4.4 / 6.3.
PART1_ITEMS: tuple[tuple[int, str, str, str, str, str, bool, bool, str], ...] = (
    (10, "A. Settlement Systems", "Financial Market Infrastructures (FMIs)", "A.1", "CCIL Operated Systems", "1 CCIL Operated Systems", True, False, ""),
    (11, "A. Settlement Systems", "Financial Market Infrastructures (FMIs)", "A.1.1", "Govt. Securities Clearing", "1.1 Govt. Securities Clearing", True, False, ""),
    (12, "A. Settlement Systems", "Financial Market Infrastructures (FMIs)", "A.1.1.1", "Outright", "1.1.1 Outright", False, False, ""),
    (13, "A. Settlement Systems", "Financial Market Infrastructures (FMIs)", "A.1.1.2", "Repo", "1.1.2 Repo", False, False, ""),
    (14, "A. Settlement Systems", "Financial Market Infrastructures (FMIs)", "A.1.1.3", "Tri-party Repo", "1.1.3 Tri-party Repo", False, False, ""),
    (15, "A. Settlement Systems", "Financial Market Infrastructures (FMIs)", "A.1.2", "Forex Clearing", "1.2 Forex Clearing", False, False, ""),
    (16, "A. Settlement Systems", "Financial Market Infrastructures (FMIs)", "A.1.3", "Rupee Derivatives", "1.3 Rupee Derivatives @", False, False, "@"),
    (19, "B. Payment Systems", "I Financial Market Infrastructures (FMIs)", "B.1", "Credit Transfers - RTGS", "1 Credit Transfers - RTGS", True, False, ""),
    (20, "B. Payment Systems", "I Financial Market Infrastructures (FMIs)", "B.1.1", "Customer Transactions", "1.1 Customer Transactions", True, False, ""),
    (21, "B. Payment Systems", "I Financial Market Infrastructures (FMIs)", "B.1.2", "Interbank Transactions", "1.2 Interbank Transactions", False, False, ""),
    (23, "B. Payment Systems", "II Retail", "B.2", "Credit Transfers - Retail", "2 Credit Transfers - Retail", True, False, ""),
    (24, "B. Payment Systems", "II Retail", "B.2.1", "AePS (Fund Transfers)", "2.1 AePS (Fund Transfers) @", False, False, "@"),
    (25, "B. Payment Systems", "II Retail", "B.2.2", "APBS", "2.2 APBS $", False, False, "$"),
    (26, "B. Payment Systems", "II Retail", "B.2.3", "IMPS", "2.3 IMPS", False, False, ""),
    (27, "B. Payment Systems", "II Retail", "B.2.4", "NACH Cr", "2.4 NACH Cr $", False, False, "$"),
    (28, "B. Payment Systems", "II Retail", "B.2.5", "NEFT", "2.5 NEFT", False, False, ""),
    (29, "B. Payment Systems", "II Retail", "B.2.6", "UPI", "2.6 UPI @", False, False, "@"),
    (30, "B. Payment Systems", "II Retail", "B.2.6.1", "of which USSD", "2.6.1 of which USSD @", False, True, "@"),
    (31, "B. Payment Systems", "II Retail", "B.3", "Debit Transfers and Direct Debits", "3 Debit Transfers and Direct Debits ", True, False, ""),
    (32, "B. Payment Systems", "II Retail", "B.3.1", "BHIM Aadhaar Pay", "3.1 BHIM Aadhaar Pay @", False, False, "@"),
    (33, "B. Payment Systems", "II Retail", "B.3.2", "NACH Dr", "3.2 NACH Dr $", False, False, "$"),
    (34, "B. Payment Systems", "II Retail", "B.3.3", "NETC (linked to bank account)", "3.3 NETC (linked to bank account) @", False, False, "@"),
    (35, "B. Payment Systems", "II Retail", "B.4", "Card Payments", "4 Card Payments", True, False, ""),
    (36, "B. Payment Systems", "II Retail", "B.4.1", "Credit Cards", "4.1 Credit Cards ", True, False, ""),
    (37, "B. Payment Systems", "II Retail", "B.4.1.1", "PoS based", "4.1.1 PoS based $", False, False, "$"),
    (38, "B. Payment Systems", "II Retail", "B.4.1.2", "Others", "4.1.2 Others $", False, False, "$"),
    (39, "B. Payment Systems", "II Retail", "B.4.2", "Debit Cards", "4.2 Debit Cards", True, False, ""),
    (40, "B. Payment Systems", "II Retail", "B.4.2.1", "PoS based", "4.2.1 PoS based $", False, False, "$"),
    (41, "B. Payment Systems", "II Retail", "B.4.2.2", "Others", "4.2.2 Others $", False, False, "$"),
    (42, "B. Payment Systems", "II Retail", "B.5", "Prepaid Payment Instruments", "5 Prepaid Payment Instruments", True, False, ""),
    (43, "B. Payment Systems", "II Retail", "B.5.1", "Wallets", "5.1 Wallets", False, False, ""),
    (44, "B. Payment Systems", "II Retail", "B.5.2", "Cards", "5.2 Cards", True, False, ""),
    (45, "B. Payment Systems", "II Retail", "B.5.2.1", "PoS based", "5.2.1 PoS based $", False, False, "$"),
    (46, "B. Payment Systems", "II Retail", "B.5.2.2", "Others", "5.2.2 Others  $", False, False, "$"),
    (47, "B. Payment Systems", "II Retail", "B.6", "Paper-based Instruments", "6 Paper-based Instruments", True, False, ""),
    (48, "B. Payment Systems", "II Retail", "B.6.1", "CTS (NPCI Managed)", "6.1 CTS (NPCI Managed)", False, False, ""),
    (49, "B. Payment Systems", "II Retail", "B.6.2", "Others", "6.2 Others ", False, False, ""),
    (50, "B. Payment Systems", "II Retail", "TOTAL_RETAIL", "Total Retail Payments (2+3+4+5+6)", "Total Retail Payments (2+3+4+5+6)", True, False, ""),
    (51, "B. Payment Systems", "II Retail", "TOTAL_PAYMENTS", "Total Payments (1+2+3+4+5+6)", "Total Payments (1+2+3+4+5+6)", True, False, ""),
    (52, "B. Payment Systems", "II Retail", "TOTAL_DIGITAL", "Total Digital Payments (1+2+3+4+5)", "Total Digital Payments (1+2+3+4+5)", True, False, ""),
)

# Canonical Part II items (source_row, section, subsection, item_code, item_name, original_label, is_subtotal, is_subset, footnote_flags).
PART2_ITEMS: tuple[tuple[int, str, str, str, str, str, bool, bool, str], ...] = (
    (60, "A. Other Payment Channels", "", "1", "Mobile Payments (mobile app based)", "1 Mobile Payments (mobile app based) ", True, False, ""),
    (61, "A. Other Payment Channels", "", "1.1", "Intra-bank", "1.1 Intra-bank $", False, False, "$"),
    (62, "A. Other Payment Channels", "", "1.2", "Inter-bank", "1.2 Inter-bank $", False, False, "$"),
    (63, "A. Other Payment Channels", "", "2", "Internet Payments (Netbanking / internet browser based)", "2 Internet Payments (Netbanking / internet browser based) @", True, False, "@"),
    (64, "A. Other Payment Channels", "", "2.1", "Intra-bank", "2.1 Intra-bank @", False, False, "@"),
    (65, "A. Other Payment Channels", "", "2.2", "Inter-bank", "2.2 Inter-bank @", False, False, "@"),
    (67, "B. ATMs", "", "3", "Cash Withdrawal at ATMs", "3. Cash Withdrawal at ATMs $", True, False, "$"),
    (68, "B. ATMs", "", "3.1", "Using Credit Cards", "3.1 Using Credit Cards $", False, False, "$"),
    (69, "B. ATMs", "", "3.2", "Using Debit Cards", "3.2 Using Debit Cards $", False, False, "$"),
    (70, "B. ATMs", "", "3.3", "Using Pre-paid Cards", "3.3 Using Pre-paid Cards $", False, False, "$"),
    (71, "B. ATMs", "", "4", "Cash Withdrawal at PoS", "4. Cash Withdrawal at PoS $", True, False, "$"),
    (72, "B. ATMs", "", "4.1", "Using Debit Cards", "4.1 Using Debit Cards $", False, False, "$"),
    (73, "B. ATMs", "", "4.2", "Using Pre-paid Cards", "4.2 Using Pre-paid Cards $", False, False, "$"),
    (74, "B. ATMs", "", "5", "Cash Withdrawal at Micro ATMs", "5. Cash Withdrawal at Micro ATMs @", True, False, "@"),
    (75, "B. ATMs", "", "5.1", "AePS", "5.1 AePS @", False, False, "@"),
)

# Canonical Part III items (source_row, item_code, item_name, original_label, is_subtotal, footnote_flags).
PART3_ITEMS: tuple[tuple[int, str, str, str, bool, str], ...] = (
    (82, "1", "Number of Cards", "1 Number of Cards ", True, ""),
    (83, "1.1", "Credit Cards", "1.1 Credit Cards", False, ""),
    (84, "1.2", "Debit Cards", "1.2 Debit Cards", False, ""),
    (85, "2", "Number of PPIs", "2 Number of PPIs @", True, "@"),
    (86, "2.1", "Wallets", "2.1 Wallets @", False, "@"),
    (87, "2.2", "Cards", "2.2 Cards @", False, "@"),
    (88, "3", "Number of ATMs and CRMs", "3 Number of ATMs and CRMs", True, ""),
    (89, "3.1", "Bank owned ATMs and CRMs", "3.1 Bank owned ATMs$ and CRMs#", False, "#|$"),
    (90, "3.2", "White Label ATMs", "3.2 White Label ATMs $", False, "$"),
    (91, "4", "Number of Micro ATMs", "4 Number of Micro ATMs @", False, "@"),
    (92, "5", "Number of PoS Terminals", "5 Number of PoS Terminals ", False, ""),
    (93, "6", "Bharat QR", "6 Bharat QR @", False, "@"),
    (94, "7", "UPI QR", "7 UPI QR *", False, "*"),
)

# Canonical Part IV items (source_row, item_code, item_name, original_label, is_subtotal).
PART4_ITEMS: tuple[tuple[int, str, str, str, bool], ...] = (
    (101, "1", "Card Payments", "1. Card Payments", True),
    (102, "1.1", "Credit Cards", "1.1 Credit Cards ", True),
    (103, "1.1.1", "PoS based", "1.1.1 PoS based ", False),
    (104, "1.1.2", "Online", "1.1.2 Online ", False),
    (105, "1.2", "Debit Cards", "1.2 Debit Cards", True),
    (106, "1.2.1", "PoS based", "1.2.1 PoS based ", False),
    (107, "1.2.2", "Online", "1.2.2 Online ", False),
    (108, "2", "Prepaid Payment Instruments", "2. Prepaid Payment Instruments", True),
    (109, "2.1", "PoS based", "2.1 PoS based ", False),
    (110, "2.2", "Online", "2.2 Online ", False),
    (111, "3", "Cash Withdrawal at ATMs", "3. Cash Withdrawal at ATMs ", True),
    (112, "3.1", "Using Credit Cards", "3.1 Using Credit Cards ", False),
    (113, "3.2", "Using Debit Cards", "3.2 Using Debit Cards", False),
    (114, "3.3", "Using PPIs", "3.3 Using PPIs", False),
    (115, "TOTAL_INTERNATIONAL", "Total International Payments", "Total International Payments", True),
)


def sha256_file(path: Path) -> str:
    """Compute uppercase SHA-256 hex digest of a file."""
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest().upper()


def ensure_staging_dir(output_dir: Path, project_root: Path = DEFAULT_ROOT) -> Path:
    """Refuse writes to raw or canonical processed directories to protect committed data."""
    resolved = output_dir.resolve()
    forbidden_dirs = (
        (project_root / "data" / "raw").resolve(),
        (project_root / "data" / "processed").resolve(),
    )
    for protected in forbidden_dirs:
        if resolved == protected or protected in resolved.parents:
            raise ValueError(
                f"Refusing to write to protected directory {protected}; specify a staging directory instead."
            )
    return resolved


def compute_fiscal_year(iso_date: str) -> str:
    """Convert ISO YYYY-MM-DD month date into Indian April-March FY string."""
    year_str, month_str, _ = iso_date.split("-")
    year, month = int(year_str), int(month_str)
    fy_start = year if month >= 4 else year - 1
    return f"FY {fy_start}-{(fy_start + 1) % 100:02d}"


def load_workbook_cells(
    xlsx_path: Path,
    sheet_name: str,
) -> tuple[dict[tuple[int, int], object], dict[tuple[int, int], object], set[tuple[int, int]]]:
    """Perform two-pass openpyxl read and return (formula_vals, cached_vals, formula_coords)."""
    formula_cells: dict[tuple[int, int], object] = {}
    cached_cells: dict[tuple[int, int], object] = {}
    formula_coords: set[tuple[int, int]] = set()

    wb_f = openpyxl.load_workbook(xlsx_path, read_only=True, data_only=False)
    try:
        if sheet_name not in wb_f.sheetnames:
            raise ValueError(f"Expected sheet {sheet_name!r}, found {wb_f.sheetnames}")
        ws_f = wb_f[sheet_name]
        for row_idx, row in enumerate(ws_f.iter_rows(values_only=True), start=1):
            for col_idx, val in enumerate(row, start=1):
                if val is not None:
                    formula_cells[(row_idx, col_idx)] = val
                    if isinstance(val, str) and val.startswith("="):
                        formula_coords.add((row_idx, col_idx))
    finally:
        wb_f.close()

    wb_v = openpyxl.load_workbook(xlsx_path, read_only=True, data_only=True)
    try:
        ws_v = wb_v[sheet_name]
        for row_idx, row in enumerate(ws_v.iter_rows(values_only=True), start=1):
            for col_idx, val in enumerate(row, start=1):
                if val is not None:
                    cached_cells[(row_idx, col_idx)] = val
    finally:
        wb_v.close()

    return formula_cells, cached_cells, formula_coords


def parse_footnote_definitions(raw_legend: object) -> dict[str, str]:
    """Extract normalized symbol definitions from RBI workbook legend cell."""
    if not isinstance(raw_legend, str) or "@" not in raw_legend:
        raise ValueError(f"Unexpected footnote legend cell content: {raw_legend!r}")
    defs: dict[str, str] = {}
    for line in raw_legend.splitlines():
        stripped = line.strip()
        if not stripped:
            continue
        match = re.match(r"^([@#$*])\s*:\s*(.+)$", stripped)
        if not match:
            raise ValueError(f"Unrecognized footnote definition line: {stripped!r}")
        sym, desc = match.group(1), match.group(2).strip()
        defs[sym] = f"{sym}: {desc}"
    if set(defs.keys()) != set(CANONICAL_FOOTNOTE_ORDER):
        raise ValueError(f"Expected footnote symbols {CANONICAL_FOOTNOTE_ORDER}, got {tuple(defs.keys())}")
    return defs


def resolve_footnotes(
    original_label: str,
    expected_flags: str,
    footnote_defs: dict[str, str],
) -> tuple[str, str]:
    """Extract footnote flags in canonical order and verify against specification."""
    found = [sym for sym in CANONICAL_FOOTNOTE_ORDER if sym in original_label]
    flags_str = "|".join(found)
    if flags_str != expected_flags:
        raise ValueError(
            f"Footnote flag mismatch on label {original_label!r}: parsed {flags_str!r} != {expected_flags!r}"
        )
    notes_str = " | ".join(footnote_defs[sym] for sym in found)
    return flags_str, notes_str


def read_numeric_cell(
    row_idx: int,
    col_letter: str,
    cached_cells: dict[tuple[int, int], object],
    formula_coords: set[tuple[int, int]],
) -> tuple[str, bool, bool, str]:
    """Read cached float/int cell verbatim, failing loudly on missing cached formulas."""
    col_idx = column_index_from_string(col_letter)
    coord = f"{col_letter}{row_idx}"
    is_formula = (row_idx, col_idx) in formula_coords
    val = cached_cells.get((row_idx, col_idx))

    if is_formula and val is None:
        raise ValueError(
            f"Formula cell {coord} has no cached result; refusing to guess fallback value."
        )
    if val is None or isinstance(val, bool) or not isinstance(val, (int, float)):
        raise ValueError(f"Expected numeric cached cell at {coord}, got {val!r}")
    if not math.isfinite(float(val)) or float(val) < 0.0:
        raise ValueError(f"Expected finite non-negative number at {coord}, got {val!r}")

    return str(val), is_formula, False, coord


def verify_workbook_anchors(
    cfg: ReleaseConfig,
    cached_cells: dict[tuple[int, int], object],
    formula_coords: set[tuple[int, int]],
) -> None:
    """Confirm workbook sheet headings, date columns, formula count, and notes match expected structure."""
    expected_anchors = (
        (8, 2, "A. Settlement Systems"),
        (9, 2, "Financial Market Infrastructures (FMIs)"),
        (17, 2, "B. Payment Systems"),
        (18, 2, "I Financial Market Infrastructures (FMIs)"),
        (22, 2, "II Retail"),
        (59, 2, "A. Other Payment Channels"),
        (66, 2, "B. ATMs"),
        (77, 2, "PART III - Payment Infrastructures (lakh)"),
        (81, 2, "Payment System Infrastructures"),
        (96, 2, "PART IV - Payment Modes and Channels (International)"),
        (117, 2, "PART V - Domestic Payment Frauds"),
    )
    for r_idx, c_idx, expected_text in expected_anchors:
        actual = cached_cells.get((r_idx, c_idx))
        if str(actual).strip() != expected_text.strip():
            raise ValueError(f"Workbook anchor mismatch at R{r_idx}C{c_idx}: {actual!r} != {expected_text!r}")

    notes_cell = str(cached_cells.get((cfg.notes_row, 2), ""))
    if "Data is provisional" not in notes_cell:
        raise ValueError(f"Expected provisional Note 1 at R{cfg.notes_row}C2, got {notes_cell!r}")

    part5_formulas = [rc for rc in formula_coords if rc[0] >= 117]
    if part5_formulas:
        raise ValueError(f"Unexpected formulas in Part V: {part5_formulas}")


def write_csv_crlf(path: Path, columns: list[str], rows: list[list[str]]) -> dict[str, object]:
    """Write UTF-8 CSV without BOM using Windows CRLF line endings."""
    with path.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle, lineterminator="\r\n", quoting=csv.QUOTE_MINIMAL)
        writer.writerow(columns)
        writer.writerows(rows)
    return {
        "path": str(path),
        "rows": len(rows),
        "cols": len(columns),
        "bytes": path.stat().st_size,
        "sha256": sha256_file(path),
    }


def extract_payment_or_channel_part(
    cfg: ReleaseConfig,
    part_label: str,
    items: tuple[tuple[int, str, str, str, str, str, bool, bool, str], ...],
    cached_cells: dict[tuple[int, int], object],
    formula_coords: set[tuple[int, int]],
    footnote_defs: dict[str, str],
) -> tuple[list[list[str]], set[tuple[int, int]]]:
    """Extract Part I (payment_systems) or Part II (channels) in source_row-major order."""
    rows_out: list[list[str]] = []
    consumed_formula_coords: set[tuple[int, int]] = set()

    for r_idx, section, subsection, item_code, item_name, expected_orig, is_sub, is_subset, exp_fn in items:
        raw_cell_label = cached_cells.get((r_idx, 2))
        if raw_cell_label != expected_orig:
            raise ValueError(
                f"{part_label} row {r_idx} label mismatch: {raw_cell_label!r} != {expected_orig!r}"
            )
        fn_flags, fn_notes = resolve_footnotes(expected_orig, exp_fn, footnote_defs)

        for p_type, p_label, p_date, fy, vol_col, val_col in cfg.part12_periods:
            vol_str, vol_f, vol_miss, vol_coord = read_numeric_cell(r_idx, vol_col, cached_cells, formula_coords)
            val_str, val_f, val_miss, val_coord = read_numeric_cell(r_idx, val_col, cached_cells, formula_coords)
            if vol_f:
                consumed_formula_coords.add((r_idx, column_index_from_string(vol_col)))
            if val_f:
                consumed_formula_coords.add((r_idx, column_index_from_string(val_col)))

            rows_out.append(
                [
                    cfg.report_release,
                    str(IS_PROVISIONAL),
                    p_type,
                    p_label,
                    p_date,
                    fy,
                    section,
                    subsection,
                    item_code,
                    item_name,
                    expected_orig,
                    str(is_sub),
                    str(is_subset),
                    fn_flags,
                    fn_notes,
                    vol_str,
                    val_str,
                    "lakh",
                    "INR crore",
                    part_label,
                    cfg.source_sheet,
                    str(r_idx),
                    vol_coord,
                    val_coord,
                    str(vol_f),
                    str(val_f),
                    str(vol_miss or val_miss),
                    SOURCE_NAME,
                    cfg.source_file,
                ]
            )

    return rows_out, consumed_formula_coords


def extract_infrastructure_part(
    cfg: ReleaseConfig,
    cached_cells: dict[tuple[int, int], object],
    formula_coords: set[tuple[int, int]],
    footnote_defs: dict[str, str],
) -> tuple[list[list[str]], set[tuple[int, int]]]:
    """Extract Part III infrastructure snapshots in source_row-major order."""
    rows_out: list[list[str]] = []
    consumed_formula_coords: set[tuple[int, int]] = set()

    for r_idx, item_code, item_name, expected_orig, is_sub, exp_fn in PART3_ITEMS:
        raw_cell_label = cached_cells.get((r_idx, 2))
        if raw_cell_label != expected_orig:
            raise ValueError(
                f"Part III row {r_idx} label mismatch: {raw_cell_label!r} != {expected_orig!r}"
            )
        fn_flags, fn_notes = resolve_footnotes(expected_orig, exp_fn, footnote_defs)

        for p_type, snap_label, snap_date, col_letter in cfg.part3_snapshots:
            cnt_str, is_f, miss_f, coord = read_numeric_cell(r_idx, col_letter, cached_cells, formula_coords)
            if is_f:
                consumed_formula_coords.add((r_idx, column_index_from_string(col_letter)))

            rows_out.append(
                [
                    cfg.report_release,
                    str(IS_PROVISIONAL),
                    p_type,
                    snap_label,
                    snap_date,
                    item_code,
                    item_name,
                    expected_orig,
                    str(is_sub),
                    fn_flags,
                    fn_notes,
                    cnt_str,
                    "lakh",
                    "Part III",
                    cfg.source_sheet,
                    str(r_idx),
                    coord,
                    str(is_f),
                    str(miss_f),
                    SOURCE_NAME,
                    cfg.source_file,
                ]
            )

    return rows_out, consumed_formula_coords


def extract_international_part(
    cfg: ReleaseConfig,
    cached_cells: dict[tuple[int, int], object],
    formula_coords: set[tuple[int, int]],
) -> tuple[list[list[str]], set[tuple[int, int]]]:
    """Extract Part IV international payments in source_row-major order."""
    rows_out: list[list[str]] = []
    consumed_formula_coords: set[tuple[int, int]] = set()

    for r_idx, item_code, item_name, expected_orig, is_sub in PART4_ITEMS:
        raw_cell_label = cached_cells.get((r_idx, 2))
        if raw_cell_label != expected_orig:
            raise ValueError(
                f"Part IV row {r_idx} label mismatch: {raw_cell_label!r} != {expected_orig!r}"
            )

        for report_month, fy, p_label, vol_col, val_col in cfg.part4_periods:
            vol_str, vol_f, vol_miss, vol_coord = read_numeric_cell(r_idx, vol_col, cached_cells, formula_coords)
            val_str, val_f, val_miss, val_coord = read_numeric_cell(r_idx, val_col, cached_cells, formula_coords)
            if vol_f:
                consumed_formula_coords.add((r_idx, column_index_from_string(vol_col)))
            if val_f:
                consumed_formula_coords.add((r_idx, column_index_from_string(val_col)))

            rows_out.append(
                [
                    cfg.report_release,
                    str(IS_PROVISIONAL),
                    report_month,
                    fy,
                    p_label,
                    item_code,
                    item_name,
                    expected_orig,
                    str(is_sub),
                    vol_str,
                    val_str,
                    "lakh",
                    "INR crore",
                    "Part IV",
                    cfg.source_sheet,
                    str(r_idx),
                    vol_coord,
                    val_coord,
                    str(vol_f),
                    str(val_f),
                    str(vol_miss or val_miss),
                    SOURCE_NAME,
                    cfg.source_file,
                ]
            )

    return rows_out, consumed_formula_coords


def extract_frauds_part(
    cfg: ReleaseConfig,
    cached_cells: dict[tuple[int, int], object],
    formula_coords: set[tuple[int, int]],
) -> list[list[str]]:
    """Extract Part V domestic payment frauds rows 119..part5_end_row."""
    rows_out: list[list[str]] = []
    seen_months: list[str] = []

    for r_idx in range(119, cfg.part5_end_row + 1):
        raw_month_obj = cached_cells.get((r_idx, 2))
        if raw_month_obj is None:
            raise ValueError(f"Missing Part V month label at row {r_idx}")
        raw_month_label = str(raw_month_obj).strip()

        corrected = raw_month_label
        for bad_word, good_word in MONTH_TYPO_MAP.items():
            if bad_word in corrected:
                corrected = corrected.replace(bad_word, good_word)
        was_corrected = corrected != raw_month_label

        dt = datetime.strptime(corrected, "%B %Y")
        report_month = dt.strftime("%Y-%m-%d")
        fiscal_year = compute_fiscal_year(report_month)

        if seen_months:
            prev_y, prev_m, _ = map(int, seen_months[-1].split("-"))
            cur_y, cur_m, _ = map(int, report_month.split("-"))
            if (cur_y * 12 + cur_m) - (prev_y * 12 + prev_m) != 1:
                raise ValueError(
                    f"Non-consecutive Part V month step at row {r_idx}: {seen_months[-1]} -> {report_month}"
                )
        seen_months.append(report_month)

        f_vol, _, _, _ = read_numeric_cell(r_idx, "C", cached_cells, formula_coords)
        f_val, _, _, _ = read_numeric_cell(r_idx, "D", cached_cells, formula_coords)
        one_in_x, _, _, _ = read_numeric_cell(r_idx, "E", cached_cells, formula_coords)

        fts_obj = cached_cells.get((r_idx, 6))
        if fts_obj is None:
            raise ValueError(f"Missing FTS cell at F{r_idx}")
        fts_raw = str(fts_obj).strip()
        if not FTS_PATTERN.fullmatch(fts_raw):
            raise ValueError(f"Unexpected FTS format at F{r_idx}: {fts_raw!r}")
        fts_num_text = re.sub(r"\s*bps$", "", fts_raw)
        # Preserve exact Phase 5 float serialization for fts_bps ('0.240 bps' -> '0.24').
        fts_bps = str(float(fts_num_text))

        rows_out.append(
            [
                cfg.report_release,
                str(IS_PROVISIONAL),
                report_month,
                fiscal_year,
                raw_month_label,
                corrected,
                str(was_corrected),
                f_vol,
                f_val,
                one_in_x,
                fts_raw,
                fts_bps,
                "lakh",
                "INR crore",
                "bps",
                "Part V",
                cfg.source_sheet,
                str(r_idx),
                SOURCE_NAME,
                cfg.source_file,
            ]
        )

    if len(rows_out) != cfg.expected_part5_rows:
        raise ValueError(
            f"Expected {cfg.expected_part5_rows} Part V rows for {cfg.key}, got {len(rows_out)}"
        )
    return rows_out


def prepare_rbi_release(
    release: str,
    input_path: Path | None = None,
    output_dir: Path = DEFAULT_OUTPUT_DIR,
    verify_raw_hash: bool = True,
    raw_dir: Path = DEFAULT_RAW_DIR,
    project_root: Path = DEFAULT_ROOT,
) -> dict[str, object]:
    """Process all 5 sections of one RBI PSI release into staging CSVs."""
    cfg = RELEASE_CONFIGS[release]
    xlsx_path = input_path if input_path is not None else (raw_dir / cfg.source_file)
    if not xlsx_path.exists():
        raise FileNotFoundError(f"Raw RBI workbook not found: {xlsx_path}")

    raw_sha256 = sha256_file(xlsx_path)
    if verify_raw_hash and raw_sha256 != cfg.expected_sha256:
        raise ValueError(
            f"Raw SHA-256 mismatch for {xlsx_path.name}: expected {cfg.expected_sha256}, got {raw_sha256}"
        )

    safe_out_dir = ensure_staging_dir(output_dir, project_root)
    safe_out_dir.mkdir(parents=True, exist_ok=True)

    _, cached_cells, formula_coords = load_workbook_cells(xlsx_path, cfg.source_sheet)
    verify_workbook_anchors(cfg, cached_cells, formula_coords)
    footnote_defs = parse_footnote_definitions(cached_cells.get((cfg.footnote_row, 2)))

    ps_rows, f1 = extract_payment_or_channel_part(
        cfg, "Part I", PART1_ITEMS, cached_cells, formula_coords, footnote_defs
    )
    ch_rows, f2 = extract_payment_or_channel_part(
        cfg, "Part II", PART2_ITEMS, cached_cells, formula_coords, footnote_defs
    )
    inf_rows, f3 = extract_infrastructure_part(cfg, cached_cells, formula_coords, footnote_defs)
    intl_rows, f4 = extract_international_part(cfg, cached_cells, formula_coords)
    fr_rows = extract_frauds_part(cfg, cached_cells, formula_coords)

    unconsumed = formula_coords - (f1 | f2 | f3 | f4)
    if unconsumed:
        coords_text = [f"{get_column_letter(c)}{r}" for r, c in sorted(unconsumed)]
        raise ValueError(f"Uncovered workbook formula cells detected: {coords_text}")

    outputs = [
        write_csv_crlf(safe_out_dir / f"{cfg.output_prefix}_payment_systems.csv", PART12_COLUMNS, ps_rows),
        write_csv_crlf(safe_out_dir / f"{cfg.output_prefix}_channels.csv", PART12_COLUMNS, ch_rows),
        write_csv_crlf(safe_out_dir / f"{cfg.output_prefix}_infrastructure.csv", PART3_COLUMNS, inf_rows),
        write_csv_crlf(safe_out_dir / f"{cfg.output_prefix}_international.csv", PART4_COLUMNS, intl_rows),
        write_csv_crlf(safe_out_dir / f"{cfg.output_prefix}_frauds.csv", PART5_COLUMNS, fr_rows),
    ]

    return {
        "release": cfg.key,
        "input_path": str(xlsx_path),
        "input_sha256": raw_sha256,
        "formula_cells": len(formula_coords),
        "outputs": outputs,
    }


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Reconstruct RBI PSI Parts I-V CSVs from raw Sep/Oct 2026 Excel workbooks into staging."
    )
    parser.add_argument(
        "--release",
        choices=("sep2026", "oct2026", "all"),
        required=True,
        help="RBI workbook release to prepare (sep2026, oct2026, or all)",
    )
    parser.add_argument(
        "--input",
        type=Path,
        default=None,
        help="Optional explicit raw .XLSX path (valid only with single release)",
    )
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=DEFAULT_OUTPUT_DIR,
        help="Staging output directory (refuses canonical data/processed/)",
    )
    parser.add_argument(
        "--skip-raw-hash-check",
        action="store_true",
        help="Skip verifying raw input SHA-256 against the Phase 4 baseline checksums",
    )
    args = parser.parse_args()

    if args.input is not None and args.release == "all":
        parser.error("--input can only be used with --release sep2026 or --release oct2026")

    releases = ("sep2026", "oct2026") if args.release == "all" else (args.release,)
    for rel in releases:
        res = prepare_rbi_release(
            release=rel,
            input_path=args.input.resolve() if args.input is not None else None,
            output_dir=args.output_dir.resolve(),
            verify_raw_hash=not args.skip_raw_hash_check,
        )
        print(f"Prepared RBI {rel} ({res['formula_cells']} formula cells verified):")
        for out in res["outputs"]:
            print(
                f"  - {out['path']} ({out['rows']}x{out['cols']}, {out['bytes']} bytes, sha256={out['sha256']})"
            )


if __name__ == "__main__":
    main()

