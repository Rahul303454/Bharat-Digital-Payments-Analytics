
SELECT
    'Payments (Part I)' AS domain,
    item_code AS indicator_code,
    item_name AS indicator_name,
    period_label,
    'monthly_flow' AS grain_type,
    ROUND(volume_lakh, 4) AS measure_value,
    'lakh transactions' AS unit,
    report_release,
    is_provisional
FROM v_rbi_latest_payment_systems
WHERE period_type = 'monthly'
  AND period_date = '2026-10-01'
  AND item_code IN ('TOTAL_PAYMENTS', 'TOTAL_DIGITAL', 'TOTAL_RETAIL', 'B.2.6')

UNION ALL

SELECT
    'Payments Value (Part I)' AS domain,
    item_code AS indicator_code,
    item_name || ' (Value)' AS indicator_name,
    period_label,
    'monthly_flow' AS grain_type,
    ROUND(value_crore, 2) AS measure_value,
    'INR crore' AS unit,
    report_release,
    is_provisional
FROM v_rbi_latest_payment_systems
WHERE period_type = 'monthly'
  AND period_date = '2026-10-01'
  AND item_code IN ('TOTAL_PAYMENTS', 'TOTAL_DIGITAL', 'TOTAL_RETAIL', 'B.2.6')

UNION ALL

SELECT
    'Infrastructure Stock (Part III)' AS domain,
    item_code AS indicator_code,
    item_name AS indicator_name,
    snapshot_label AS period_label,
    'point_in_time_stock' AS grain_type,
    ROUND(infra_count_lakh, 4) AS measure_value,
    'lakh devices / instruments' AS unit,
    report_release,
    is_provisional
FROM v_rbi_latest_infrastructure
WHERE snapshot_date = '2026-10-01'
  AND item_code IN ('1.1', '1.2', '3', '5', '7')

UNION ALL

SELECT
    'Domestic Fraud Volume (Part V)' AS domain,
    'FRAUD_VOL' AS indicator_code,
    'Reported Domestic Payment Frauds (Volume)' AS indicator_name,
    month_label_corrected AS period_label,
    'monthly_flow' AS grain_type,
    ROUND(fraud_volume_lakh, 4) AS measure_value,
    'lakh frauds' AS unit,
    report_release,
    is_provisional
FROM v_rbi_latest_frauds
WHERE report_month = '2026-10-01'

UNION ALL

SELECT
    'Domestic Fraud Value (Part V)' AS domain,
    'FRAUD_VAL' AS indicator_code,
    'Reported Domestic Payment Frauds (Value)' AS indicator_name,
    month_label_corrected AS period_label,
    'monthly_flow' AS grain_type,
    ROUND(fraud_value_crore, 2) AS measure_value,
    'INR crore' AS unit,
    report_release,
    is_provisional
FROM v_rbi_latest_frauds
WHERE report_month = '2026-10-01'

UNION ALL

SELECT
    'Fraud Intensity (Part V)' AS domain,
    'ONE_IN_X' AS indicator_code,
    'One-in-X Fraudulent Transactions' AS indicator_name,
    month_label_corrected AS period_label,
    'monthly_ratio' AS grain_type,
    ROUND(one_in_x_fraudulent, 2) AS measure_value,
    'transactions per 1 fraud' AS unit,
    report_release,
    is_provisional
FROM v_rbi_latest_frauds
WHERE report_month = '2026-10-01'

UNION ALL

SELECT
    'Fraud Intensity (Part V)' AS domain,
    'FTS_BPS' AS indicator_code,
    'Fraud-to-Total-Sales / Payment Value Ratio' AS indicator_name,
    month_label_corrected AS period_label,
    'monthly_ratio' AS grain_type,
    ROUND(fts_bps, 3) AS measure_value,
    'basis points (1 bps = 0.01%)' AS unit,
    report_release,
    is_provisional
FROM v_rbi_latest_frauds
WHERE report_month = '2026-10-01';


