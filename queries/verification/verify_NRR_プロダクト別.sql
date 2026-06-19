-- 検証クエリ: 主要KPI指標_NRR_プロダクト別
-- SAFE_DIVIDE追加 + 共通ビュー化の検証

-- 既存ビュー → 新SQL の差分
SELECT * FROM `itandi-data.team_corporate_planning.主要KPI指標_NRR_プロダクト別`
EXCEPT DISTINCT
SELECT * FROM (
  WITH
  base_data AS (
    SELECT
      DATE_ADD(curr.year_month, INTERVAL 1 YEAR) AS analysis_month,
      curr.product_code,
      curr.calculated_mrr                          AS prev_year_MRR,
      next_year.calculated_mrr                     AS current_year_MRR
    FROM (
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
        AND base.year_month       = futai.nyukin_year_month
      WHERE base.db_name NOT LIKE '%ダンゴネット%'
    ) AS curr
    LEFT JOIN (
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
        AND base.year_month       = futai.nyukin_year_month
      WHERE base.db_name NOT LIKE '%ダンゴネット%'
    ) AS next_year
      ON DATE_ADD(curr.year_month, INTERVAL 1 YEAR) = next_year.year_month
      AND curr.product_code = next_year.product_code
      AND (
        curr.company_master_id = next_year.company_master_id
        OR (curr.company_master_id IS NULL AND curr.company_name = next_year.company_name)
      )
    WHERE curr.calculated_mrr > 0
  ),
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
  ORDER BY year_month DESC
);

-- 注意: SAFE_DIVIDE導入により、0除算が発生していた行はNULLに変わる可能性がある
-- 差分がある場合、それが0除算の修正によるものか確認が必要
