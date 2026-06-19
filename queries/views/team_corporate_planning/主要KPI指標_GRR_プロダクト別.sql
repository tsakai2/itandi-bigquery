-- View: itandi-data.team_corporate_planning.主要KPI指標_GRR_プロダクト別
--
-- 【概要】
--   プロダクト別 GRR（Gross Revenue Retention）の月次推移。
--   GRR = (前年 MRR のうち維持された金額の合計 / 前年 MRR 合計) × 100
--
-- 【NRR との違い】
--   NRR: 増額分も含めた当年 MRR を使用
--   GRR: LEAST(前年MRR, 当年MRR) で増額分をキャップ → 解約・減額のみを反映

WITH
-- ============================================================
-- 1. 1年前の MRR と当年の MRR を紐づけ（GRR 用）
-- ============================================================
base_data AS (
  SELECT
    DATE_ADD(curr.year_month, INTERVAL 1 YEAR) AS analysis_month,
    curr.product_code,
    curr.calculated_mrr                         AS prev_year_MRR,
    COALESCE(next_year.calculated_mrr, 0)        AS current_year_MRR,
    -- 【重要】GRR用のMRR計算：増額分を排除し、前年MRRを上限とする
    LEAST(curr.calculated_mrr, COALESCE(next_year.calculated_mrr, 0)) AS grr_contributed_mrr
  FROM `itandi-data.common.base_data_integrated_mrr` AS curr
  LEFT JOIN `itandi-data.common.base_data_integrated_mrr` AS next_year
    ON DATE_ADD(curr.year_month, INTERVAL 1 YEAR) = next_year.year_month
    AND curr.product_code = next_year.product_code
    AND (
      curr.company_master_id = next_year.company_master_id
      OR (curr.company_master_id IS NULL AND curr.company_name = next_year.company_name)
    )
  WHERE curr.calculated_mrr > 0
),

-- ============================================================
-- 3. GRR を計算
-- ============================================================
grr_calculation AS (
  SELECT
    analysis_month AS year_month,
    product_code,
    -- GRRの計算式：(解約・減額のみ考慮したMRR合計 / 前年MRR合計) * 100
    SAFE_DIVIDE(SUM(grr_contributed_mrr), SUM(prev_year_MRR)) * 100 AS GRR
  FROM base_data
  GROUP BY 1, 2
)

SELECT * FROM (
  SELECT * FROM grr_calculation
  WHERE year_month <= CURRENT_DATE()
)
PIVOT (
  ANY_VALUE(GRR) AS GRR
  FOR product_code IN (
    'NC','IKS','FD3','BK','NK','NK_free','MU','MU_free','DK','kaketsuke','IRPA','RPA',
    'BB_keisai','BB_kakin','MUP','MUJ','KT','IKC','NSK','2S','IBS','PropoCloud'
  )
)
ORDER BY year_month DESC;
