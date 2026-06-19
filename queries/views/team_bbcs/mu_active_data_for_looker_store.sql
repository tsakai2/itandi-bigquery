-- View: itandi-data.team_bbcs.mu_active_data_for_looker_store
--
-- 【概要】
--   MU 活性データ（店舗単位）。Looker Studio 向け。
--   契約フラグ・MRR と HubSpot 会社情報・アクティブステージ・申込数を統合。
--
-- 【主な結合テーブル】
--   normalized_contract_utilizationInfo  : 契約フラグ・MRR（MU/MU_free）
--   normalized_hubspot_companies_unique_cmid_BB : HubSpot 会社情報
--   normalized_active_mu_stage         : Web 化率・アクティブステージ
--   normalized_mu_active_data          : 店舗単位の申込数・送客数
--
-- 【特殊運用】
--   リロケーション・ジャパン: 23511 → 23611 表示（インターナショナルと合併のため）

SELECT DISTINCT
  -- 契約管理くん・店舗情報
  ncu.year_month,
  ncu.company_id,
  CASE
    WHEN ncu.company_master_id = 23511 THEN 23611
    ELSE ncu.company_master_id
  END AS company_master_id,
  ncu.company_name,
  ncu.zipcode,
  ncu.address,
  ncu.Initial_cost,
  ncu.MRR,
  ncu.auth_id,
  ncu.store_name,
  ncu.start_flag,
  ncu.ongoing_flag,
  ncu.churn_flag,
  ncu.upsell_flag,
  ncu.downsell_flag,
  ncu.num,

  -- HubSpot: 会社情報
  hcm.hubspot_id,
  hcm.service_of_closing,
  hcm.prefecture,
  hcm.city,
  hcm.kyojuuyou_kanrikosu AS Management_number,
  hcm.mu_total_stores_managedrooms,
  hcm.sales_managedromms_ippan,
  hcm.range_of_managedrooms,
  hcm.member_of_bbcs,
  hds.member AS member_of_mu_sales,
  hcm.bb_team,
  hcm.biz_area,
  hcm.bb_area_team_option,
  hcm.bbteam_cs,
  hcm.bbteam_fs,
  hcm.fc,
  CASE
    WHEN hcm.fs_area = '関東' THEN '東日本'
    WHEN hcm.fs_area = '関西' THEN '西日本'
    ELSE NULL
  END AS fs_area,
  CASE
    WHEN hcm.date_of_start_mu IS NOT NULL THEN 1
    ELSE NULL
  END AS flag_mu,
  hcm.status_mu,
  hcm.date_of_closing_mu_yusho,
  hcm.date_of_closing_mu_musho,
  hcm.date_of_start_mu,
  hcm.date_of_churn_mu,
  hcm.date_closing_lost_comany_mu,
  hcm.mu_no_use,

  CASE
    WHEN DATE_TRUNC(hcm.date_of_start_mu, MONTH) <= ncu.year_month
    THEN DATE_DIFF(ncu.year_month, hcm.date_of_start_mu, MONTH) + 1
    ELSE NULL
  END AS usable_month,

  -- 会社単位: 管理戸数レンジ
  hcm.range_of_managedrooms_cs AS kanrikosu_range,
  hcm.num_range_of_managedrooms_cs AS kanrikosu_range_numbering,
  hcm.range_of_managedrooms AS kanrikosu_range_yojitsu,
  hcm.num_range_of_managedrooms AS kanrikosu_range_yojitsu_numbering,
  con.contract_type,

  -- 会社単位: アクティブステージ・申込数
  muac.stage AS active_stage_cm_before,
  muac.count_rooms,
  muac.count_stopped_rooms,
  muac.webratio,
  muac.count_rooms_except_ippan,
  muac.count_stopped_rooms_except_ippan,
  muac.webratio_except_ippan,
  muac.NEW_stage AS active_stage_cm,
  muac.soutei_mousihkomi,
  muac.soutei_mousihkomi_this_month,
  muac.base_active_mousihkomi,

  lastmonth_cm.stage AS last_month_active_stage_cm_before,
  lastmonth_cm.NEW_stage AS last_month_active_stage_cm,
  lastmonth_cm.cm_moushikomi AS last_month_moushikomi_cm,
  thismonth_cm.stage AS this_month_active_stage_cm_before,
  thismonth_cm.NEW_stage AS this_month_active_stage_cm,
  thismonth_cm.cm_moushikomi AS this_month_moushikomi_cm,
  room_cm.full_disclosure_cm,
  room_cm.disclosure_in_house_cm,
  room_cm.disclosure_specific_cm,
  m_cf_cm.flag_cf AS flag_cf_cm,

  -- 店舗単位: 利用状況
  mua.moushikomi,
  mua.not_canceled_moushikomi,
  mua.kojin_moushikomi,
  mua.houjin_moushikomi,
  mua.kojin_not_canceled_moushikomi,
  mua.houjin_not_canceled_moushikomi,
  mua.jisya,
  mua.tasya,
  mua.soukyaku,
  mua.kojin_soukyaku,
  mua.houjin_soukyaku,
  CASE
    WHEN mua.not_canceled_moushikomi > 0 THEN mua.soukyaku / mua.not_canceled_moushikomi
    ELSE NULL
  END AS soukyaku_ratio,
  m0_cm.flag_0_cm,
  m0.flag_0,

  -- 店舗単位: 前月・当月申込数
  lastmonth.moushikomi AS last_month_moushikomi,
  thismonth.moushikomi AS this_month_moushikomi,
  room.full_disclosure,
  room.disclosure_in_house,
  room.disclosure_specific,
  m_cf_st.flag_cf AS flag_cf_st,
  ws.count_rooms AS count_rooms_store,
  ws.count_stopped_rooms AS count_stopped_rooms_store,
  ws.webratio AS webratio_store

