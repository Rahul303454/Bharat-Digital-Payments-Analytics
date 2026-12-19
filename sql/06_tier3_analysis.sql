
WITH fy_paise AS (
    SELECT
        fiscal_year,
        metric_code,
        COUNT(*) AS months_covered,
        SUM(CASE WHEN value_paise IS NULL THEN 1 ELSE 0 END) AS null_paise_rows,
        SUM(value_paise) AS sum_paise_int,
        typeof(SUM(value_paise)) AS sql_sum_type,
        SUM(value_crore) AS sum_crore_real
    FROM csv_monthly_payments
    WHERE metric_code IN ('total_payments', 'total_digital_payments', 'total_retail_payments', 'upi', 'paper_instruments_all')
    GROUP BY fiscal_year, metric_code
),
fy_with_lag AS (
    SELECT
        *,
        LAG(months_covered) OVER (PARTITION BY metric_code ORDER BY fiscal_year) AS prev_months,
        LAG(sum_paise_int)  OVER (PARTITION BY metric_code ORDER BY fiscal_year) AS prev_paise_int
    FROM fy_paise
)
SELECT
    fiscal_year,
    months_covered,
    metric_code,
    null_paise_rows,
    sql_sum_type,
    sum_paise_int,
    PRINTF('%d.%02d', sum_paise_int / 100, sum_paise_int % 100) AS exact_sum_inr,
    PRINTF('%d.%09d', sum_paise_int / 1000000000, sum_paise_int % 1000000000) AS exact_sum_crore,
    PRINTF('%.9f', sum_crore_real) AS real_sum_crore_9dp,
    PRINTF('%.9f', (CAST(sum_paise_int AS REAL) / 1000000000.0) - sum_crore_real) AS float_drift_crore,
    CASE
        WHEN months_covered = 12 AND prev_months = 12
        THEN (CASE WHEN sum_paise_int - prev_paise_int < 0 THEN '-' ELSE '+' END)
             || PRINTF('%d.%09d', ABS(sum_paise_int - prev_paise_int) / 1000000000, ABS(sum_paise_int - prev_paise_int) % 1000000000)
        ELSE NULL
    END AS exact_full_fy_yoy_delta_crore,
    CASE
        WHEN months_covered = 12 AND prev_months = 12
        THEN ROUND(((CAST(sum_paise_int - prev_paise_int AS REAL)) / NULLIF(CAST(prev_paise_int AS REAL), 0.0)) * 100.0, 4)
        ELSE NULL
    END AS full_fy_yoy_val_pct,
    CASE
        WHEN months_covered = 12 THEN 'Complete FY (12m CSV)'
        ELSE 'Partial CSV Window (' || months_covered || 'm)'
    END AS period_completeness_note
FROM fy_with_lag
ORDER BY
    CASE metric_code
        WHEN 'total_payments'         THEN 1
        WHEN 'total_digital_payments' THEN 2
        WHEN 'total_retail_payments'  THEN 3
        WHEN 'upi'                    THEN 4
        WHEN 'paper_instruments_all'  THEN 5
    END,
    fiscal_year;


WITH intl_totals AS (
    SELECT
        report_month,
        volume_lakh AS total_vol_lakh,
        value_crore AS total_val_crore
    FROM v_rbi_latest_international
    WHERE item_code = 'TOTAL_INTERNATIONAL'
)
SELECT
    i.report_month,
    i.period_label,
    i.item_code,
    i.item_name,
    i.is_subtotal,
    ROUND(i.volume_lakh, 4) AS volume_lakh,
    i.volume_lakh_exact,
    ROUND(i.value_crore, 2) AS value_crore,
    i.value_crore_exact,
    ROUND((i.volume_lakh / NULLIF(t.total_vol_lakh, 0)) * 100.0, 2) AS pct_of_intl_vol,
    ROUND((i.value_crore / NULLIF(t.total_val_crore, 0)) * 100.0, 2) AS pct_of_intl_val,
    ROUND((i.value_crore * 100.0) / NULLIF(i.volume_lakh, 0), 2) AS avg_ticket_size_inr,
    i.report_release,
    i.is_provisional
FROM v_rbi_latest_international AS i
JOIN intl_totals AS t
  ON i.report_month = t.report_month
