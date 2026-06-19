-- View: itandi-data.team_sales.スプシ連携_企画_BBアダプション管理
--
-- 【概要】
--   MU アダプション指標用のスプシ連携ビュー。
--   更新頻度: AM 7〜8:00/日、管理者: 熊野さん
--   対象: year_month >= 2024-11-01
--
-- 【スプシ URL】
--   https://docs.google.com/spreadsheets/d/193rUlnVM8oWBN7_6QToUgauIqTJX_vVo6LHsv9tAzJQ/edit
--
-- 【ビジネスロジック】
--   - 想定申込数: 管理戸数 × Web化率係数（100%: 0.025, 60%: 0.015, 30%: 0.0075）
--   - MU_free 契約があれば付帯フラグを立てる

WITH
-- ============================================================
-- アダプション指標ベースデータ
-- ============================================================
adaption AS (
  SELECT
    b.year_month,
    b.company_id,
    b.company_master_id,
    b.company_name,
    b.prefecture,
    b.bbteam_cs,
    b.bbteam_fs,
    b.residential_managedrooms,
    b.member_of_bbcs,
    b.date_of_close,
    b.date_of_start,
    b.Date_entered_stage_first_use,
    c.mu_total_stores_managedrooms,

    -- 想定申込数（Web 化率別）
    SAFE_MULTIPLY(IFNULL(IFNULL(c.mu_total_stores_managedrooms, b.residential_managedrooms), 0), 0.025) AS assumption_moushikomi_web100,
    SAFE_MULTIPLY(IFNULL(IFNULL(c.mu_total_stores_managedrooms, b.residential_managedrooms), 0), 0.015) AS assumption_moushikomi_web60,
    SUM(m.total_entry_count) AS total_entry_count,
    SAFE_MULTIPLY(IFNULL(IFNULL(c.mu_total_stores_managedrooms, b.residential_managedrooms), 0), 0.0075) AS assumption_moushikomi_web30,
    SUM(m.not_canceled_moushikomi) AS not_canceled_moushikomi,
    c.mu_no_use,

    -- MU 集計開始月
    DATE_TRUNC(COALESCE(b.mu_cs_startday, b.date_of_close), MONTH) AS date_of_totalling_day,
    DATE_ADD(DATE_TRUNC(COALESCE(b.mu_cs_startday, b.date_of_close), MONTH), INTERVAL 1 MONTH) AS date_of_totalling_day_after1month,
    DATE_ADD(DATE_TRUNC(COALESCE(b.mu_cs_startday, b.date_of_close), MONTH), INTERVAL 2 MONTH) AS date_of_totalling_day_after2month,
    c.status_mu,
    b.contracts_change_start_date
  FROM `itandi-data.team_sales.スプシ連携_企画_BBプロダクト導入状況` AS b
  LEFT JOIN `itandi-data.team_sales.normalized_companies` AS c
    ON b.company_id = c.hubspot_id
  LEFT JOIN `itandi-data.wh_master_data.normalized_mucs_申込数` AS m
    ON b.company_master_id = m.company_master_id
    AND b.year_month = m.year_month
  WHERE b.type = 'MU'
    AND b.year_month >= '2024-11-01'
  GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 19, 20, 21, 22, 23, 24
),

-- ============================================================
-- 付帯利用フラグ（MU_free = 付帯あり）
-- ============================================================
futai AS (
  SELECT
    con.year_month,
    con.company_master_id,
    con.product_code
  FROM `itandi-data.team_sales.normalized_contract_utilizationInfo` AS con
  WHERE con.product_code = 'MU_free'
),

-- ============================================================
-- 送客数（会社単位合計）
-- ============================================================
soukyaku AS (
  SELECT
    ac.year_month,
    ac.company_master_id,
    SUM(ac.soukyaku) AS soukyaku
  FROM `itandi-data.wh_master_data.normalized_mucs_送客数` AS ac
  GROUP BY 1, 2
)

SELECT
  a.* EXCEPT(
    date_of_totalling_day,
    date_of_totalling_day_after1month,
    date_of_totalling_day_after2month,
    status_mu,
    contracts_change_start_date
  ),
  f.product_code AS futai_flag,
  s.soukyaku,
  a.date_of_totalling_day,
  a.date_of_totalling_day_after1month,
  a.date_of_totalling_day_after2month,
  a.status_mu,
  a.contracts_change_start_date
FROM adaption AS a
LEFT JOIN futai AS f
  ON a.company_master_id = f.company_master_id
  AND a.year_month = f.year_month
LEFT JOIN soukyaku AS s
  ON a.company_master_id = s.company_master_id
  AND a.year_month = s.year_month
ORDER BY a.company_id, a.year_month;