FROM (
  -- ============================================================
  -- ベースデータ: MU/MU_free 契約を会社×店舗単位に集約
  -- ============================================================
  SELECT DISTINCT
    con.year_month,
    con.company_id,
    con.company_master_id,
    con.company_name,
    con.zipcode,
    con.address,
    SUM(IFNULL(con.Initial_cost, 0)) AS Initial_cost,
    SUM(IFNULL(con.MRR, 0)) AS MRR,
    IFNULL(st.auth_id, 0) AS auth_id,
    st.store_name,
    MAX(con.start_flag) AS start_flag,
    MAX(con.ongoing_flag) AS ongoing_flag,
    MAX(con.churn_flag) AS churn_flag,
    MAX(con.upsell_flag) AS upsell_flag,
    MAX(con.downsell_flag) AS downsell_flag,
    ROW_NUMBER() OVER (
      PARTITION BY con.year_month, con.company_master_id
      ORDER BY con.year_month DESC
    ) AS num
  FROM `itandi-data.team_sales.normalized_contract_utilizationInfo` AS con
  LEFT JOIN `itandi-data.team_sales.normalized_active_mu_store` AS st
    ON st.company_master_id = con.company_master_id
  WHERE con.product_code IN ('MU', 'MU_free')
    AND con.year_month <= CURRENT_DATE('Japan')
  GROUP BY
    con.year_month,
    con.company_id,
    con.company_master_id,
    con.company_name,
    con.zipcode,
    con.address,
    auth_id,
    st.store_name
) AS ncu

-- ============================================================
-- 会社単位: HubSpot 会社情報（ユニーク）
-- ============================================================
LEFT JOIN (
  SELECT *,
    CASE
      WHEN company_master_id = 23611 THEN 23511
      ELSE company_master_id
    END AS company_master_id1
  FROM `itandi-data.team_sales.normalized_hubspot_companies_unique_cmid_BB`
) AS hcm ON hcm.company_master_id1 = ncu.company_master_id

-- ============================================================
-- セールス取引情報（最新のクロージング担当者）
-- ============================================================
LEFT OUTER JOIN (
  SELECT *
  FROM (
    SELECT DISTINCT
      company_id,
      company_master_id,
      member,
      ROW_NUMBER() OVER (PARTITION BY company_id ORDER BY date DESC) AS num
    FROM `team_sales.sales_dataportal_MU_cached`
    WHERE closing_count >= 1
  )
  WHERE num = 1
) AS hds ON hcm.company_master_id = hds.company_master_id