ORDER BY i.report_month,
    CASE i.item_code
        WHEN '1'     THEN 1  WHEN '1.1' THEN 2  WHEN '1.1.1' THEN 3  WHEN '1.1.2' THEN 4
        WHEN '1.2'   THEN 5  WHEN '1.2.1' THEN 6 WHEN '1.2.2' THEN 7
        WHEN '2'     THEN 8  WHEN '2.1' THEN 9  WHEN '2.2' THEN 10
        WHEN '3'     THEN 11 WHEN '3.1' THEN 12 WHEN '3.2' THEN 13 WHEN '3.3' THEN 14
        WHEN 'TOTAL_INTERNATIONAL' THEN 15
    END;


WITH infra_m AS (
    SELECT
        snapshot_date,
        snapshot_label,
        MAX(CASE WHEN item_code = '3' THEN infra_count_lakh END) AS atm_crm_stock_lakh,
        MAX(CASE WHEN item_code = '5' THEN infra_count_lakh END) AS pos_terminal_stock_lakh,
        MAX(CASE WHEN item_code = '7' THEN infra_count_lakh END) AS upi_qr_stock_lakh,
        MAX(report_release) AS infra_release
    FROM v_rbi_latest_infrastructure
    WHERE period_type = 'monthly'
      AND item_code IN ('3', '5', '7')
    GROUP BY snapshot_date, snapshot_label
),
ps_m AS (
    SELECT
        period_date,
        MAX(CASE WHEN item_code = 'B.2.6'   THEN volume_lakh END) AS upi_flow_vol_lakh,
        MAX(CASE WHEN item_code = 'B.4.1.1' THEN volume_lakh END) AS cc_pos_vol_lakh,
        MAX(CASE WHEN item_code = 'B.4.2.1' THEN volume_lakh END) AS dc_pos_vol_lakh
    FROM v_rbi_latest_payment_systems
    WHERE period_type = 'monthly'
      AND item_code IN ('B.2.6', 'B.4.1.1', 'B.4.2.1')
    GROUP BY period_date
),
ch_m AS (
    SELECT
        period_date,
        MAX(CASE WHEN item_code = '3' THEN volume_lakh END) AS atm_cash_flow_vol_lakh
    FROM v_rbi_latest_channels
    WHERE period_type = 'monthly'
      AND item_code = '3'
    GROUP BY period_date
)
SELECT
    i.snapshot_date,
    i.snapshot_label,
    ROUND(i.upi_qr_stock_lakh, 4) AS upi_qr_stock_lakh,
    ROUND(p.upi_flow_vol_lakh, 2) AS upi_monthly_flow_vol_lakh,
    ROUND(p.upi_flow_vol_lakh / NULLIF(i.upi_qr_stock_lakh, 0), 2) AS contextual_upi_txns_per_qr,
    ROUND(i.pos_terminal_stock_lakh, 4) AS pos_terminal_stock_lakh,
    ROUND(p.cc_pos_vol_lakh + p.dc_pos_vol_lakh, 4) AS card_pos_flow_vol_lakh,
    ROUND((p.cc_pos_vol_lakh + p.dc_pos_vol_lakh) / NULLIF(i.pos_terminal_stock_lakh, 0), 2) AS contextual_card_txns_per_pos,
    ROUND(i.atm_crm_stock_lakh, 4) AS atm_crm_stock_lakh,
    ROUND(c.atm_cash_flow_vol_lakh, 4) AS atm_cash_withdrawal_vol_lakh,
    ROUND(c.atm_cash_flow_vol_lakh / NULLIF(i.atm_crm_stock_lakh, 0), 2) AS contextual_withdrawals_per_atm,
    i.infra_release,
    'Contextual macro ratio only (stock vs monthly flow)' AS ratio_interpretation_warning
FROM infra_m AS i
JOIN ps_m AS p ON i.snapshot_date = p.period_date
JOIN ch_m AS c ON i.snapshot_date = c.period_date
ORDER BY i.snapshot_date;


SELECT
    report_month,
    original_month_label,
    npci_volume_lakh_exact,
    csv_volume_lakh_exact,
    rbi_volume_lakh_exact,
    npci_minus_csv_vol_lakh,
    npci_minus_rbi_vol_lakh,
    npci_value_crore_exact,
    csv_value_crore_exact,
    rbi_value_crore_exact,
    npci_minus_csv_val_crore,
    npci_minus_rbi_val_crore,
    rbi_report_release,
    npci_value_unit,
    value_currency_assumed
FROM v_upi_source_reconciliation
ORDER BY report_month;