WITH fy_split AS (
    SELECT
        fiscal_year,
        COUNT(DISTINCT report_month) AS months_covered,
        SUM(CASE WHEN metric_code = 'total_payments'            THEN volume_lakh END) AS total_vol_lakh,
        SUM(CASE WHEN metric_code = 'ccil_operated_systems_all' THEN volume_lakh END) AS ccil_vol_lakh,
        SUM(CASE WHEN metric_code = 'rtgs_all'                  THEN volume_lakh END) AS rtgs_vol_lakh,
        SUM(CASE WHEN metric_code = 'total_retail_payments'     THEN volume_lakh END) AS retail_vol_lakh,
        SUM(CASE WHEN metric_code = 'total_payments'            THEN value_crore END) AS total_val_crore,
        SUM(CASE WHEN metric_code = 'ccil_operated_systems_all' THEN value_crore END) AS ccil_val_crore,
        SUM(CASE WHEN metric_code = 'rtgs_all'                  THEN value_crore END) AS rtgs_val_crore,
        SUM(CASE WHEN metric_code = 'total_retail_payments'     THEN value_crore END) AS retail_val_crore
    FROM v_monthly_payments_extended
    WHERE metric_code IN ('total_payments', 'ccil_operated_systems_all', 'rtgs_all', 'total_retail_payments')
    GROUP BY fiscal_year
)
SELECT
    fiscal_year,
    months_covered,
    ROUND(ccil_vol_lakh, 4) AS ccil_vol_lakh,
    ROUND(rtgs_vol_lakh, 4) AS rtgs_vol_lakh,
    ROUND(retail_vol_lakh, 4) AS retail_vol_lakh,
    ROUND((rtgs_vol_lakh / NULLIF(total_vol_lakh, 0)) * 100.0, 3) AS rtgs_pct_of_total_payments_vol,
    ROUND((retail_vol_lakh / NULLIF(total_vol_lakh, 0)) * 100.0, 3) AS retail_pct_of_total_payments_vol,
    ROUND(ccil_val_crore, 2) AS ccil_val_crore,
    ROUND(rtgs_val_crore, 2) AS rtgs_val_crore,
    ROUND(retail_val_crore, 2) AS retail_val_crore,
    ROUND((rtgs_val_crore / NULLIF(total_val_crore, 0)) * 100.0, 2) AS rtgs_pct_of_total_payments_val,
    ROUND((retail_val_crore / NULLIF(total_val_crore, 0)) * 100.0, 2) AS retail_pct_of_total_payments_val,
    ROUND((ccil_val_crore / NULLIF(ccil_val_crore + total_val_crore, 0)) * 100.0, 2) AS ccil_pct_of_combined_clearing_val,
    ROUND((ccil_val_crore / NULLIF(ccil_vol_lakh, 0)) / 100000.0, 2) AS ccil_avg_ticket_crore,
    ROUND(total_vol_lakh - (rtgs_vol_lakh + retail_vol_lakh), 6) AS tp_minus_rtgs_retail_vol,
    ROUND(total_val_crore - (rtgs_val_crore + retail_val_crore), 4) AS tp_minus_rtgs_retail_val
FROM fy_split
ORDER BY fiscal_year;


WITH retail_fy AS (
    SELECT
        fiscal_year,
        SUM(volume_lakh) AS retail_vol_lakh,
        SUM(value_crore) AS retail_val_crore
    FROM v_monthly_payments_extended
    WHERE metric_code = 'total_retail_payments'
    GROUP BY fiscal_year
),
paper_ecs AS (
    SELECT
        fiscal_year,
        metric_code,
        instrument_name,
        has_rbi_equivalent,
        COUNT(*) AS rows_in_fy,
        COUNT(volume_lakh) AS non_null_vol_months,
        COUNT(value_crore) AS non_null_val_months,
        SUM(volume_lakh) AS vol_lakh,
        SUM(value_crore) AS val_crore
    FROM v_monthly_payments_extended
    WHERE metric_code IN ('paper_instruments_all', 'cts_cheques', 'paper_other', 'ecs_credit', 'ecs_debit')
    GROUP BY fiscal_year, metric_code, instrument_name, has_rbi_equivalent
)
SELECT
    p.fiscal_year,
    p.metric_code,
    p.has_rbi_equivalent,
    p.rows_in_fy,
    p.non_null_vol_months,
    p.non_null_val_months,
    ROUND(p.vol_lakh, 4) AS vol_lakh,
    ROUND(p.val_crore, 2) AS val_crore,
    ROUND((p.vol_lakh / NULLIF(r.retail_vol_lakh, 0)) * 100.0, 3) AS pct_of_retail_vol,
    ROUND((p.val_crore / NULLIF(r.retail_val_crore, 0)) * 100.0, 2) AS pct_of_retail_val
FROM paper_ecs AS p
JOIN retail_fy AS r
  ON p.fiscal_year = r.fiscal_year
