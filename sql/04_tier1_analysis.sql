
WITH headline AS (
    SELECT
        item_code,
        item_name,
        is_subtotal,
        MAX(CASE WHEN period_label = 'October 2025' THEN volume_lakh END) AS oct2025_vol_lakh,
        MAX(CASE WHEN period_label = 'October 2026' THEN volume_lakh END) AS oct2026_vol_lakh,
        MAX(CASE WHEN period_label = 'October 2025' THEN value_crore END) AS oct2025_val_crore,
        MAX(CASE WHEN period_label = 'October 2026' THEN value_crore END) AS oct2026_val_crore,
        MAX(CASE WHEN period_label = 'October 2026' THEN report_release END) AS report_release,
        MAX(is_provisional) AS is_provisional
    FROM v_rbi_latest_payment_systems
    WHERE period_type = 'monthly'
      AND period_label IN ('October 2025', 'October 2026')
      AND item_code IN ('TOTAL_PAYMENTS', 'TOTAL_DIGITAL', 'TOTAL_RETAIL', 'B.2.6', 'B.6')
    GROUP BY item_code, item_name, is_subtotal
),
totals AS (
    SELECT
        MAX(CASE WHEN item_code = 'TOTAL_PAYMENTS' THEN oct2025_vol_lakh END) AS tp_vol_2025,
        MAX(CASE WHEN item_code = 'TOTAL_PAYMENTS' THEN oct2026_vol_lakh END) AS tp_vol_2026,
        MAX(CASE WHEN item_code = 'TOTAL_PAYMENTS' THEN oct2025_val_crore END) AS tp_val_2025,
        MAX(CASE WHEN item_code = 'TOTAL_PAYMENTS' THEN oct2026_val_crore END) AS tp_val_2026,
        MAX(CASE WHEN item_code = 'TOTAL_DIGITAL'  THEN oct2025_vol_lakh END) AS td_vol_2025,
        MAX(CASE WHEN item_code = 'TOTAL_DIGITAL'  THEN oct2026_vol_lakh END) AS td_vol_2026,
        MAX(CASE WHEN item_code = 'TOTAL_DIGITAL'  THEN oct2025_val_crore END) AS td_val_2025,
        MAX(CASE WHEN item_code = 'TOTAL_DIGITAL'  THEN oct2026_val_crore END) AS td_val_2026
    FROM headline
)
SELECT
    h.item_code,
    h.item_name,
    h.is_subtotal,
    ROUND(h.oct2025_vol_lakh, 4) AS oct2025_vol_lakh,
    ROUND(h.oct2026_vol_lakh, 4) AS oct2026_vol_lakh,
    ROUND(((h.oct2026_vol_lakh - h.oct2025_vol_lakh) / NULLIF(h.oct2025_vol_lakh, 0)) * 100.0, 2) AS vol_yoy_pct,
    ROUND(h.oct2025_val_crore, 2) AS oct2025_val_crore,
    ROUND(h.oct2026_val_crore, 2) AS oct2026_val_crore,
    ROUND(((h.oct2026_val_crore - h.oct2025_val_crore) / NULLIF(h.oct2025_val_crore, 0)) * 100.0, 2) AS val_yoy_pct,
    CASE
        WHEN h.item_code = 'TOTAL_DIGITAL' THEN ROUND((h.oct2026_vol_lakh / NULLIF(t.tp_vol_2026, 0)) * 100.0, 2)
        WHEN h.item_code = 'B.2.6'         THEN ROUND((h.oct2026_vol_lakh / NULLIF(t.td_vol_2026, 0)) * 100.0, 2)
        ELSE NULL
    END AS oct2026_benchmark_vol_share_pct,
    CASE
        WHEN h.item_code = 'TOTAL_DIGITAL' THEN ROUND((h.oct2026_val_crore / NULLIF(t.tp_val_2026, 0)) * 100.0, 2)
        WHEN h.item_code = 'B.2.6'         THEN ROUND((h.oct2026_val_crore / NULLIF(t.td_val_2026, 0)) * 100.0, 2)
        ELSE NULL
    END AS oct2026_benchmark_val_share_pct,
    h.report_release,
    h.is_provisional
FROM headline AS h
CROSS JOIN totals AS t
ORDER BY CASE h.item_code
    WHEN 'TOTAL_PAYMENTS' THEN 1
    WHEN 'TOTAL_DIGITAL'  THEN 2
    WHEN 'TOTAL_RETAIL'   THEN 3
    WHEN 'B.2.6'          THEN 4
    WHEN 'B.6'            THEN 5
END;