-- ============================================================
-- 会社単位: 先月のアクティブステージ
-- ============================================================
LEFT JOIN (
  SELECT DISTINCT
    company_master_id,
    stage,
    NEW_stage,
    cm_moushikomi
  FROM `itandi-data.team_sales.normalized_active_mu_stage`
  WHERE year_month = DATE_SUB(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL 1 MONTH)
  ORDER BY 1
) AS lastmonth_cm ON lastmonth_cm.company_master_id = ncu.company_master_id

-- ============================================================
-- 会社単位: 当月のアクティブステージ
-- ============================================================
LEFT JOIN (
  SELECT DISTINCT
    company_master_id,
    stage,
    NEW_stage,
    cm_moushikomi
  FROM `itandi-data.team_sales.normalized_active_mu_stage`
  WHERE year_month = DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH)
  ORDER BY 1
) AS thismonth_cm ON thismonth_cm.company_master_id = ncu.company_master_id

-- ============================================================
-- 会社単位: 申込数・送客数・Web化率・ステージ
-- ============================================================
LEFT JOIN `itandi-data.team_sales.normalized_active_mu_stage` AS muac
  ON muac.company_master_id = ncu.company_master_id
  AND muac.year_month = ncu.year_month

-- ============================================================
-- 会社単位: 累計申込 0 件フラグ
-- ============================================================
LEFT JOIN (
  SELECT DISTINCT
    company_master_id,
    1 AS flag_0_cm,
    SUM(moushikomi) AS sum_moushikomi
  FROM `itandi-data.team_bbcs.normalized_mu_active_data`
  GROUP BY 1, 2
  HAVING sum_moushikomi = 0
) AS m0_cm ON m0_cm.company_master_id = ncu.company_master_id

-- ============================================================
-- 店舗単位: 申込数・送客数
-- ============================================================
LEFT JOIN `itandi-data.team_bbcs.normalized_mu_active_data` AS mua
  ON mua.company_master_id = ncu.company_master_id
  AND mua.year_month = ncu.year_month
  AND mua.auth_id = ncu.auth_id

-- ============================================================
-- 店舗単位: 累計申込 0 件フラグ
-- ============================================================
LEFT JOIN (
  SELECT DISTINCT
    company_master_id,
    auth_id,
    1 AS flag_0,
    SUM(moushikomi) AS sum_moushikomi
  FROM `itandi-data.team_bbcs.normalized_mu_active_data` AS m
  GROUP BY 1, 2, 3
  HAVING sum_moushikomi = 0
) AS m0 ON m0.company_master_id = ncu.company_master_id AND m0.auth_id = ncu.auth_id

-- ============================================================
-- 店舗単位: 先月の申込数
-- ============================================================
LEFT JOIN (
  SELECT
    company_master_id,
    auth_id,
    SUM(moushikomi) AS moushikomi
  FROM `itandi-data.team_bbcs.normalized_mu_active_data`
  WHERE year_month = DATE_SUB(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL 1 MONTH)
  GROUP BY company_master_id, auth_id
) AS lastmonth ON lastmonth.company_master_id = ncu.company_master_id AND lastmonth.auth_id = ncu.auth_id

-- ============================================================
-- 店舗単位: 当月の申込数
-- ============================================================
LEFT JOIN (
  SELECT
    company_master_id,
    auth_id,
    SUM(moushikomi) AS moushikomi
  FROM `itandi-data.team_bbcs.normalized_mu_active_data`
  WHERE year_month = DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH)
  GROUP BY company_master_id, auth_id
) AS thismonth ON thismonth.company_master_id = ncu.company_master_id AND thismonth.auth_id = ncu.auth_id

-- ============================================================
-- 会社単位: 契約形態
-- ============================================================
LEFT JOIN `itandi-data.team_sales.normalized_active_mu_contract_type` AS con
  ON con.company_master_id = ncu.company_master_id

