
PRAGMA encoding = 'UTF-8';
PRAGMA foreign_keys = ON;

DROP VIEW IF EXISTS v_upi_source_reconciliation;
DROP VIEW IF EXISTS v_monthly_payments_extended;
DROP VIEW IF EXISTS v_rbi_latest_frauds;
DROP VIEW IF EXISTS v_rbi_latest_international;
DROP VIEW IF EXISTS v_rbi_latest_infrastructure;
DROP VIEW IF EXISTS v_rbi_latest_channels;
DROP VIEW IF EXISTS v_rbi_latest_payment_systems;

DROP TABLE IF EXISTS npci_upi_monthly;
DROP TABLE IF EXISTS rbi_psi_frauds;
DROP TABLE IF EXISTS rbi_psi_international;
DROP TABLE IF EXISTS rbi_psi_infrastructure;
DROP TABLE IF EXISTS rbi_psi_channels;
DROP TABLE IF EXISTS rbi_psi_payment_systems;
DROP TABLE IF EXISTS csv_monthly_payments;

CREATE TABLE csv_monthly_payments (
    report_month            TEXT    NOT NULL,
    fiscal_year             TEXT    NOT NULL,
    metric_code             TEXT    NOT NULL,
    category                TEXT    NOT NULL,
    instrument_name         TEXT    NOT NULL,
    original_column_base    TEXT    NOT NULL,
    original_volume_column  TEXT    NOT NULL,
    original_value_column   TEXT    NOT NULL,
    original_volume_unit    TEXT    NOT NULL,
    original_value_unit     TEXT    NOT NULL,
    is_subtotal             INTEGER NOT NULL CHECK (is_subtotal IN (0, 1)),
    is_subset               INTEGER NOT NULL CHECK (is_subset IN (0, 1)),
    is_alias_duplicate      INTEGER NOT NULL CHECK (is_alias_duplicate IN (0, 1)),
    volume_txns             INTEGER NULL CHECK (volume_txns IS NULL OR volume_txns >= 0),
    value_inr               REAL    NULL CHECK (value_inr IS NULL OR value_inr >= 0.0),
    value_inr_exact         TEXT    NULL,
    value_paise             INTEGER NULL CHECK (value_paise IS NULL OR value_paise >= 0),
    volume_lakh             REAL    NULL CHECK (volume_lakh IS NULL OR volume_lakh >= 0.0),
    volume_lakh_exact       TEXT    NULL,
    value_crore             REAL    NULL CHECK (value_crore IS NULL OR value_crore >= 0.0),
    value_crore_exact       TEXT    NULL,
    derived_volume_txns     INTEGER NULL CHECK (derived_volume_txns IS NULL OR derived_volume_txns >= 0),
    is_derived_value        INTEGER NOT NULL CHECK (is_derived_value IN (0, 1)),
    derivation_note         TEXT    NULL,
    source_name             TEXT    NOT NULL,
    source_file             TEXT    NOT NULL,
    PRIMARY KEY (report_month, metric_code)
);

CREATE INDEX idx_csv_metric_month ON csv_monthly_payments (metric_code, report_month);
CREATE INDEX idx_csv_fy ON csv_monthly_payments (fiscal_year);