SELECT
    COUNT(*) AS npci_months_covered,
    COUNT(csv_volume_lakh) AS csv_overlap_months,
    COUNT(rbi_volume_lakh) AS rbi_monthly_overlap_months,
    ROUND(SUM(npci_volume_lakh), 2) AS npci_fy_vol_lakh,
    ROUND(SUM(csv_volume_lakh), 2) AS csv_fy_vol_lakh,
    (SELECT ROUND(volume_lakh, 2) FROM v_rbi_latest_payment_systems WHERE period_label = 'FY 2025-26' AND item_code = 'B.2.6') AS rbi_published_fy_vol_lakh,
    ROUND(SUM(npci_volume_lakh) - SUM(csv_volume_lakh), 4) AS npci_minus_csv_fy_vol_lakh,
    ROUND(SUM(npci_value_crore), 2) AS npci_fy_val_crore_assumed,
    ROUND(SUM(csv_value_crore), 2) AS csv_fy_val_crore,
    (SELECT ROUND(value_crore, 2) FROM v_rbi_latest_payment_systems WHERE period_label = 'FY 2025-26' AND item_code = 'B.2.6') AS rbi_published_fy_val_crore,
    ROUND(SUM(npci_value_crore) - SUM(csv_value_crore), 4) AS npci_minus_csv_fy_val_crore,
    MIN(npci_minus_csv_val_crore) AS min_monthly_val_diff_crore,
    MAX(npci_minus_csv_val_crore) AS max_monthly_val_diff_crore,
    MAX(value_currency_assumed) AS value_currency_assumed
FROM v_upi_source_reconciliation;


SELECT
    'Part I - Payment Systems' AS source_section,
    period_label,
    item_code,
    item_name,
    MAX(CASE WHEN report_release = '2026-09' THEN volume_lakh_exact END) AS sep_vol_exact,
    MAX(CASE WHEN report_release = '2026-10' THEN volume_lakh_exact END) AS oct_vol_exact,
    MAX(CASE WHEN report_release = '2026-09' THEN value_crore_exact END) AS sep_val_exact,
    MAX(CASE WHEN report_release = '2026-10' THEN value_crore_exact END) AS oct_val_exact,
    ROUND(MAX(CASE WHEN report_release = '2026-10' THEN value_crore END) - MAX(CASE WHEN report_release = '2026-09' THEN value_crore END), 6) AS val_delta_crore_6dp
FROM rbi_psi_payment_systems
GROUP BY period_label, item_code, item_name
HAVING COUNT(DISTINCT report_release) = 2
   AND (
       MAX(CASE WHEN report_release = '2026-09' THEN volume_lakh_exact END) != MAX(CASE WHEN report_release = '2026-10' THEN volume_lakh_exact END)
       OR MAX(CASE WHEN report_release = '2026-09' THEN value_crore_exact END) != MAX(CASE WHEN report_release = '2026-10' THEN value_crore_exact END)
   )

UNION ALL

SELECT
    'Part II - Channels' AS source_section,
    period_label,
    item_code,
    item_name,
    MAX(CASE WHEN report_release = '2026-09' THEN volume_lakh_exact END) AS sep_vol_exact,
    MAX(CASE WHEN report_release = '2026-10' THEN volume_lakh_exact END) AS oct_vol_exact,
    MAX(CASE WHEN report_release = '2026-09' THEN value_crore_exact END) AS sep_val_exact,
    MAX(CASE WHEN report_release = '2026-10' THEN value_crore_exact END) AS oct_val_exact,
    ROUND(MAX(CASE WHEN report_release = '2026-10' THEN value_crore END) - MAX(CASE WHEN report_release = '2026-09' THEN value_crore END), 6) AS val_delta_crore_6dp
FROM rbi_psi_channels
GROUP BY period_label, item_code, item_name
HAVING COUNT(DISTINCT report_release) = 2
   AND (
       MAX(CASE WHEN report_release = '2026-09' THEN volume_lakh_exact END) != MAX(CASE WHEN report_release = '2026-10' THEN volume_lakh_exact END)
       OR MAX(CASE WHEN report_release = '2026-09' THEN value_crore_exact END) != MAX(CASE WHEN report_release = '2026-10' THEN value_crore_exact END)
   )

UNION ALL

SELECT
    'Part III - Infrastructure' AS source_section,
    snapshot_label AS period_label,
    item_code,
    item_name,
    MAX(CASE WHEN report_release = '2026-09' THEN infra_count_lakh_exact END) AS sep_vol_exact,
    MAX(CASE WHEN report_release = '2026-10' THEN infra_count_lakh_exact END) AS oct_vol_exact,
    NULL AS sep_val_exact,
    NULL AS oct_val_exact,
    ROUND(MAX(CASE WHEN report_release = '2026-10' THEN infra_count_lakh END) - MAX(CASE WHEN report_release = '2026-09' THEN infra_count_lakh END), 6) AS val_delta_crore_6dp