ORDER BY
    CASE p.metric_code
        WHEN 'paper_instruments_all' THEN 1
        WHEN 'cts_cheques'           THEN 2
        WHEN 'paper_other'           THEN 3
        WHEN 'ecs_credit'            THEN 4
        WHEN 'ecs_debit'             THEN 5
    END,
    p.fiscal_year;


WITH paired AS (
    SELECT
        u.report_month,
        u.fiscal_year,
        u.volume_lakh AS upi_vol_lakh,
        u.value_crore AS upi_val_crore,
        s.volume_lakh AS ussd_vol_lakh,
        s.value_crore AS ussd_val_crore,
        s.is_subset AS ussd_is_subset,
        u.source_name,
        u.is_provisional
    FROM v_monthly_payments_extended AS u
    JOIN v_monthly_payments_extended AS s
      ON u.report_month = s.report_month
     AND s.metric_code = 'upi_ussd'
    WHERE u.metric_code = 'upi'
)
SELECT
    report_month,
    fiscal_year,
    ROUND(ussd_vol_lakh, 4) AS upi_ussd_vol_lakh,
    ROUND(ussd_val_crore, 4) AS upi_ussd_val_crore,
    ROUND((ussd_val_crore * 100.0) / NULLIF(ussd_vol_lakh, 0), 2) AS ussd_avg_ticket_inr,
    ROUND((ussd_vol_lakh / NULLIF(upi_vol_lakh, 0)) * 100.0, 5) AS pct_of_upi_vol,
    ROUND((ussd_val_crore / NULLIF(upi_val_crore, 0)) * 100.0, 5) AS pct_of_upi_val,
    ussd_is_subset,
    source_name,
    is_provisional
FROM paired
ORDER BY report_month;


WITH npci_lag AS (
    SELECT
        report_month,
        original_month_label,
        live_banks_count,
        LAG(live_banks_count, 1) OVER (ORDER BY report_month) AS prev_banks,
        volume_mn,
        volume_lakh,
        value_crore,
        LAG(volume_lakh, 1) OVER (ORDER BY report_month) AS prev_vol_lakh,
        LAG(value_crore, 1) OVER (ORDER BY report_month) AS prev_val_crore,
        value_unit,
        value_currency_assumed,
        had_trailing_whitespace
    FROM npci_upi_monthly
)
SELECT
    report_month,
    original_month_label,
    live_banks_count,
    live_banks_count - prev_banks AS mom_banks_added,
    ROUND(volume_mn, 2) AS volume_mn,
    ROUND(volume_lakh, 2) AS volume_lakh,
    ROUND(value_crore, 2) AS value_crore,
    ROUND((value_crore * 100.0) / NULLIF(volume_lakh, 0), 2) AS avg_ticket_size_inr,
    ROUND(((volume_lakh - prev_vol_lakh) / NULLIF(prev_vol_lakh, 0)) * 100.0, 2) AS mom_vol_pct,
    ROUND(((value_crore - prev_val_crore) / NULLIF(prev_val_crore, 0)) * 100.0, 2) AS mom_val_pct,
    value_unit,
    value_currency_assumed,
    had_trailing_whitespace
FROM npci_lag
ORDER BY report_month;


