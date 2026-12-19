
DROP VIEW IF EXISTS v_upi_source_reconciliation;
DROP VIEW IF EXISTS v_monthly_payments_extended;
DROP VIEW IF EXISTS v_rbi_latest_frauds;
DROP VIEW IF EXISTS v_rbi_latest_international;
DROP VIEW IF EXISTS v_rbi_latest_infrastructure;
DROP VIEW IF EXISTS v_rbi_latest_channels;
DROP VIEW IF EXISTS v_rbi_latest_payment_systems;

CREATE VIEW v_rbi_latest_payment_systems AS
SELECT *
FROM rbi_psi_payment_systems
WHERE is_latest_release = 1;

CREATE VIEW v_rbi_latest_channels AS
SELECT *
FROM rbi_psi_channels
WHERE is_latest_release = 1;

CREATE VIEW v_rbi_latest_infrastructure AS
SELECT *
FROM rbi_psi_infrastructure
WHERE is_latest_release = 1;

CREATE VIEW v_rbi_latest_international AS
SELECT *
FROM rbi_psi_international
WHERE is_latest_release = 1;

CREATE VIEW v_rbi_latest_frauds AS
SELECT *
FROM rbi_psi_frauds
WHERE is_latest_release = 1;

CREATE VIEW v_monthly_payments_extended AS
WITH metric_map (
    metric_code,
    source_part,
    rbi_item_code,
    category,
    instrument_name,
    is_subtotal,
    is_subset,
    is_alias_duplicate,
    has_rbi_equivalent
) AS (
    VALUES
        ('ccil_operated_systems_all',       'Part I',  'A.1',           'Settlement Systems',              'CCIL-operated systems (government securities, forex, rupee derivatives)', 1, 0, 0, 1),
        ('ccil_gsec_clearing',              'Part I',  'A.1.1',         'Settlement Systems',              'CCIL government securities clearing',                                     1, 0, 0, 1),
        ('ccil_gsec_outright',              'Part I',  'A.1.1.1',       'Settlement Systems',              'CCIL government securities, outright trades',                             0, 0, 0, 1),
        ('ccil_gsec_repo',                  'Part I',  'A.1.1.2',       'Settlement Systems',              'CCIL government securities, repo',                                        0, 0, 0, 1),
        ('ccil_gsec_triparty_repo',         'Part I',  'A.1.1.3',       'Settlement Systems',              'CCIL government securities, tri-party repo',                              0, 0, 0, 1),
        ('ccil_forex_clearing',             'Part I',  'A.1.2',         'Settlement Systems',              'CCIL foreign exchange clearing',                                          0, 0, 0, 1),
        ('ccil_rupee_derivatives',          'Part I',  'A.1.3',         'Settlement Systems',              'CCIL rupee derivatives',                                                  0, 0, 0, 1),
        ('rtgs_all',                        'Part I',  'B.1',           'Large-Value Payment Systems (FMI)', 'RTGS, all (large-value transfers)',                                     1, 0, 0, 1),
        ('rtgs_customer',                   'Part I',  'B.1.1',         'Large-Value Payment Systems (FMI)', 'RTGS, customer transactions',                                           0, 0, 0, 1),
        ('rtgs_interbank',                  'Part I',  'B.1.2',         'Large-Value Payment Systems (FMI)', 'RTGS, interbank transactions',                                          0, 0, 0, 1),
        ('retail_credit_transfers_all',     'Part I',  'B.2',           'Retail Credit Transfers',         'Retail credit transfers, all (AePS, APBS, ECS, IMPS, NACH, NEFT, UPI)',   1, 0, 0, 1),
        ('aeps_fund_transfers',             'Part I',  'B.2.1',         'Retail Credit Transfers',         'AePS fund transfers (Aadhaar-enabled)',                                   0, 0, 0, 1),
        ('apbs',                            'Part I',  'B.2.2',         'Retail Credit Transfers',         'APBS (Aadhaar payment bridge: subsidies and benefits)',                   0, 0, 0, 1),
        ('imps',                            'Part I',  'B.2.3',         'Retail Credit Transfers',         'IMPS (immediate payment service)',                                        0, 0, 0, 1),
        ('nach_credit',                     'Part I',  'B.2.4',         'Retail Credit Transfers',         'NACH credit (bulk payouts: salaries, dividends, pensions)',               0, 0, 0, 1),
        ('neft',                            'Part I',  'B.2.5',         'Retail Credit Transfers',         'NEFT',                                                                    0, 0, 0, 1),
        ('upi',                             'Part I',  'B.2.6',         'Retail Credit Transfers',         'UPI',                                                                     0, 0, 0, 1),
        ('upi_ussd',                        'Part I',  'B.2.6.1',       'Retail Credit Transfers',         'UPI over USSD (feature phones, no internet)',                             0, 1, 0, 1),
        ('debit_transfers_all',             'Part I',  'B.3',           'Debit Transfers & Direct Debits', 'Debit transfers and direct debits, all',                                  1, 0, 0, 1),
        ('bhim_aadhaar_pay',                'Part I',  'B.3.1',         'Debit Transfers & Direct Debits', 'BHIM Aadhaar Pay',                                                        0, 0, 0, 1),
        ('nach_debit',                      'Part I',  'B.3.2',         'Debit Transfers & Direct Debits', 'NACH debit (EMIs, SIPs, bills paid by mandate)',                          0, 0, 0, 1),
        ('netc_fastag',                     'Part I',  'B.3.3',         'Debit Transfers & Direct Debits', 'NETC (FASTag tolls, linked to a bank account)',                           0, 0, 0, 1),
        ('card_payments_all',               'Part I',  'B.4',           'Card Payments',                   'Card payments, all (excluding cash withdrawals)',                         1, 0, 0, 1),
        ('credit_card_all',                 'Part I',  'B.4.1',         'Card Payments',                   'Credit card payments',                                                    1, 0, 0, 1),
        ('credit_card_pos',                 'Part I',  'B.4.1.1',       'Card Payments',                   'Credit card payments at PoS terminals',                                   0, 0, 0, 1),
        ('credit_card_other',               'Part I',  'B.4.1.2',       'Card Payments',                   'Credit card payments, other (online and elsewhere)',                      0, 0, 0, 1),
        ('debit_card_all',                  'Part I',  'B.4.2',         'Card Payments',                   'Debit card payments',                                                     1, 0, 0, 1),
        ('debit_card_pos',                  'Part I',  'B.4.2.1',       'Card Payments',                   'Debit card payments at PoS terminals',                                    0, 0, 0, 1),
        ('debit_card_other',                'Part I',  'B.4.2.2',       'Card Payments',                   'Debit card payments, other (online and elsewhere)',                       0, 0, 0, 1),
        ('ppi_all',                         'Part I',  'B.5',           'Prepaid Payment Instruments',     'Prepaid payment instruments (wallets and prepaid cards), all',            1, 0, 0, 1),
        ('ppi_wallets',                     'Part I',  'B.5.1',         'Prepaid Payment Instruments',     'PPI wallets',                                                             0, 0, 0, 1),
        ('ppi_cards_all',                   'Part I',  'B.5.2',         'Prepaid Payment Instruments',     'PPI cards',                                                               1, 0, 0, 1),
        ('ppi_cards_pos',                   'Part I',  'B.5.2.1',       'Prepaid Payment Instruments',     'PPI cards at PoS terminals',                                              0, 0, 0, 1),
        ('ppi_cards_other',                 'Part I',  'B.5.2.2',       'Prepaid Payment Instruments',     'PPI cards, other',                                                        0, 0, 0, 1),
        ('paper_instruments_all',           'Part I',  'B.6',           'Paper-Based Instruments',         'Paper instruments (cheques and drafts), all',                             1, 0, 0, 1),
        ('cts_cheques',                     'Part I',  'B.6.1',         'Paper-Based Instruments',         'Cheque Truncation System (CTS, NPCI-managed)',                            0, 0, 0, 1),
        ('paper_other',                     'Part I',  'B.6.2',         'Paper-Based Instruments',         'Paper instruments, other',                                                0, 0, 0, 1),
        ('total_digital_payments',          'Part I',  'TOTAL_DIGITAL', 'Aggregate Payment Totals',        'Total digital payments (everything but paper)',                           1, 0, 0, 1),
        ('total_payments',                  'Part I',  'TOTAL_PAYMENTS','Aggregate Payment Totals',        'Total payments (RTGS and retail)',                                        1, 0, 0, 1),
        ('total_retail_payments',           'Part I',  'TOTAL_RETAIL',  'Aggregate Payment Totals',        'Total retail payments (credit transfers, debits, cards, PPIs, paper)',    1, 0, 0, 1),
        ('mobile_payments_all',             'Part II', '1',             'Payment Channels',                'Mobile payments (mobile app based)',                                      1, 0, 0, 1),
        ('mobile_payments_intra_bank',      'Part II', '1.1',           'Payment Channels',                'Mobile payments, within the same bank',                                   0, 0, 0, 1),
        ('mobile_payments_inter_bank',      'Part II', '1.2',           'Payment Channels',                'Mobile payments, between banks',                                          0, 0, 0, 1),
        ('internet_payments_all',           'Part II', '2',             'Payment Channels',                'Internet payments (net banking, browser based)',                          1, 0, 0, 1),
        ('internet_payments_intra_bank',    'Part II', '2.1',           'Payment Channels',                'Internet payments, within the same bank',                                 0, 0, 0, 1),
        ('internet_payments_inter_bank',    'Part II', '2.2',           'Payment Channels',                'Internet payments, between banks',                                        0, 0, 0, 1),
        ('atm_cash_withdrawals_all',        'Part II', '3',             'Cash Withdrawals',                'Cash withdrawals at ATMs, all',                                           1, 0, 0, 1),
        ('atm_cash_credit_card',            'Part II', '3.1',           'Cash Withdrawals',                'Cash withdrawals at ATMs, using credit cards',                            0, 0, 0, 1),
        ('atm_cash_debit_card',             'Part II', '3.2',           'Cash Withdrawals',                'Cash withdrawals at ATMs, using debit cards',                             0, 0, 0, 1),
        ('atm_cash_prepaid_card',           'Part II', '3.3',           'Cash Withdrawals',                'Cash withdrawals at ATMs, using prepaid cards',                           0, 0, 0, 1),
        ('pos_cash_withdrawals_all',        'Part II', '4',             'Cash Withdrawals',                'Cash withdrawals at PoS terminals, all',                                  1, 0, 0, 1),
        ('pos_cash_debit_card',             'Part II', '4.1',           'Cash Withdrawals',                'Cash withdrawals at PoS terminals, using debit cards',                    0, 0, 0, 1),
        ('pos_cash_prepaid_card',           'Part II', '4.2',           'Cash Withdrawals',                'Cash withdrawals at PoS terminals, using prepaid cards',                  0, 0, 0, 1),
        ('micro_atm_cash_withdrawals',      'Part II', '5',             'Cash Withdrawals',                'Cash withdrawals at micro ATMs (banking correspondents)',                 1, 0, 0, 1),
        ('micro_atm_aeps_cash_withdrawals', 'Part II', '5.1',           'Cash Withdrawals',                'Cash withdrawals at micro ATMs, using AePS',                              0, 0, 1, 1),
        ('ecs_credit',                      NULL,      NULL,            'Retail Credit Transfers',         'ECS credit',                                                              0, 0, 0, 0),
        ('ecs_debit',                       NULL,      NULL,            'Debit Transfers & Direct Debits', 'ECS debit',                                                               0, 0, 0, 0)
)
SELECT
    c.report_month                                          AS report_month,
    c.fiscal_year                                           AS fiscal_year,
    c.metric_code                                           AS metric_code,
    m.category                                              AS category,
    m.instrument_name                                       AS instrument_name,
    'CSV'                                                   AS source_part,
    m.rbi_item_code                                         AS rbi_item_code,
    m.has_rbi_equivalent                                    AS has_rbi_equivalent,
    m.is_subtotal                                           AS is_subtotal,
    c.is_subset                                             AS is_subset,
    c.is_alias_duplicate                                    AS is_alias_duplicate,
    c.volume_lakh                                           AS volume_lakh,
    c.volume_lakh_exact                                     AS volume_lakh_exact,
    c.value_crore                                           AS value_crore,
    c.value_crore_exact                                     AS value_crore_exact,
    c.volume_txns                                           AS volume_txns,
    c.value_paise                                           AS value_paise,
    c.derived_volume_txns                                   AS derived_volume_txns,
    CASE
        WHEN c.derived_volume_txns IS NOT NULL
        THEN CAST(c.derived_volume_txns AS REAL) / 100000.0
        ELSE NULL
    END                                                     AS derived_volume_lakh,
    c.is_derived_value                                      AS is_derived_value,
    c.derivation_note                                       AS derivation_note,
    c.source_name                                           AS source_name,
    c.source_file                                           AS source_file,
    NULL                                                    AS report_release,
    0                                                       AS is_provisional
