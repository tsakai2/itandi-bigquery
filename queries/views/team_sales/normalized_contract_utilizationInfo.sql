-- View: itandi-data.team_sales.normalized_contract_utilizationInfo
--
-- 【概要】
--   利用月別契約内容（新規・契約中・チャーン・アップセル・ダウンセル）。
--   team_sales.base_contract_utilizationInfo に依存。
--
-- 【フラグ説明】
--   start_flag     : 1 = 新規契約月（前月レコードなし）
--   ongoing_flag   : 1 = 契約継続中（MRR あり、チャーンなし）
--   churn_flag     : 1 = チャーン月
--   daily_flag     : 1 = 月内スタートあり（日割り発生）
--   upsell_flag    : 1 = 前月比 MRR 増加
--   downsell_flag  : 1 = 前月比 MRR 減少
--   nc_flag_upsell_company : NC 向け、初期費用 or MRR いずれかのアップセル社数

SELECT
  base.db_name,
  base.year_month,
  DATE_ADD(DATE_ADD(base.year_month, INTERVAL 1 MONTH), INTERVAL -1 DAY) AS last_year_month,
  base.company_id,
  SAFE_CAST(base.company_master_id AS INT64) AS company_master_id,
  base.company_name,
  base.zipcode,
  base.address,
  base.product_code,
  base.Initial_cost,
  base.MRR,
  base.MRR_daily_cost,
  base.Monthly_cost,
  base.usage_MRR,

  -- 月内スタートフラグ（日割りあり）
  CASE WHEN base.MRR_daily_cost IS NOT NULL THEN 1 ELSE NULL END          AS daily_flag,

  -- 新規フラグ
  base.start_flag,
  CASE WHEN base.start_flag IS NOT NULL THEN base.MRR            ELSE NULL END AS start_MRR,
  CASE WHEN base.start_flag IS NOT NULL THEN base.MRR_daily_cost ELSE NULL END AS start_MRR_daily,

  -- 契約継続中（MRR あり かつ チャーン月でない）
  CASE WHEN base.MRR IS NOT NULL AND base.churn_MRR IS NULL THEN 1 ELSE NULL END AS ongoing_flag,

  -- チャーン
  base.churn_flag,
  base.churn_MRR,

  -- アップセル（前月比 MRR 増加）
  CASE WHEN base.db_name NOT LIKE '%ハウスマート%' AND base.MRR > before_month.MRR
       THEN 1 ELSE NULL END                                                AS upsell_flag,
  CASE WHEN base.db_name NOT LIKE '%ハウスマート%' AND base.MRR > before_month.MRR
       THEN SAFE_SUBTRACT(base.MRR, before_month.MRR) ELSE NULL END        AS upsell_MRR,

  -- ダウンセル（前月比 MRR 減少）
  CASE WHEN base.db_name NOT LIKE '%ハウスマート%' AND base.MRR < before_month.MRR
       THEN 1 ELSE NULL END                                                AS downsell_flag,
  CASE WHEN base.db_name NOT LIKE '%ハウスマート%' AND base.MRR < before_month.MRR
       THEN SAFE_SUBTRACT(before_month.MRR, base.MRR) ELSE NULL END        AS downsell_MRR,

  -- NC 専用: 契約開始以外の初期費用 = アップセル扱い
  CASE WHEN base.db_name NOT LIKE '%ハウスマート%'
        AND base.start_flag IS NULL
        AND base.Initial_cost IS NOT NULL
       THEN 1 ELSE NULL END                                                AS upsell_nc_initial_cost_flag,
  CASE WHEN base.db_name NOT LIKE '%ハウスマート%'
        AND base.start_flag IS NULL
        AND base.Initial_cost IS NOT NULL
       THEN base.Initial_cost ELSE NULL END                                AS upsell_nc_initial_cost,
  CASE WHEN base.db_name NOT LIKE '%ハウスマート%'
        AND base.start_flag IS NOT NULL
        AND base.Initial_cost IS NOT NULL
       THEN base.Initial_cost ELSE NULL END                                AS start_nc_initial_cost,
  -- NC アップセル社数（初期費用 or MRR どちらかがアップセル）
  CASE WHEN base.db_name NOT LIKE '%ハウスマート%' AND base.MRR > before_month.MRR                                    THEN 1
       WHEN base.db_name NOT LIKE '%ハウスマート%' AND base.start_flag IS NULL AND base.Initial_cost IS NOT NULL THEN 1
       ELSE NULL END                                                       AS nc_flag_upsell_company,

  -- レベニューシェア
  base.revenue_share_Initial_cost,
  base.revenue_share_MRR,
  base.revenue_share_MRR_daily_cost,
  base.revenue_share_Monthly_cost,
  base.churn_revenue_share_MRR

FROM `itandi-data.team_sales.base_contract_utilizationInfo` AS base
-- 前月データを自己結合してアップセル・ダウンセル判定
LEFT JOIN `itandi-data.team_sales.base_contract_utilizationInfo` AS before_month
  ON DATE_ADD(base.year_month, INTERVAL -1 MONTH) = before_month.year_month
  AND base.company_master_id = before_month.company_master_id
  AND base.product_code      = before_month.product_code
ORDER BY 4, 1, 2 ASC;