WITH fy_cards_ppi AS (
    SELECT
        fiscal_year,
        metric_code,
        COUNT(*) AS months_covered,
        COUNT(volume_lakh) AS non_null_vol_months,
        SUM(volume_lakh) AS vol_lakh,
        SUM(value_crore) AS val_crore
    FROM v_monthly_payments_extended
    WHERE is_subtotal = 0
      AND metric_code IN (
          'credit_card_pos', 'credit_card_other',
          'debit_card_pos',  'debit_card_other',
          'ppi_wallets',     'ppi_cards_pos', 'ppi_cards_other'
      )
    GROUP BY fiscal_year, metric_code
),
domain_totals AS (
    SELECT
        fiscal_year,
        SUM(CASE WHEN metric_code IN ('credit_card_pos', 'credit_card_other') THEN vol_lakh END) AS cc_vol,
        SUM(CASE WHEN metric_code IN ('credit_card_pos', 'credit_card_other') THEN val_crore END) AS cc_val,
        SUM(CASE WHEN metric_code IN ('debit_card_pos',  'debit_card_other')  THEN vol_lakh END) AS dc_vol,
        SUM(CASE WHEN metric_code IN ('debit_card_pos',  'debit_card_other')  THEN val_crore END) AS dc_val,
        SUM(CASE WHEN metric_code IN ('ppi_wallets', 'ppi_cards_pos', 'ppi_cards_other') THEN vol_lakh END) AS ppi_vol,
        SUM(CASE WHEN metric_code IN ('ppi_wallets', 'ppi_cards_pos', 'ppi_cards_other') THEN val_crore END) AS ppi_val
    FROM fy_cards_ppi
    GROUP BY fiscal_year
)
SELECT
    f.fiscal_year,
    f.metric_code,
    f.months_covered,
    ROUND(f.vol_lakh, 4) AS vol_lakh,
    ROUND(f.val_crore, 2) AS val_crore,
    CASE
        WHEN f.metric_code LIKE 'credit_card_%' THEN ROUND((f.vol_lakh / NULLIF(d.cc_vol, 0)) * 100.0, 2)
        WHEN f.metric_code LIKE 'debit_card_%'  THEN ROUND((f.vol_lakh / NULLIF(d.dc_vol, 0)) * 100.0, 2)
        WHEN f.metric_code LIKE 'ppi_%'         THEN ROUND((f.vol_lakh / NULLIF(d.ppi_vol, 0)) * 100.0, 2)
    END AS within_group_vol_share_pct,
    CASE
        WHEN f.metric_code LIKE 'credit_card_%' THEN ROUND((f.val_crore / NULLIF(d.cc_val, 0)) * 100.0, 2)
        WHEN f.metric_code LIKE 'debit_card_%'  THEN ROUND((f.val_crore / NULLIF(d.dc_val, 0)) * 100.0, 2)
        WHEN f.metric_code LIKE 'ppi_%'         THEN ROUND((f.val_crore / NULLIF(d.ppi_val, 0)) * 100.0, 2)
    END AS within_group_val_share_pct,
    ROUND((f.val_crore * 100.0) / NULLIF(f.vol_lakh, 0), 2) AS avg_ticket_size_inr
FROM fy_cards_ppi AS f
JOIN domain_totals AS d
  ON f.fiscal_year = d.fiscal_year
ORDER BY f.fiscal_year,
    CASE f.metric_code
        WHEN 'credit_card_pos'   THEN 1
        WHEN 'credit_card_other' THEN 2
        WHEN 'debit_card_pos'    THEN 3
        WHEN 'debit_card_other'  THEN 4
        WHEN 'ppi_wallets'       THEN 5
        WHEN 'ppi_cards_pos'     THEN 6
        WHEN 'ppi_cards_other'   THEN 7
    END;


SELECT
    report_month,
    metric_code,
    is_subtotal,
    volume_txns,
    ROUND(volume_lakh, 5) AS observed_volume_lakh,
    derived_volume_txns,
    ROUND(derived_volume_lakh, 5) AS derived_volume_lakh,
    is_derived_value,
    ROUND(value_crore, 2) AS value_crore,
    derivation_note
FROM v_monthly_payments_extended
WHERE report_month = '2023-09-01'
  AND metric_code IN ('ppi_all', 'ppi_wallets', 'ppi_cards_all', 'ppi_cards_pos', 'ppi_cards_other')
ORDER BY CASE metric_code
    WHEN 'ppi_all'         THEN 1
    WHEN 'ppi_wallets'     THEN 2
    WHEN 'ppi_cards_all'   THEN 3
    WHEN 'ppi_cards_pos'   THEN 4
    WHEN 'ppi_cards_other' THEN 5
END;