FROM csv_monthly_payments AS c
JOIN metric_map AS m
    ON c.metric_code = m.metric_code

UNION ALL

SELECT
    ps.period_date                                          AS report_month,
    ps.fiscal_year                                          AS fiscal_year,
    m.metric_code                                           AS metric_code,
    m.category                                              AS category,
    m.instrument_name                                       AS instrument_name,
    ps.source_part                                          AS source_part,
    ps.item_code                                            AS rbi_item_code,
    m.has_rbi_equivalent                                    AS has_rbi_equivalent,
    m.is_subtotal                                           AS is_subtotal,
    ps.is_subset                                            AS is_subset,
    m.is_alias_duplicate                                    AS is_alias_duplicate,
    ps.volume_lakh                                          AS volume_lakh,
    ps.volume_lakh_exact                                    AS volume_lakh_exact,
    ps.value_crore                                          AS value_crore,
    ps.value_crore_exact                                    AS value_crore_exact,
    NULL                                                    AS volume_txns,
    NULL                                                    AS value_paise,
    NULL                                                    AS derived_volume_txns,
    NULL                                                    AS derived_volume_lakh,
    0                                                       AS is_derived_value,
    NULL                                                    AS derivation_note,
    ps.source_name                                          AS source_name,
    ps.source_file                                          AS source_file,
    ps.report_release                                       AS report_release,
    ps.is_provisional                                       AS is_provisional