FROM rbi_psi_infrastructure
GROUP BY snapshot_label, item_code, item_name
HAVING COUNT(DISTINCT report_release) = 2
   AND MAX(CASE WHEN report_release = '2026-09' THEN infra_count_lakh_exact END) != MAX(CASE WHEN report_release = '2026-10' THEN infra_count_lakh_exact END)

UNION ALL

SELECT
    'Part IV - International' AS source_section,
    period_label,
    item_code,
    item_name,
    MAX(CASE WHEN report_release = '2026-09' THEN volume_lakh_exact END) AS sep_vol_exact,
    MAX(CASE WHEN report_release = '2026-10' THEN volume_lakh_exact END) AS oct_vol_exact,
    MAX(CASE WHEN report_release = '2026-09' THEN value_crore_exact END) AS sep_val_exact,
    MAX(CASE WHEN report_release = '2026-10' THEN value_crore_exact END) AS oct_val_exact,
    ROUND(MAX(CASE WHEN report_release = '2026-10' THEN value_crore END) - MAX(CASE WHEN report_release = '2026-09' THEN value_crore END), 6) AS val_delta_crore_6dp
FROM rbi_psi_international
GROUP BY period_label, item_code, item_name
HAVING COUNT(DISTINCT report_release) = 2
   AND (
       MAX(CASE WHEN report_release = '2026-09' THEN volume_lakh_exact END) != MAX(CASE WHEN report_release = '2026-10' THEN volume_lakh_exact END)
       OR MAX(CASE WHEN report_release = '2026-09' THEN value_crore_exact END) != MAX(CASE WHEN report_release = '2026-10' THEN value_crore_exact END)
   )

UNION ALL

SELECT
    'Part V - Domestic Frauds' AS source_section,
    report_month AS period_label,
    'FRAUD' AS item_code,
    month_label_corrected AS item_name,
    MAX(CASE WHEN report_release = '2026-09' THEN fraud_volume_lakh_exact END) AS sep_vol_exact,
    MAX(CASE WHEN report_release = '2026-10' THEN fraud_volume_lakh_exact END) AS oct_vol_exact,
    MAX(CASE WHEN report_release = '2026-09' THEN fraud_value_crore_exact END) AS sep_val_exact,
    MAX(CASE WHEN report_release = '2026-10' THEN fraud_value_crore_exact END) AS oct_val_exact,
    ROUND(MAX(CASE WHEN report_release = '2026-10' THEN fraud_value_crore END) - MAX(CASE WHEN report_release = '2026-09' THEN fraud_value_crore END), 6) AS val_delta_crore_6dp
FROM rbi_psi_frauds
GROUP BY report_month, month_label_corrected
HAVING COUNT(DISTINCT report_release) = 2
   AND (
       MAX(CASE WHEN report_release = '2026-09' THEN fraud_volume_lakh_exact END) != MAX(CASE WHEN report_release = '2026-10' THEN fraud_volume_lakh_exact END)
       OR MAX(CASE WHEN report_release = '2026-09' THEN fraud_value_crore_exact END) != MAX(CASE WHEN report_release = '2026-10' THEN fraud_value_crore_exact END)
       OR MAX(CASE WHEN report_release = '2026-09' THEN one_in_x_exact END) != MAX(CASE WHEN report_release = '2026-10' THEN one_in_x_exact END)
       OR MAX(CASE WHEN report_release = '2026-09' THEN fts_bps_exact END) != MAX(CASE WHEN report_release = '2026-10' THEN fts_bps_exact END)
   )
ORDER BY source_section, period_label, item_code;