WITH part2_rows AS (
    SELECT
        fiscal_year,
        metric_code,
        rbi_item_code,
        is_subtotal,
        is_alias_duplicate,
        COUNT(*) AS months_covered,
        SUM(volume_lakh) AS vol_lakh,
        SUM(value_crore) AS val_crore
    FROM v_monthly_payments_extended
    WHERE rbi_item_code IN ('1', '1.1', '1.2', '2', '2.1', '2.2', '3', '4', '5', '5.1')
    GROUP BY fiscal_year, metric_code, rbi_item_code, is_subtotal, is_alias_duplicate
),
cash_totals AS (
    SELECT
        fiscal_year,
        SUM(vol_lakh) AS cash_total_vol_lakh,
        SUM(val_crore) AS cash_total_val_crore
    FROM part2_rows
    WHERE rbi_item_code IN ('3', '4', '5')
      AND is_alias_duplicate = 0
    GROUP BY fiscal_year
),
chan_parents AS (
    SELECT
        fiscal_year,
        MAX(CASE WHEN rbi_item_code = '1' THEN vol_lakh END) AS mob_vol,
        MAX(CASE WHEN rbi_item_code = '1' THEN val_crore END) AS mob_val,
        MAX(CASE WHEN rbi_item_code = '2' THEN vol_lakh END) AS net_vol,
        MAX(CASE WHEN rbi_item_code = '2' THEN val_crore END) AS net_val
    FROM part2_rows
    GROUP BY fiscal_year
)
SELECT
    p.fiscal_year,
    CASE
        WHEN p.rbi_item_code IN ('1', '1.1', '1.2') THEN 'Mobile Payments'
        WHEN p.rbi_item_code IN ('2', '2.1', '2.2') THEN 'Internet Payments'
        ELSE 'Cash Withdrawals'
    END AS channel_group,
    p.rbi_item_code,
    p.metric_code,
    p.is_subtotal,
    p.is_alias_duplicate,
    p.months_covered,
    ROUND(p.vol_lakh, 4) AS vol_lakh,
    ROUND(p.val_crore, 2) AS val_crore,
    CASE
        WHEN p.rbi_item_code IN ('1.1', '1.2') THEN ROUND((p.vol_lakh / NULLIF(cp.mob_vol, 0)) * 100.0, 2)
        WHEN p.rbi_item_code IN ('2.1', '2.2') THEN ROUND((p.vol_lakh / NULLIF(cp.net_vol, 0)) * 100.0, 2)
        WHEN p.rbi_item_code IN ('3', '4', '5')  THEN ROUND((p.vol_lakh / NULLIF(ct.cash_total_vol_lakh, 0)) * 100.0, 2)
        ELSE NULL
    END AS share_within_group_vol_pct,
    ROUND((p.val_crore * 100.0) / NULLIF(p.vol_lakh, 0), 2) AS avg_ticket_size_inr
FROM part2_rows AS p
JOIN cash_totals AS ct ON p.fiscal_year = ct.fiscal_year
JOIN chan_parents AS cp ON p.fiscal_year = cp.fiscal_year
ORDER BY p.fiscal_year,
    CASE p.rbi_item_code
        WHEN '1'   THEN 1  WHEN '1.1' THEN 2  WHEN '1.2' THEN 3
        WHEN '2'   THEN 4  WHEN '2.1' THEN 5  WHEN '2.2' THEN 6
        WHEN '3'   THEN 7  WHEN '4'   THEN 8  WHEN '5'   THEN 9  WHEN '5.1' THEN 10
    END;


SELECT
    report_month,
    rbi_item_code,
    metric_code,
    instrument_name,
    is_subtotal,
    is_alias_duplicate,
    ROUND(volume_lakh, 4) AS vol_lakh,
    ROUND(value_crore, 2) AS val_crore,
    report_release,
    is_provisional
FROM v_monthly_payments_extended
WHERE report_month = '2026-10-01'
  AND rbi_item_code IN ('1', '1.1', '1.2', '2', '2.1', '2.2', '3', '4', '5', '5.1')
ORDER BY CASE rbi_item_code
    WHEN '1'   THEN 1  WHEN '1.1' THEN 2  WHEN '1.2' THEN 3
    WHEN '2'   THEN 4  WHEN '2.1' THEN 5  WHEN '2.2' THEN 6
    WHEN '3'   THEN 7  WHEN '4'   THEN 8  WHEN '5'   THEN 9  WHEN '5.1' THEN 10
END;