WITH fy_agg AS (
    SELECT
        fiscal_year,
        metric_code,
        COUNT(report_month) AS months_covered,
        MIN(report_month) AS start_month,
        MAX(report_month) AS end_month,
        SUM(volume_lakh) AS total_vol_lakh,
        SUM(value_crore) AS total_val_crore,
        MAX(is_provisional) AS contains_provisional_data
    FROM v_monthly_payments_extended
    WHERE metric_code IN ('total_payments', 'total_digital_payments', 'total_retail_payments', 'upi', 'paper_instruments_all')
    GROUP BY fiscal_year, metric_code
),
fy_totals AS (
    SELECT
        fiscal_year,
        MAX(CASE WHEN metric_code = 'total_payments' THEN total_vol_lakh END) AS tp_vol_lakh,
        MAX(CASE WHEN metric_code = 'total_payments' THEN total_val_crore END) AS tp_val_crore
    FROM fy_agg
    GROUP BY fiscal_year
),
fy_with_lag AS (
    SELECT
        f.*,
        ft.tp_vol_lakh,
        ft.tp_val_crore,
        LAG(f.months_covered)  OVER (PARTITION BY f.metric_code ORDER BY f.fiscal_year) AS prev_months_covered,
        LAG(f.total_vol_lakh)  OVER (PARTITION BY f.metric_code ORDER BY f.fiscal_year) AS prev_vol_lakh,
        LAG(f.total_val_crore) OVER (PARTITION BY f.metric_code ORDER BY f.fiscal_year) AS prev_val_crore
    FROM fy_agg AS f
    JOIN fy_totals AS ft
      ON f.fiscal_year = ft.fiscal_year
)
SELECT
    fiscal_year,
    months_covered,
    start_month,
    end_month,
    metric_code,
    ROUND(total_vol_lakh, 4) AS total_vol_lakh,
    ROUND(total_val_crore, 2) AS total_val_crore,
    CASE
        WHEN metric_code IN ('total_digital_payments', 'upi', 'paper_instruments_all')
        THEN ROUND((total_vol_lakh / NULLIF(tp_vol_lakh, 0)) * 100.0, 2)
        ELSE NULL
    END AS pct_of_total_payments_vol,
    CASE
        WHEN metric_code IN ('total_digital_payments', 'upi', 'paper_instruments_all')
        THEN ROUND((total_val_crore / NULLIF(tp_val_crore, 0)) * 100.0, 2)
        ELSE NULL
    END AS pct_of_total_payments_val,
    CASE
        WHEN months_covered = 12 AND prev_months_covered = 12
        THEN ROUND(((total_vol_lakh - prev_vol_lakh) / NULLIF(prev_vol_lakh, 0)) * 100.0, 2)
        ELSE NULL
    END AS full_fy_yoy_vol_pct,
    CASE
        WHEN months_covered = 12 AND prev_months_covered = 12
        THEN ROUND(((total_val_crore - prev_val_crore) / NULLIF(prev_val_crore, 0)) * 100.0, 2)
        ELSE NULL
    END AS full_fy_yoy_val_pct,
    CASE
        WHEN months_covered = 12 THEN 'Complete FY (12m)'
        ELSE 'Partial FY (' || months_covered || 'm: ' || start_month || ' to ' || end_month || ')'
    END AS period_completeness_note,
    contains_provisional_data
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