CREATE TABLE rbi_psi_payment_systems (
    report_release          TEXT    NOT NULL CHECK (report_release IN ('2026-09', '2026-10')),
    is_latest_release       INTEGER NOT NULL CHECK (is_latest_release IN (0, 1)),
    is_provisional          INTEGER NOT NULL CHECK (is_provisional IN (0, 1)),
    period_type             TEXT    NOT NULL CHECK (period_type IN ('fiscal_year', 'monthly')),
    period_label            TEXT    NOT NULL,
    period_date             TEXT    NULL,
    fiscal_year             TEXT    NOT NULL,
    section                 TEXT    NOT NULL,
    subsection              TEXT    NOT NULL,
    item_code               TEXT    NOT NULL,
    item_name               TEXT    NOT NULL,
    original_label          TEXT    NOT NULL,
    is_subtotal             INTEGER NOT NULL CHECK (is_subtotal IN (0, 1)),
    is_subset               INTEGER NOT NULL CHECK (is_subset IN (0, 1)),
    footnote_flags          TEXT    NULL,
    footnote_notes          TEXT    NULL,
    volume_lakh             REAL    NOT NULL CHECK (volume_lakh >= 0.0),
    volume_lakh_exact       TEXT    NOT NULL,
    value_crore             REAL    NOT NULL CHECK (value_crore >= 0.0),
    value_crore_exact       TEXT    NOT NULL,
    volume_unit             TEXT    NOT NULL,
    value_unit              TEXT    NOT NULL,
    source_part             TEXT    NOT NULL,
    source_sheet            TEXT    NOT NULL,
    source_row              INTEGER NOT NULL CHECK (source_row > 0),
    source_volume_cell      TEXT    NOT NULL,
    source_value_cell       TEXT    NOT NULL,
    volume_is_formula       INTEGER NOT NULL CHECK (volume_is_formula IN (0, 1)),
    value_is_formula        INTEGER NOT NULL CHECK (value_is_formula IN (0, 1)),
    missing_cached_formula  INTEGER NOT NULL CHECK (missing_cached_formula IN (0, 1)),
    source_name             TEXT    NOT NULL,
    source_file             TEXT    NOT NULL,
    PRIMARY KEY (report_release, period_label, item_code)
);

CREATE INDEX idx_rbi_ps_latest ON rbi_psi_payment_systems (is_latest_release, period_type, period_date);
CREATE INDEX idx_rbi_ps_item ON rbi_psi_payment_systems (item_code, period_label);

CREATE TABLE rbi_psi_channels (
    report_release          TEXT    NOT NULL CHECK (report_release IN ('2026-09', '2026-10')),
    is_latest_release       INTEGER NOT NULL CHECK (is_latest_release IN (0, 1)),
    is_provisional          INTEGER NOT NULL CHECK (is_provisional IN (0, 1)),
    period_type             TEXT    NOT NULL CHECK (period_type IN ('fiscal_year', 'monthly')),
    period_label            TEXT    NOT NULL,
    period_date             TEXT    NULL,
    fiscal_year             TEXT    NOT NULL,
    section                 TEXT    NOT NULL,
    subsection              TEXT    NULL,
    item_code               TEXT    NOT NULL,
    item_name               TEXT    NOT NULL,
    original_label          TEXT    NOT NULL,
    is_subtotal             INTEGER NOT NULL CHECK (is_subtotal IN (0, 1)),
    is_subset               INTEGER NOT NULL CHECK (is_subset IN (0, 1)),
    footnote_flags          TEXT    NULL,
    footnote_notes          TEXT    NULL,
    volume_lakh             REAL    NOT NULL CHECK (volume_lakh >= 0.0),
    volume_lakh_exact       TEXT    NOT NULL,
    value_crore             REAL    NOT NULL CHECK (value_crore >= 0.0),
    value_crore_exact       TEXT    NOT NULL,
    volume_unit             TEXT    NOT NULL,
    value_unit              TEXT    NOT NULL,
    source_part             TEXT    NOT NULL,
    source_sheet            TEXT    NOT NULL,
    source_row              INTEGER NOT NULL CHECK (source_row > 0),
    source_volume_cell      TEXT    NOT NULL,
    source_value_cell       TEXT    NOT NULL,
    volume_is_formula       INTEGER NOT NULL CHECK (volume_is_formula IN (0, 1)),
    value_is_formula        INTEGER NOT NULL CHECK (value_is_formula IN (0, 1)),
    missing_cached_formula  INTEGER NOT NULL CHECK (missing_cached_formula IN (0, 1)),
    source_name             TEXT    NOT NULL,
    source_file             TEXT    NOT NULL,
    PRIMARY KEY (report_release, period_label, item_code)
);