WITH card_ppi AS (
    SELECT
        item_code,
        item_name,
        is_subtotal,
        MAX(CASE WHEN snapshot_label = 'September 2025'   THEN infra_count_lakh END) AS sep2025_lakh,
        MAX(CASE WHEN snapshot_label = 'October 2025'     THEN infra_count_lakh END) AS oct2025_lakh,
        MAX(CASE WHEN snapshot_label = 'As on March 2026' THEN infra_count_lakh END) AS mar2026_lakh,
        MAX(CASE WHEN snapshot_label = 'August 2026'      THEN infra_count_lakh END) AS aug2026_lakh,
        MAX(CASE WHEN snapshot_label = 'September 2026'   THEN infra_count_lakh END) AS sep2026_lakh,
        MAX(CASE WHEN snapshot_label = 'October 2026'     THEN infra_count_lakh END) AS oct2026_lakh,
        MAX(is_provisional) AS is_provisional
    FROM v_rbi_latest_infrastructure
    WHERE item_code IN ('1', '1.1', '1.2', '2', '2.1', '2.2')
    GROUP BY item_code, item_name, is_subtotal
)
SELECT
    item_code,
    item_name,
    is_subtotal,
    ROUND(sep2025_lakh, 4) AS sep2025_lakh,
    ROUND(oct2025_lakh, 4) AS oct2025_lakh,
    ROUND(mar2026_lakh, 4) AS mar2026_lakh,
    ROUND(aug2026_lakh, 4) AS aug2026_lakh,
    ROUND(sep2026_lakh, 4) AS sep2026_lakh,
    ROUND(oct2026_lakh, 4) AS oct2026_lakh,
    ROUND(oct2026_lakh - oct2025_lakh, 4) AS oct_yoy_change_lakh,
    ROUND(((oct2026_lakh - oct2025_lakh) / NULLIF(oct2025_lakh, 0)) * 100.0, 2) AS oct_yoy_pct,
    ROUND(((sep2026_lakh - sep2025_lakh) / NULLIF(sep2025_lakh, 0)) * 100.0, 2) AS sep_yoy_pct,
    is_provisional
FROM card_ppi
ORDER BY item_code;


WITH eco AS (
    SELECT
        report_month,
        MAX(CASE WHEN metric_code = 'total_digital_payments' THEN volume_lakh END) AS digital_vol_lakh,
        MAX(CASE WHEN metric_code = 'total_digital_payments' THEN value_crore END) AS digital_val_crore,
        MAX(CASE WHEN metric_code = 'upi' THEN volume_lakh END) AS upi_vol_lakh,
        MAX(CASE WHEN metric_code = 'upi' THEN value_crore END) AS upi_val_crore
    FROM v_monthly_payments_extended
    WHERE metric_code IN ('total_digital_payments', 'upi')
      AND report_month BETWEEN '2022-09-01' AND '2026-10-01'
    GROUP BY report_month
),
joined AS (
    SELECT
        f.report_month,
        f.fiscal_year,
        f.fraud_volume_lakh,
        f.fraud_value_crore,
        f.one_in_x_fraudulent,
        f.fts_bps,
        e.digital_vol_lakh,
        e.digital_val_crore,
        e.upi_vol_lakh,
        FIRST_VALUE(f.fraud_volume_lakh) OVER (ORDER BY f.report_month) AS base_fraud_vol,
        FIRST_VALUE(f.fraud_value_crore) OVER (ORDER BY f.report_month) AS base_fraud_val,
        FIRST_VALUE(e.digital_vol_lakh)  OVER (ORDER BY f.report_month) AS base_digital_vol,
        FIRST_VALUE(e.upi_vol_lakh)      OVER (ORDER BY f.report_month) AS base_upi_vol
    FROM v_rbi_latest_frauds AS f
    INNER JOIN eco AS e
      ON f.report_month = e.report_month
)
SELECT
    report_month,
    fiscal_year,
    ROUND(fraud_volume_lakh, 4) AS fraud_vol_lakh,
    ROUND(fraud_value_crore, 2) AS fraud_val_crore,
    ROUND(digital_vol_lakh, 4) AS digital_vol_lakh,
    ROUND(digital_val_crore, 2) AS digital_val_crore,
    ROUND(upi_vol_lakh, 4) AS upi_vol_lakh,
    ROUND((fraud_volume_lakh / NULLIF(base_fraud_vol, 0)) * 100.0, 2) AS fraud_vol_index_sep2022,
    ROUND((fraud_value_crore / NULLIF(base_fraud_val, 0)) * 100.0, 2) AS fraud_val_index_sep2022,
    ROUND((digital_vol_lakh / NULLIF(base_digital_vol, 0)) * 100.0, 2) AS digital_vol_index_sep2022,
    ROUND((upi_vol_lakh / NULLIF(base_upi_vol, 0)) * 100.0, 2) AS upi_vol_index_sep2022,
    ROUND(fts_bps, 3) AS rbi_fts_bps,
    ROUND((fraud_value_crore / NULLIF(digital_val_crore, 0)) * 10000.0, 3) AS fraud_to_digital_val_bps
FROM joined
ORDER BY report_month;