WITH base AS (
    SELECT
        report_month,
        fiscal_year,
        metric_code,
        volume_lakh,
        value_crore,
        source_name,
        report_release,
        is_provisional,
        LAG(volume_lakh, 1)  OVER (PARTITION BY metric_code ORDER BY report_month) AS prev_1m_vol,
        LAG(value_crore, 1)  OVER (PARTITION BY metric_code ORDER BY report_month) AS prev_1m_val,
        LAG(volume_lakh, 12) OVER (PARTITION BY metric_code ORDER BY report_month) AS prev_12m_vol,
        LAG(value_crore, 12) OVER (PARTITION BY metric_code ORDER BY report_month) AS prev_12m_val,
        COUNT(*) OVER (
            PARTITION BY metric_code
            ORDER BY report_month
            ROWS BETWEEN 11 PRECEDING AND CURRENT ROW
        ) AS window_12m_cnt,
        AVG(volume_lakh) OVER (
            PARTITION BY metric_code
            ORDER BY report_month
            ROWS BETWEEN 11 PRECEDING AND CURRENT ROW
        ) AS avg_12m_vol_raw,
        AVG(value_crore) OVER (
            PARTITION BY metric_code
            ORDER BY report_month
            ROWS BETWEEN 11 PRECEDING AND CURRENT ROW
        ) AS avg_12m_val_raw
    FROM v_monthly_payments_extended
    WHERE metric_code IN ('total_payments', 'total_digital_payments', 'total_retail_payments')
)
SELECT
    report_month,
    fiscal_year,
    metric_code,
    ROUND(volume_lakh, 4) AS volume_lakh,
    ROUND(value_crore, 2) AS value_crore,
    ROUND(((volume_lakh - prev_1m_vol) / NULLIF(prev_1m_vol, 0)) * 100.0, 2) AS mom_vol_pct,
    ROUND(((value_crore - prev_1m_val) / NULLIF(prev_1m_val, 0)) * 100.0, 2) AS mom_val_pct,
    ROUND(((volume_lakh - prev_12m_vol) / NULLIF(prev_12m_vol, 0)) * 100.0, 2) AS yoy_vol_pct,
    ROUND(((value_crore - prev_12m_val) / NULLIF(prev_12m_val, 0)) * 100.0, 2) AS yoy_val_pct,
    CASE WHEN window_12m_cnt = 12 THEN ROUND(avg_12m_vol_raw, 4) ELSE NULL END AS rolling_12m_vol_lakh,
    CASE WHEN window_12m_cnt = 12 THEN ROUND(avg_12m_val_raw, 2) ELSE NULL END AS rolling_12m_val_crore,
    source_name,
    report_release,
    is_provisional
FROM base
ORDER BY metric_code, report_month;


WITH monthly_pivot AS (
    SELECT
        report_month,
        MAX(fiscal_year) AS fiscal_year,
        MAX(CASE WHEN metric_code = 'upi' THEN volume_lakh END) AS upi_vol_lakh,
        MAX(CASE WHEN metric_code = 'upi' THEN value_crore END) AS upi_val_crore,
        MAX(CASE WHEN metric_code = 'upi' THEN source_name END) AS source_name,
        MAX(CASE WHEN metric_code = 'upi' THEN report_release END) AS report_release,
        MAX(CASE WHEN metric_code = 'upi' THEN is_provisional END) AS is_provisional,
        MAX(CASE WHEN metric_code = 'total_digital_payments' THEN volume_lakh END) AS dig_vol_lakh,
        MAX(CASE WHEN metric_code = 'total_digital_payments' THEN value_crore END) AS dig_val_crore,
        MAX(CASE WHEN metric_code = 'retail_credit_transfers_all' THEN volume_lakh END) AS rct_vol_lakh,
        MAX(CASE WHEN metric_code = 'retail_credit_transfers_all' THEN value_crore END) AS rct_val_crore
    FROM v_monthly_payments_extended
    WHERE metric_code IN ('upi', 'total_digital_payments', 'retail_credit_transfers_all')
    GROUP BY report_month
),
with_lags AS (
    SELECT
        *,
        LAG(upi_vol_lakh, 12) OVER (ORDER BY report_month) AS prev_12m_vol,
        LAG(upi_val_crore, 12) OVER (ORDER BY report_month) AS prev_12m_val
    FROM monthly_pivot
)
SELECT
    report_month,
    fiscal_year,
    ROUND(upi_vol_lakh, 4) AS upi_vol_lakh,
    ROUND(upi_val_crore, 2) AS upi_val_crore,
    ROUND((upi_val_crore * 100.0) / NULLIF(upi_vol_lakh, 0), 2) AS avg_ticket_size_inr,
    ROUND((upi_vol_lakh / NULLIF(dig_vol_lakh, 0)) * 100.0, 2) AS share_of_digital_vol_pct,
    ROUND((upi_val_crore / NULLIF(dig_val_crore, 0)) * 100.0, 2) AS share_of_digital_val_pct,
    ROUND((upi_vol_lakh / NULLIF(rct_vol_lakh, 0)) * 100.0, 2) AS share_of_retail_credit_vol_pct,
    ROUND(((upi_vol_lakh - prev_12m_vol) / NULLIF(prev_12m_vol, 0)) * 100.0, 2) AS yoy_vol_pct,
    ROUND(((upi_val_crore - prev_12m_val) / NULLIF(prev_12m_val, 0)) * 100.0, 2) AS yoy_val_pct,
    source_name,
    report_release,
    is_provisional
FROM with_lags
ORDER BY report_month;