-- ============================================================
-- 会社単位: 募集物件数
-- ============================================================
LEFT JOIN (
  SELECT
    company_master_id,
    SUM(full_disclosure) AS full_disclosure_cm,
    SUM(disclosure_in_house) AS disclosure_in_house_cm,
    SUM(disclosure_specific) AS disclosure_specific_cm
  FROM `wh_master_data.normalized_bkcs_申込可能な公開範囲別物件数_cached`
  GROUP BY 1
) AS room_cm ON room_cm.company_master_id = ncu.company_master_id

-- ============================================================
-- 店舗単位: 募集物件数
-- ============================================================
LEFT JOIN (
  SELECT
    company_master_id,
    auth_id,
    SUM(full_disclosure) AS full_disclosure,
    SUM(disclosure_in_house) AS disclosure_in_house,
    SUM(disclosure_specific) AS disclosure_specific
  FROM `wh_master_data.normalized_bkcs_申込可能な公開範囲別物件数_cached`
  GROUP BY 1, 2
) AS room ON room.company_master_id = ncu.company_master_id AND room.auth_id = ncu.auth_id

-- ============================================================
-- 会社単位: CF制前導入済で申込あり → CF制後申込 0 フラグ
-- ============================================================
LEFT JOIN (
  SELECT DISTINCT
    before_cf.company_master_id,
    1 AS flag_cf
  FROM (
    SELECT DISTINCT
      company_master_id,
      SUM(moushikomi) AS sum_moushikomi
    FROM `itandi-data.team_bbcs.normalized_mu_active_data` AS m
    WHERE mu_start_date < '2023-06-01' AND year_month < '2023-06-01'
    GROUP BY 1
    HAVING sum_moushikomi >= 1
  ) AS before_cf
  INNER JOIN (
    SELECT DISTINCT
      company_master_id,
      SUM(moushikomi) AS sum_moushikomi
    FROM `itandi-data.team_bbcs.normalized_mu_active_data`
    WHERE mu_start_date < '2023-06-01' AND year_month >= '2023-06-01'
    GROUP BY 1
    HAVING sum_moushikomi = 0 OR sum_moushikomi IS NULL
  ) AS after_cf ON before_cf.company_master_id = after_cf.company_master_id
) AS m_cf_cm ON m_cf_cm.company_master_id = ncu.company_master_id

-- ============================================================
-- 店舗単位: CF制前導入済で申込あり → CF制後申込 0 フラグ
-- ============================================================
LEFT JOIN (
  SELECT DISTINCT
    before_cf.company_master_id,
    before_cf.auth_id,
    1 AS flag_cf
  FROM (
    SELECT DISTINCT
      company_master_id,
      auth_id,
      SUM(moushikomi) AS sum_moushikomi
    FROM `itandi-data.team_bbcs.normalized_mu_active_data`
    WHERE mu_start_date < '2023-06-01' AND year_month < '2023-06-01'
    GROUP BY 1, 2
    HAVING sum_moushikomi >= 1
  ) AS before_cf
  INNER JOIN (
    SELECT DISTINCT
      company_master_id,
      auth_id,
      SUM(moushikomi) AS sum_moushikomi
    FROM `itandi-data.team_bbcs.normalized_mu_active_data`
    WHERE mu_start_date < '2023-06-01' AND year_month >= '2023-06-01'
    GROUP BY 1, 2
    HAVING sum_moushikomi = 0 OR sum_moushikomi IS NULL
  ) AS after_cf ON before_cf.company_master_id = after_cf.company_master_id AND before_cf.auth_id = after_cf.auth_id
) AS m_cf_st ON m_cf_st.company_master_id = ncu.company_master_id AND m_cf_st.auth_id = ncu.auth_id

-- ============================================================
-- 店舗単位: Web化率
-- ============================================================
LEFT JOIN `itandi-data.team_sales.normalized_active_mu_webratio_store` AS ws
  ON ws.company_master_id = ncu.company_master_id
  AND ws.auth_id = ncu.auth_id
  AND ws.year_month = ncu.year_month

WHERE ncu.year_month <= CURRENT_DATE('Asia/Tokyo')
ORDER BY 2, 1, 9 DESC;
