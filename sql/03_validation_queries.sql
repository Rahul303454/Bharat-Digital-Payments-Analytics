
PRAGMA integrity_check;

SELECT 'table' AS object_type, 'csv_monthly_payments' AS object_name, COUNT(*) AS row_count FROM csv_monthly_payments
UNION ALL SELECT 'table', 'rbi_psi_payment_systems', COUNT(*) FROM rbi_psi_payment_systems
UNION ALL SELECT 'table', 'rbi_psi_channels', COUNT(*) FROM rbi_psi_channels
UNION ALL SELECT 'table', 'rbi_psi_infrastructure', COUNT(*) FROM rbi_psi_infrastructure
UNION ALL SELECT 'table', 'rbi_psi_international', COUNT(*) FROM rbi_psi_international
UNION ALL SELECT 'table', 'rbi_psi_frauds', COUNT(*) FROM rbi_psi_frauds
UNION ALL SELECT 'table', 'npci_upi_monthly', COUNT(*) FROM npci_upi_monthly
UNION ALL SELECT 'view',  'v_rbi_latest_payment_systems', COUNT(*) FROM v_rbi_latest_payment_systems
UNION ALL SELECT 'view',  'v_rbi_latest_channels', COUNT(*) FROM v_rbi_latest_channels
UNION ALL SELECT 'view',  'v_rbi_latest_infrastructure', COUNT(*) FROM v_rbi_latest_infrastructure
UNION ALL SELECT 'view',  'v_rbi_latest_international', COUNT(*) FROM v_rbi_latest_international
UNION ALL SELECT 'view',  'v_rbi_latest_frauds', COUNT(*) FROM v_rbi_latest_frauds
UNION ALL SELECT 'view',  'v_monthly_payments_extended', COUNT(*) FROM v_monthly_payments_extended
UNION ALL SELECT 'view',  'v_upi_source_reconciliation', COUNT(*) FROM v_upi_source_reconciliation;

SELECT
    SUM(CASE WHEN volume_txns IS NULL THEN 1 ELSE 0 END) AS volume_txns_nulls,
    SUM(CASE WHEN value_inr IS NULL THEN 1 ELSE 0 END) AS value_inr_nulls,
    SUM(CASE WHEN value_paise IS NULL THEN 1 ELSE 0 END) AS value_paise_nulls,
    SUM(CASE WHEN is_derived_value = 1 THEN 1 ELSE 0 END) AS derived_rows
FROM csv_monthly_payments;

SELECT
    report_month, metric_code, volume_txns, volume_lakh,
    derived_volume_txns, derived_volume_lakh, is_derived_value, derivation_note
FROM v_monthly_payments_extended
WHERE report_month = '2023-09-01' AND metric_code = 'ppi_all';

SELECT
    item_code,
    item_name,
    MAX(CASE WHEN report_release = '2026-09' THEN value_crore END) AS sep_release_val_cr,
    MAX(CASE WHEN report_release = '2026-10' THEN value_crore END) AS oct_release_val_cr,
    ROUND(
        MAX(CASE WHEN report_release = '2026-10' THEN value_crore END) -
        MAX(CASE WHEN report_release = '2026-09' THEN value_crore END),
        6
    ) AS delta_crore
FROM rbi_psi_channels
WHERE period_label = 'September 2026'
GROUP BY item_code, item_name
HAVING ABS(delta_crore) > 0;

SELECT
    metric_code,
    COUNT(*) AS total_rows,
    MIN(report_month) AS min_month,
    MAX(report_month) AS max_month,
    MIN(has_rbi_equivalent) AS min_has_rbi,
    MAX(has_rbi_equivalent) AS max_has_rbi,
    MIN(is_alias_duplicate) AS min_alias,
    MAX(is_alias_duplicate) AS max_alias
FROM v_monthly_payments_extended
WHERE metric_code IN ('ecs_credit', 'ecs_debit', 'micro_atm_aeps_cash_withdrawals')
GROUP BY metric_code;

