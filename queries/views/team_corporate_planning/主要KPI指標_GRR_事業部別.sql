-- View: itandi-data.team_corporate_planning.主要KPI指標_GRR_事業部別
--
-- 【概要】
--   事業部別 GRR（Gross Revenue Retention）の月次推移。
--   GRR = (LEAST(前年MRR, 当年MRR) の合計 / 前年 MRR 合計) × 100
--
-- 【product_group マッピング】（NRR 事業部別と NSK の扱いが異なる点に注意）
--   賃貸仲介支援 : NC, IKS, FD3, BB_kakin
--   賃貸募集支援 : BK, NK, MU, MU_free, MUJ, MUP, DK, IRPA, RPA, BKK, SSO
--   賃貸管理支援 : IKC, KT          ← NRR は NSK を含む、GRR は含まない
--   売買仲介支援 : 2S, IBS, PropoCloud, BBK
--   Other        : 上記以外
--
-- 【注意】
--   NRR_事業部別 vs GRR_事業部別 で NSK の product_group マッピングが不一致。

WITH
-- ============================================================
-- 1. 契約データに事業部グループと付帯売上を統合
-- ============================================================
base_data_integrated AS (
  SELECT
    base.*,
    CASE
      WHEN base.product_code IN ('NC', 'IKS', 'FD3', 'BB_kakin')                               THEN '賃貸仲介支援'
      WHEN base.product_code IN ('BK', 'NK', 'MU', 'MU_free', 'MUJ', 'MUP', 'DK', 'IRPA', 'RPA', 'BKK', 'SSO') THEN '賃貸募集支援'
      WHEN base.product_code IN ('IKC', 'KT')                                                  THEN '賃貸管理支援'
      WHEN base.product_code IN ('2S', 'IBS', 'PropoCloud', 'BBK')                             THEN '売買仲介支援'
      ELSE 'Other'
    END AS product_group,
    CASE
      WHEN base.product_code = 'MU_free' THEN COALESCE(futai.total_futai_revenue, 0)
      ELSE base.MRR
    END AS calculated_mrr
  FROM `itandi-data.team_sales.base_contract_utilizationInfo` AS base
  LEFT JOIN (
    SELECT
      CAST(company_master_id AS STRING) AS company_master_id,
      nyukin_year_month,
      SUM(revenue_amount) AS total_futai_revenue
    FROM `itandi-data.team_corporate_planning.normalized_futai_details`
    GROUP BY 1, 2
  ) AS futai
    ON base.company_master_id = futai.company_master_id
    AND base.year_month       = futai.nyukin_year_month
  WHERE base.db_name NOT LIKE '%ダンゴネット%'
),

-- ============================================================
-- 2. 1年前の MRR と当年の MRR を紐づけ
-- ============================================================
base_data AS (
  SELECT
    DATE_ADD(curr.year_month, INTERVAL 1 YEAR) AS analysis_month,
    curr.product_group,
    curr.product_code,
    curr.calculated_mrr                         AS prev_year_MRR,
    -- JOIN条件は product_code 単位で行う（GRRの原則：他プロダクトへの移行は維持とみなさない）
    LEAST(curr.calculated_mrr, COALESCE(next_year.calculated_mrr, 0)) AS grr_contributed_mrr
  FROM base_data_integrated AS curr
  LEFT JOIN base_data_integrated AS next_year
    ON DATE_ADD(curr.year_month, INTERVAL 1 YEAR) = next_year.year_month
    AND curr.product_code = next_year.product_code
    AND (
      curr.company_master_id = next_year.company_master_id
      OR (curr.company_master_id IS NULL AND curr.company_name = next_year.company_name)
    )
  WHERE curr.calculated_mrr > 0
),

-- ============================================================
-- 3. グループ別 GRR 集計
-- ============================================================
grr_by_group AS (
  SELECT
    analysis_month AS year_month,
    product_group,
    SUM(grr_contributed_mrr) AS sum_grr_mrr,
    SUM(prev_year_MRR)       AS sum_prev_mrr
  FROM base_data
  GROUP BY 1, 2

  UNION ALL

  -- ITANDI 全体（Other 除く）
  SELECT
    analysis_month AS year_month,
    'ITANDI全体'   AS product_group,
    SUM(grr_contributed_mrr) AS sum_grr_mrr,
    SUM(prev_year_MRR)       AS sum_prev_mrr
  FROM base_data
  WHERE product_group != 'Other'
  GROUP BY 1
),

-- ============================================================
-- 4. 最終計算
-- ============================================================
final_calculation AS (
  SELECT
    year_month,
    product_group,
    -- 0除算防止
    SAFE_DIVIDE(sum_grr_mrr, sum_prev_mrr) * 100 AS GRR
  FROM grr_by_group
)

SELECT * FROM (
  SELECT * FROM final_calculation
  WHERE year_month <= CURRENT_DATE()
)
PIVOT (
  ANY_VALUE(GRR) AS GRR
  FOR product_group IN ('賃貸仲介支援', '賃貸募集支援', '賃貸管理支援', '売買仲介支援', 'Other', 'ITANDI全体')
)
ORDER BY year_month DESC;