WITH keys AS (
    SELECT 'Part I' AS source_part, period_label AS period_key,
        MAX(CASE WHEN report_release = '2026-09' THEN 1 ELSE 0 END) AS in_sep_release,
        MAX(CASE WHEN report_release = '2026-10' THEN 1 ELSE 0 END) AS in_oct_release,
        SUM(CASE WHEN report_release = '2026-09' THEN 1 ELSE 0 END) AS sep_rows,
        SUM(CASE WHEN report_release = '2026-10' THEN 1 ELSE 0 END) AS oct_rows,
        SUM(is_latest_release) AS latest_view_rows
    FROM rbi_psi_payment_systems GROUP BY period_label

    UNION ALL
    SELECT 'Part II', period_label,
        MAX(CASE WHEN report_release = '2026-09' THEN 1 ELSE 0 END),
        MAX(CASE WHEN report_release = '2026-10' THEN 1 ELSE 0 END),
        SUM(CASE WHEN report_release = '2026-09' THEN 1 ELSE 0 END),
        SUM(CASE WHEN report_release = '2026-10' THEN 1 ELSE 0 END),
        SUM(is_latest_release)
    FROM rbi_psi_channels GROUP BY period_label

    UNION ALL
    SELECT 'Part III', snapshot_label,
        MAX(CASE WHEN report_release = '2026-09' THEN 1 ELSE 0 END),
        MAX(CASE WHEN report_release = '2026-10' THEN 1 ELSE 0 END),
        SUM(CASE WHEN report_release = '2026-09' THEN 1 ELSE 0 END),
        SUM(CASE WHEN report_release = '2026-10' THEN 1 ELSE 0 END),
        SUM(is_latest_release)
    FROM rbi_psi_infrastructure GROUP BY snapshot_label

    UNION ALL
    SELECT 'Part IV', period_label,
        MAX(CASE WHEN report_release = '2026-09' THEN 1 ELSE 0 END),
        MAX(CASE WHEN report_release = '2026-10' THEN 1 ELSE 0 END),
        SUM(CASE WHEN report_release = '2026-09' THEN 1 ELSE 0 END),
        SUM(CASE WHEN report_release = '2026-10' THEN 1 ELSE 0 END),
        SUM(is_latest_release)
    FROM rbi_psi_international GROUP BY period_label

    UNION ALL
    SELECT 'Part V',
        CASE WHEN COUNT(DISTINCT report_month) > 1 THEN '2022-09 to 2026-09 (49m)' ELSE MAX(report_month) END,
        MAX(CASE WHEN report_release = '2026-09' THEN 1 ELSE 0 END),
        MAX(CASE WHEN report_release = '2026-10' THEN 1 ELSE 0 END),
        SUM(CASE WHEN report_release = '2026-09' THEN 1 ELSE 0 END),
        SUM(CASE WHEN report_release = '2026-10' THEN 1 ELSE 0 END),
        SUM(is_latest_release)
    FROM (
        SELECT report_month, report_release, is_latest_release,
            CASE WHEN report_month <= '2026-09-01' THEN 'overlap_49m' ELSE 'oct_2026_new' END AS grp
        FROM rbi_psi_frauds
    ) GROUP BY grp
)
SELECT
    source_part,
    period_key,
    in_sep_release,
    in_oct_release,
    sep_rows,
    oct_rows,
    latest_view_rows,
    CASE
        WHEN in_sep_release = 1 AND in_oct_release = 0 THEN 'Sep-Only (Preserved in v_rbi_latest)'
        WHEN in_sep_release = 0 AND in_oct_release = 1 THEN 'Oct-Only New Period'
        WHEN source_part = 'Part II' AND period_key = 'September 2026' THEN 'Overlapping - 3 Value Revisions'
        ELSE 'Overlapping - Exact Match'
    END AS release_status
FROM keys
ORDER BY source_part, period_key;


SELECT 'csv_monthly_payments' AS object_name, 'Total rows' AS rule_category, COUNT(*) AS row_count, '81 months x 57 metrics' AS guidance FROM csv_monthly_payments
UNION ALL SELECT 'csv_monthly_payments', 'volume_txns IS NULL', SUM(CASE WHEN volume_txns IS NULL THEN 1 ELSE 0 END), 'ECS missing (124) + Sep 2023 ppi_all NULL (1); never 0' FROM csv_monthly_payments
UNION ALL SELECT 'csv_monthly_payments', 'value_inr IS NULL / value_paise IS NULL', SUM(CASE WHEN value_inr IS NULL THEN 1 ELSE 0 END), 'ECS missing values preserved as NULL' FROM csv_monthly_payments
UNION ALL SELECT 'csv_monthly_payments', 'is_derived_value = 1 (Sep 2023 ppi_all)', SUM(is_derived_value), '614,316,238 stored separately in derived_volume_txns' FROM csv_monthly_payments
UNION ALL SELECT 'csv_monthly_payments', 'is_alias_duplicate = 1 (Micro-ATM AePS)', SUM(is_alias_duplicate), 'Exclude in cash withdrawal totals' FROM csv_monthly_payments
UNION ALL SELECT 'csv_monthly_payments', 'is_subset = 1 (upi_ussd)', SUM(is_subset), 'Already inside upi; never add to upi' FROM csv_monthly_payments
UNION ALL SELECT 'csv_monthly_payments', 'is_subtotal = 1 (Parent rows)', SUM(is_subtotal), 'Never sum with child leaf rows' FROM csv_monthly_payments