FROM rbi_psi_payment_systems AS ps
JOIN metric_map AS m
    ON m.source_part = ps.source_part
   AND m.rbi_item_code = ps.item_code
WHERE ps.period_type = 'monthly'
  AND (
      (ps.report_release = '2026-09' AND ps.period_date = '2026-08-01')
      OR
      (ps.report_release = '2026-10' AND ps.period_date IN ('2026-09-01', '2026-10-01'))
  )

UNION ALL

SELECT
    ch.period_date                                          AS report_month,
    ch.fiscal_year                                          AS fiscal_year,
    m.metric_code                                           AS metric_code,
    m.category                                              AS category,
    m.instrument_name                                       AS instrument_name,
    ch.source_part                                          AS source_part,
    ch.item_code                                            AS rbi_item_code,
    m.has_rbi_equivalent                                    AS has_rbi_equivalent,
    m.is_subtotal                                           AS is_subtotal,
    ch.is_subset                                            AS is_subset,
    m.is_alias_duplicate                                    AS is_alias_duplicate,
    ch.volume_lakh                                          AS volume_lakh,
    ch.volume_lakh_exact                                    AS volume_lakh_exact,
    ch.value_crore                                          AS value_crore,
    ch.value_crore_exact                                    AS value_crore_exact,
    NULL                                                    AS volume_txns,
    NULL                                                    AS value_paise,
    NULL                                                    AS derived_volume_txns,
    NULL                                                    AS derived_volume_lakh,
    0                                                       AS is_derived_value,
    NULL                                                    AS derivation_note,
    ch.source_name                                          AS source_name,
    ch.source_file                                          AS source_file,
    ch.report_release                                       AS report_release,
    ch.is_provisional                                       AS is_provisional