CREATE INDEX idx_rbi_ch_latest ON rbi_psi_channels (is_latest_release, period_type, period_date);
CREATE INDEX idx_rbi_ch_item ON rbi_psi_channels (item_code, period_label);

CREATE TABLE rbi_psi_infrastructure (
    report_release          TEXT    NOT NULL CHECK (report_release IN ('2026-09', '2026-10')),
    is_latest_release       INTEGER NOT NULL CHECK (is_latest_release IN (0, 1)),
    is_provisional          INTEGER NOT NULL CHECK (is_provisional IN (0, 1)),
    period_type             TEXT    NOT NULL CHECK (period_type IN ('as_on_date', 'monthly')),
    snapshot_label          TEXT    NOT NULL,
    snapshot_date           TEXT    NOT NULL,
    item_code               TEXT    NOT NULL,
    item_name               TEXT    NOT NULL,
    original_label          TEXT    NOT NULL,
    is_subtotal             INTEGER NOT NULL CHECK (is_subtotal IN (0, 1)),
    footnote_flags          TEXT    NULL,
    footnote_notes          TEXT    NULL,
    infra_count_lakh        REAL    NOT NULL CHECK (infra_count_lakh >= 0.0),
    infra_count_lakh_exact  TEXT    NOT NULL,
    unit                    TEXT    NOT NULL,
    source_part             TEXT    NOT NULL,
    source_sheet            TEXT    NOT NULL,
    source_row              INTEGER NOT NULL CHECK (source_row > 0),
    source_cell             TEXT    NOT NULL,
    is_formula              INTEGER NOT NULL CHECK (is_formula IN (0, 1)),
    missing_cached_formula  INTEGER NOT NULL CHECK (missing_cached_formula IN (0, 1)),
    source_name             TEXT    NOT NULL,
    source_file             TEXT    NOT NULL,
    PRIMARY KEY (report_release, snapshot_label, item_code)
);

CREATE INDEX idx_rbi_inf_latest ON rbi_psi_infrastructure (is_latest_release, snapshot_date);
CREATE INDEX idx_rbi_inf_item ON rbi_psi_infrastructure (item_code, snapshot_date);

CREATE TABLE rbi_psi_international (
    report_release          TEXT    NOT NULL CHECK (report_release IN ('2026-09', '2026-10')),
    is_latest_release       INTEGER NOT NULL CHECK (is_latest_release IN (0, 1)),
    is_provisional          INTEGER NOT NULL CHECK (is_provisional IN (0, 1)),
    report_month            TEXT    NOT NULL,
    fiscal_year             TEXT    NOT NULL,
    period_label            TEXT    NOT NULL,
    item_code               TEXT    NOT NULL,
    item_name               TEXT    NOT NULL,
    original_label          TEXT    NOT NULL,
    is_subtotal             INTEGER NOT NULL CHECK (is_subtotal IN (0, 1)),
    volume_lakh             REAL    NOT NULL CHECK (volume_lakh >= 0.0),
    volume_lakh_exact       TEXT    NOT NULL,
    value_crore             REAL    NOT NULL CHECK (value_crore >= 0.0),
    value_crore_exact       TEXT    NOT NULL,
    volume_unit             TEXT    NOT NULL,
    value_unit              TEXT    NOT NULL,
    source_part             TEXT    NOT NULL,
    source_sheet            TEXT    NOT NULL,
    source_row              INTEGER NOT NULL CHECK (source_row > 0),
    source_volume_cell      TEXT    NOT NULL,
    source_value_cell       TEXT    NOT NULL,
    volume_is_formula       INTEGER NOT NULL CHECK (volume_is_formula IN (0, 1)),
    value_is_formula        INTEGER NOT NULL CHECK (value_is_formula IN (0, 1)),
    missing_cached_formula  INTEGER NOT NULL CHECK (missing_cached_formula IN (0, 1)),
    source_name             TEXT    NOT NULL,
    source_file             TEXT    NOT NULL,
    PRIMARY KEY (report_release, report_month, item_code)
);