UNION ALL SELECT 'v_monthly_payments_extended', 'Total rows (84 months)', COUNT(*), '4,617 CSV + 55 Sep RBI + 110 Oct RBI' FROM v_monthly_payments_extended
UNION ALL SELECT 'v_monthly_payments_extended', 'has_rbi_equivalent = 0 (ecs_credit/ecs_debit)', SUM(CASE WHEN has_rbi_equivalent = 0 THEN 1 ELSE 0 END), 'Present through 2026-07-01; absent/NULL in Aug-Oct 2026' FROM v_monthly_payments_extended
UNION ALL SELECT 'v_monthly_payments_extended', 'is_alias_duplicate = 1 (84m consistent)', SUM(is_alias_duplicate), 'Includes RBI Aug-Oct 2026 Part II 5.1 AePS' FROM v_monthly_payments_extended
UNION ALL SELECT 'v_monthly_payments_extended', 'is_provisional = 1 (RBI extension months)', SUM(is_provisional), 'Aug-Oct 2026 rows from official RBI workbooks' FROM v_monthly_payments_extended

UNION ALL SELECT 'rbi_psi_payment_systems', 'period_date IS NULL (FY 2025-26)', SUM(CASE WHEN period_date IS NULL THEN 1 ELSE 0 END), 'Filter period_type = monthly before monthly aggregations' FROM rbi_psi_payment_systems
UNION ALL SELECT 'rbi_psi_payment_systems', 'Formula cells / Missing cached values', SUM(CASE WHEN volume_is_formula = 1 OR value_is_formula = 1 THEN 1 ELSE 0 END), 'Missing cached: ' || SUM(missing_cached_formula) FROM rbi_psi_payment_systems
UNION ALL SELECT 'rbi_psi_channels', 'period_date IS NULL (FY 2025-26)', SUM(CASE WHEN period_date IS NULL THEN 1 ELSE 0 END), 'Part II overlapping channel grain; never add to Part I' FROM rbi_psi_channels
UNION ALL SELECT 'rbi_psi_channels', 'Formula cells / Missing cached values', SUM(CASE WHEN volume_is_formula = 1 OR value_is_formula = 1 THEN 1 ELSE 0 END), 'Missing cached: ' || SUM(missing_cached_formula) FROM rbi_psi_channels
UNION ALL SELECT 'rbi_psi_infrastructure', 'period_type = as_on_date (Mar 2026)', SUM(CASE WHEN period_type = 'as_on_date' THEN 1 ELSE 0 END), 'Point-in-time FY-end stock; exclude from monthly flow joins' FROM rbi_psi_infrastructure
UNION ALL SELECT 'rbi_psi_infrastructure', 'Formula cells / Missing cached values', SUM(is_formula), 'Missing cached: ' || SUM(missing_cached_formula) FROM rbi_psi_infrastructure
UNION ALL SELECT 'rbi_psi_international', 'Formula cells / Missing cached values', SUM(CASE WHEN volume_is_formula = 1 OR value_is_formula = 1 THEN 1 ELSE 0 END), 'Missing cached: ' || SUM(missing_cached_formula) FROM rbi_psi_international
UNION ALL SELECT 'rbi_psi_frauds', 'label_was_corrected = 1 (Jauuary 2025)', SUM(label_was_corrected), 'Sep & Oct releases both preserve raw typo + corrected label' FROM rbi_psi_frauds
UNION ALL SELECT 'rbi_psi_frauds', 'is_provisional = 1 (All RBI fraud rows)', SUM(is_provisional), '49 Sep + 50 Oct = 99 rows; query via v_rbi_latest_frauds (50)' FROM rbi_psi_frauds
UNION ALL SELECT 'npci_upi_monthly', 'value_currency_assumed = 1', SUM(value_currency_assumed), 'INR crore unit assumed (unprinted in NPCI raw workbook)' FROM npci_upi_monthly
UNION ALL SELECT 'npci_upi_monthly', 'had_trailing_whitespace = 1', SUM(had_trailing_whitespace), 'Apr-Jun 2025 trimmed cleanly during Phase 5' FROM npci_upi_monthly;