FROM rbi_psi_channels AS ch
JOIN metric_map AS m
    ON m.source_part = ch.source_part
   AND m.rbi_item_code = ch.item_code
WHERE ch.period_type = 'monthly'
  AND (
      (ch.report_release = '2026-09' AND ch.period_date = '2026-08-01')
      OR
      (ch.report_release = '2026-10' AND ch.period_date IN ('2026-09-01', '2026-10-01'))
  );

CREATE VIEW v_upi_source_reconciliation AS
SELECT
    n.report_month                                          AS report_month,
    n.fiscal_year                                           AS fiscal_year,
    n.original_month_label                                  AS original_month_label,
    n.live_banks_count                                      AS live_banks_count,
    n.volume_mn                                             AS npci_volume_mn,
    n.volume_mn_exact                                       AS npci_volume_mn_exact,
    n.volume_lakh                                           AS npci_volume_lakh,
    n.volume_lakh_exact                                     AS npci_volume_lakh_exact,
    c.volume_lakh                                           AS csv_volume_lakh,
    c.volume_lakh_exact                                     AS csv_volume_lakh_exact,
    r.volume_lakh                                           AS rbi_volume_lakh,
    r.volume_lakh_exact                                     AS rbi_volume_lakh_exact,
    n.value_crore                                           AS npci_value_crore,
    n.value_crore_exact                                     AS npci_value_crore_exact,
    c.value_crore                                           AS csv_value_crore,
    c.value_crore_exact                                     AS csv_value_crore_exact,
    r.value_crore                                           AS rbi_value_crore,
    r.value_crore_exact                                     AS rbi_value_crore_exact,
    ROUND(n.volume_lakh - c.volume_lakh, 6)                 AS npci_minus_csv_vol_lakh,
    ROUND(n.value_crore - c.value_crore, 6)                 AS npci_minus_csv_val_crore,
    ROUND(n.volume_lakh - r.volume_lakh, 6)                 AS npci_minus_rbi_vol_lakh,
    ROUND(n.value_crore - r.value_crore, 6)                 AS npci_minus_rbi_val_crore,
    r.report_release                                        AS rbi_report_release,
    n.value_unit                                            AS npci_value_unit,
    n.value_currency_assumed                                AS value_currency_assumed,
    n.value_unit_note                                       AS value_unit_note
FROM npci_upi_monthly AS n
LEFT JOIN csv_monthly_payments AS c
    ON c.report_month = n.report_month
   AND c.metric_code = 'upi'
LEFT JOIN v_rbi_latest_payment_systems AS r
    ON r.period_date = n.report_month
   AND r.period_type = 'monthly'
   AND r.item_code = 'B.2.6'
ORDER BY n.report_month;

