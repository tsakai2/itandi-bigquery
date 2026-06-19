-- View: itandi-data.common.base_data_integrated_mrr
--
-- 【概要】
--   NRR/GRR 計算用の契約データ + 付帯売上統合ビュー。
--   MU_free は付帯売上を MRR として使用する。
--
-- 【出力カラム】
--   base.* + calculated_mrr (MU_free の場合は付帯売上、それ以外は MRR)
--
-- 【除外条件】
--   ダンゴネット契約は除外（費用 0 のため NRR/GRR 計算に不適）

CREATE OR REPLACE VIEW `itandi-data.common.base_data_integrated_mrr` AS
SELECT
  base.*,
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
  AND base.year_month = futai.nyukin_year_month
WHERE base.db_name NOT LIKE '%ダンゴネット%';