WITH rct_totals AS (
    SELECT
        fiscal_year,
        SUM(volume_lakh) AS rct_total_vol_lakh,
        SUM(value_crore) AS rct_total_val_crore
    FROM v_monthly_payments_extended
    WHERE metric_code = 'retail_credit_transfers_all'
    GROUP BY fiscal_year
),
rails AS (
    SELECT
        fiscal_year,
        metric_code,
        instrument_name,
        has_rbi_equivalent,
        COUNT(*) AS total_rows_in_fy,
        COUNT(volume_lakh) AS non_null_vol_months,
        COUNT(value_crore) AS non_null_val_months,
        SUM(volume_lakh) AS vol_lakh,
        SUM(value_crore) AS val_crore
    FROM v_monthly_payments_extended
    WHERE category = 'Retail Credit Transfers'
      AND is_subtotal = 0
      AND is_subset = 0
    GROUP BY fiscal_year, metric_code, instrument_name, has_rbi_equivalent
)
SELECT
    r.fiscal_year,
    r.metric_code,
    r.instrument_name,
    r.has_rbi_equivalent,
    r.total_rows_in_fy,
    r.non_null_vol_months,
    r.non_null_val_months,
    ROUND(r.vol_lakh, 4) AS vol_lakh,
    ROUND(r.val_crore, 2) AS val_crore,
    ROUND((r.vol_lakh / NULLIF(t.rct_total_vol_lakh, 0)) * 100.0, 2) AS rail_vol_share_pct,
    ROUND((r.val_crore / NULLIF(t.rct_total_val_crore, 0)) * 100.0, 2) AS rail_val_share_pct,
    ROUND((r.val_crore * 100.0) / NULLIF(r.vol_lakh, 0), 2) AS avg_ticket_size_inr
FROM rails AS r
JOIN rct_totals AS t
  ON r.fiscal_year = t.fiscal_year
ORDER BY r.fiscal_year, COALESCE(r.vol_lakh, -1.0) DESC, r.metric_code;


WITH rct_oct AS (
    SELECT
        volume_lakh AS rct_total_vol_lakh,
        value_crore AS rct_total_val_crore
    FROM v_monthly_payments_extended
    WHERE report_month = '2026-10-01'
      AND metric_code = 'retail_credit_transfers_all'
)
SELECT
    e.report_month,
    e.metric_code,
    e.instrument_name,
    e.rbi_item_code,
    ROUND(e.volume_lakh, 4) AS vol_lakh,
    ROUND(e.value_crore, 2) AS val_crore,
    ROUND((e.volume_lakh / NULLIF(t.rct_total_vol_lakh, 0)) * 100.0, 2) AS rail_vol_share_pct,
    ROUND((e.value_crore / NULLIF(t.rct_total_val_crore, 0)) * 100.0, 2) AS rail_val_share_pct,
    ROUND((e.value_crore * 100.0) / NULLIF(e.volume_lakh, 0), 2) AS avg_ticket_size_inr,
    e.report_release,
    e.is_provisional
FROM v_monthly_payments_extended AS e
CROSS JOIN rct_oct AS t
WHERE e.report_month = '2026-10-01'
  AND e.category = 'Retail Credit Transfers'
  AND e.is_subtotal = 0
  AND e.is_subset = 0
ORDER BY e.volume_lakh DESC;


WITH inf AS (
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
    WHERE item_code IN ('3', '3.1', '3.2', '4', '5', '6', '7')
    GROUP BY item_code, item_name, is_subtotal
),
pos_ref AS (
    SELECT
        MAX(CASE WHEN item_code = '5' THEN oct2025_lakh END) AS pos_oct2025_lakh,
        MAX(CASE WHEN item_code = '5' THEN oct2026_lakh END) AS pos_oct2026_lakh
    FROM inf
)
SELECT
    i.item_code,
    i.item_name,
    i.is_subtotal,
    ROUND(i.sep2025_lakh, 4) AS sep2025_lakh,
    ROUND(i.oct2025_lakh, 4) AS oct2025_lakh,
    ROUND(i.mar2026_lakh, 4) AS mar2026_lakh,
    ROUND(i.aug2026_lakh, 4) AS aug2026_lakh,
    ROUND(i.sep2026_lakh, 4) AS sep2026_lakh,
    ROUND(i.oct2026_lakh, 4) AS oct2026_lakh,
    ROUND(i.oct2026_lakh - i.oct2025_lakh, 4) AS oct_yoy_change_lakh,
    ROUND(((i.oct2026_lakh - i.oct2025_lakh) / NULLIF(i.oct2025_lakh, 0)) * 100.0, 2) AS oct_yoy_pct,
    ROUND(((i.sep2026_lakh - i.sep2025_lakh) / NULLIF(i.sep2025_lakh, 0)) * 100.0, 2) AS sep_yoy_pct,
    CASE
        WHEN i.item_code IN ('6', '7')
        THEN ROUND(i.oct2026_lakh / NULLIF(p.pos_oct2026_lakh, 0), 2)
        ELSE NULL
    END AS oct2026_ratio_to_pos_terminals,
    i.is_provisional