CREATE INDEX idx_rbi_intl_latest ON rbi_psi_international (is_latest_release, report_month);

CREATE TABLE rbi_psi_frauds (
    report_release          TEXT    NOT NULL CHECK (report_release IN ('2026-09', '2026-10')),
    is_latest_release       INTEGER NOT NULL CHECK (is_latest_release IN (0, 1)),
    is_provisional          INTEGER NOT NULL CHECK (is_provisional IN (0, 1)),
    report_month            TEXT    NOT NULL,
    fiscal_year             TEXT    NOT NULL,
    raw_month_label         TEXT    NOT NULL,
    month_label_corrected   TEXT    NOT NULL,
    label_was_corrected     INTEGER NOT NULL CHECK (label_was_corrected IN (0, 1)),
    fraud_volume_lakh       REAL    NOT NULL CHECK (fraud_volume_lakh >= 0.0),
    fraud_volume_lakh_exact TEXT    NOT NULL,
    fraud_value_crore       REAL    NOT NULL CHECK (fraud_value_crore >= 0.0),
    fraud_value_crore_exact TEXT    NOT NULL,
    one_in_x_fraudulent     REAL    NOT NULL CHECK (one_in_x_fraudulent > 0.0),
    one_in_x_exact          TEXT    NOT NULL,
    fts_raw                 TEXT    NOT NULL,
    fts_bps                 REAL    NOT NULL CHECK (fts_bps >= 0.0),
    fts_bps_exact           TEXT    NOT NULL,
    volume_unit             TEXT    NOT NULL,
    value_unit              TEXT    NOT NULL,
    fts_unit                TEXT    NOT NULL,
    source_part             TEXT    NOT NULL,
    source_sheet            TEXT    NOT NULL,
    source_row              INTEGER NOT NULL CHECK (source_row > 0),
    source_name             TEXT    NOT NULL,
    source_file             TEXT    NOT NULL,
    PRIMARY KEY (report_release, report_month)
);

CREATE INDEX idx_rbi_fr_latest ON rbi_psi_frauds (is_latest_release, report_month);

CREATE TABLE npci_upi_monthly (
    report_month                TEXT    NOT NULL PRIMARY KEY,
    fiscal_year                 TEXT    NOT NULL,
    original_month_label        TEXT    NOT NULL,
    live_banks_count            INTEGER NOT NULL CHECK (live_banks_count > 0),
    volume_mn                   REAL    NOT NULL CHECK (volume_mn >= 0.0),
    volume_mn_exact             TEXT    NOT NULL,
    volume_lakh                 REAL    NOT NULL CHECK (volume_lakh >= 0.0),
    volume_lakh_exact           TEXT    NOT NULL,
    value_crore                 REAL    NOT NULL CHECK (value_crore >= 0.0),
    value_crore_exact           TEXT    NOT NULL,
    banks_unit                  TEXT    NOT NULL,
    volume_unit                 TEXT    NOT NULL,
    value_unit                  TEXT    NOT NULL,
    value_currency_assumed      INTEGER NOT NULL CHECK (value_currency_assumed = 1),
    value_unit_note             TEXT    NOT NULL,
    raw_banks_text              TEXT    NOT NULL,
    raw_volume_text             TEXT    NOT NULL,
    raw_value_text              TEXT    NOT NULL,
    had_trailing_whitespace     INTEGER NOT NULL CHECK (had_trailing_whitespace IN (0, 1)),
    trailing_whitespace_fields  TEXT    NULL,
    original_month_header       TEXT    NOT NULL,
    original_banks_header       TEXT    NOT NULL,
    original_volume_header      TEXT    NOT NULL,
    original_value_header       TEXT    NOT NULL,
    source_sheet                TEXT    NOT NULL,
    source_row                  INTEGER NOT NULL CHECK (source_row > 0),
    source_name                 TEXT    NOT NULL,
    source_file                 TEXT    NOT NULL
);

