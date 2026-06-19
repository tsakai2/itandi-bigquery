-- View: itandi-data.team_corporate_planning.主要KPI指標_NRR_プロダクト別
--
-- 【概要】
--   プロダクト別 NRR（Net Revenue Retention）の月次推移。
--   NRR = (当年MRR合計 / 前年MRR合計) × 100
--
-- 【計算ロジック】
--   MU_free は付帯売上（normalized_futai_details）を MRR として使用する。
--   ダンゴネット契約は除外（費用 0 のため NRR 計算に不適）。
--
-- 【NRR と GRR の違い】
--   NRR: 増額分も含めた当年 MRR を使用
--   GRR: LEAST(前年MRR, 当年MRR) で増額分をキャップ → 解約・減額のみを反映

WITH
-- ============================================================
-- 1. 1年前の MRR と当年の MRR を同じ会社・プロダクトで紐づける
-- ============================================================
base_data AS (
  SELECT
    DATE_ADD(curr.year_month, INTERVAL 1 YEAR) AS analysis_month,
    curr.product_code,
    curr.calculated_mrr                          AS prev_year_MRR,
    next_year.calculated_mrr                     AS current_year_MRR
  FROM `itandi-data.common.base_data_integrated_mrr` AS curr
  LEFT JOIN `itandi-data.common.base_data_integrated_mrr` AS next_year
    ON DATE_ADD(curr.year_month, INTERVAL 1 YEAR) = next_year.year_month
    AND curr.product_code = next_year.product_code
    AND (
      curr.company_master_id = next_year.company_master_id
      OR (curr.company_master_id IS NULL AND curr.company_name = next_year.company_name)
    )
  -- 分母が NULL または 0 の場合は NRR 計算不可のため除外
  WHERE curr.calculated_mrr > 0
),

-- ============================================================
-- 3. NRR を計算
-- ============================================================
nrr_calculation AS (
  SELECT
    analysis_month                                          AS year_month,
    product_code,
    SAFE_DIVIDE(SUM(IFNULL(current_year_MRR, 0)), SUM(prev_year_MRR)) * 100 AS NRR
  FROM base_data
  GROUP BY 1, 2
)

SELECT * FROM (
  SELECT * FROM nrr_calculation
  WHERE year_month <= CURRENT_DATE()
)
PIVOT (
  ANY_VALUE(NRR) AS NRR
  FOR product_code IN (
    'NC','IKS','FD3','BK','NK','NK_free','MU','MU_free','DK','kaketsuke','IRPA','RPA',
    'BB_keisai','BB_kakin','MUP','MUJ','KT','IKC','NSK','2S','IBS','PropoCloud'
  )
)
ORDER BY year_month DESC;