FROM inf AS i
CROSS JOIN pos_ref AS p
ORDER BY i.item_code;


WITH fr AS (
    SELECT
        report_month,
        fiscal_year,
        month_label_corrected,
        label_was_corrected,
        fraud_volume_lakh,
        fraud_value_crore,
        (fraud_value_crore * 100.0) / NULLIF(fraud_volume_lakh, 0) AS avg_fraud_value_inr,
        LAG(fraud_volume_lakh, 12) OVER (ORDER BY report_month) AS prev_12m_vol,
        LAG(fraud_value_crore, 12) OVER (ORDER BY report_month) AS prev_12m_val,
        COUNT(*) OVER (ORDER BY report_month ROWS BETWEEN 5 PRECEDING AND CURRENT ROW) AS w6_cnt,
        AVG(fraud_volume_lakh) OVER (ORDER BY report_month ROWS BETWEEN 5 PRECEDING AND CURRENT ROW) AS roll6_vol_lakh,
        AVG(fraud_value_crore) OVER (ORDER BY report_month ROWS BETWEEN 5 PRECEDING AND CURRENT ROW) AS roll6_val_crore,
        is_provisional
    FROM v_rbi_latest_frauds
)
SELECT
    report_month,
    fiscal_year,
    month_label_corrected,
    ROUND(fraud_volume_lakh, 4) AS fraud_volume_lakh,
    ROUND(fraud_value_crore, 2) AS fraud_value_crore,
    ROUND(avg_fraud_value_inr, 2) AS avg_fraud_value_inr,
    ROUND(((fraud_volume_lakh - prev_12m_vol) / NULLIF(prev_12m_vol, 0)) * 100.0, 2) AS yoy_fraud_vol_pct,
    ROUND(((fraud_value_crore - prev_12m_val) / NULLIF(prev_12m_val, 0)) * 100.0, 2) AS yoy_fraud_val_pct,
    CASE WHEN w6_cnt = 6 THEN ROUND(roll6_vol_lakh, 4) ELSE NULL END AS rolling_6m_vol_lakh,
    CASE WHEN w6_cnt = 6 THEN ROUND(roll6_val_crore, 2) ELSE NULL END AS rolling_6m_val_crore,
    label_was_corrected,
    is_provisional
FROM fr
ORDER BY report_month;


SELECT
    fiscal_year,
    COUNT(*) AS months_covered,
    MIN(report_month) AS start_month,
    MAX(report_month) AS end_month,
    ROUND(SUM(fraud_volume_lakh), 4) AS total_fraud_vol_lakh,
    ROUND(SUM(fraud_value_crore), 2) AS total_fraud_val_crore,
    ROUND((SUM(fraud_value_crore) * 100.0) / NULLIF(SUM(fraud_volume_lakh), 0), 2) AS weighted_avg_fraud_value_inr,
    CASE
        WHEN COUNT(*) = 12 THEN 'Complete FY (12m)'
        ELSE 'Partial FY (' || COUNT(*) || 'm)'
    END AS period_completeness_note,
    MAX(is_provisional) AS is_provisional
FROM v_rbi_latest_frauds
GROUP BY fiscal_year
ORDER BY fiscal_year;


WITH ind AS (
    SELECT
        report_month,
        fiscal_year,
        month_label_corrected,
        one_in_x_fraudulent,
        fts_raw,
        fts_bps,
        LAG(one_in_x_fraudulent, 12) OVER (ORDER BY report_month) AS prev_12m_one_in_x,
        LAG(fts_bps, 12) OVER (ORDER BY report_month) AS prev_12m_fts_bps,
        label_was_corrected,
        is_provisional
    FROM v_rbi_latest_frauds
)
SELECT
    report_month,
    fiscal_year,
    month_label_corrected,
    ROUND(one_in_x_fraudulent, 2) AS one_in_x_fraudulent,
    fts_raw,
    ROUND(fts_bps, 3) AS fts_bps,
    ROUND(one_in_x_fraudulent - prev_12m_one_in_x, 2) AS yoy_one_in_x_change,
    ROUND(fts_bps - prev_12m_fts_bps, 3) AS yoy_fts_bps_change,
    label_was_corrected,
    is_provisional
FROM ind
ORDER BY report_month;

