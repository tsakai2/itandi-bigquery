-- View: itandi-data.team_sales.base_contract_utilizationInfo

with scalebase AS (
SELECT * FROM `itandi-data.team_sales.normalized_dango_for_scalebase` 
WHERE year_month >= '2026-01-01'
union all
SELECT * FROM  `itandi-data.team_corporate_planning.base_scalebase_contract_utilizationinfo` 
WHERE year_month >= '2026-01-01'
ORDER BY 4,5,8,2
),

keiyakukanri AS
(SELECT 
  db_name, 
  year_month, 
  CAST(company_id AS STRING)AS company_id,
  CAST(company_master_id AS STRING)AS company_master_id ,
  company_name, 
  zipcode, 
  address, 
  (CASE
     WHEN(product_code="BB_Free")THEN "BB_keisai"
     WHEN(product_code="BBシステム")THEN "BKK"
    WHEN (product_code = "MU" AND (MRR >= 1 OR churn_MRR >= 1)) THEN "MU"
    WHEN (product_code = "MU" AND (MRR <= 0 OR churn_MRR <= 0)) THEN "MU_free"
    WHEN (product_code = "NK" AND (MRR >= 1 OR churn_MRR >= 1)) THEN "NK"
    WHEN (product_code = "NK" AND (MRR <= 0 OR churn_MRR <= 0)) THEN "NK_free"
     WHEN(product_code="NC_kaikura")THEN "NC"
     WHEN(product_code="保証会社連携")THEN "hosho_renkei"
     WHEN(product_code IN ("駆けつけ","駆けつけ既存連携費","駆けつけ成約料"))THEN "kaketsuke"
  ELSE product_code END)AS product_code, 
 　NULLIF(sum(COALESCE(Initial_cost,0)-COALESCE(revenue_share_Initial_cost,0)
   　　+COALESCE(adjustment_Initial_cost,0) - COALESCE(revenue_share_adjustment_Initial_cost,0)),0)AS Initial_cost, 
 　-sum(COALESCE(revenue_share_Initial_cost,0) + COALESCE(revenue_share_adjustment_Initial_cost,0)) AS revenue_share_Initial_cost, 
 　sum(COALESCE(MRR,0) - COALESCE(revenue_share_MRR,0) + COALESCE(adjustment_MRR_cost,0) - COALESCE(revenue_share_adjustment_MRR_cost,0)) AS MRR, 
 　-sum(COALESCE(revenue_share_MRR,0) + COALESCE(revenue_share_adjustment_MRR_cost,0))AS revenue_share_MRR, 
 　NULLIF(sum(COALESCE(MRR_daily_cost,0) -COALESCE(revenue_share_MRR_daily_cost,0)),0)AS MRR_daily_cost , 
 　-sum(COALESCE(revenue_share_MRR_daily_cost,0))AS revenue_share_MRR_daily_cost, 
 　sum(COALESCE(Monthly_cost,0)-COALESCE(revenue_share_Monthly_cost,0)) AS Monthly_cost, 
 　-sum(COALESCE(revenue_share_Monthly_cost,0)) AS revenue_share_Monthly_cost,
 　0 AS　usage_MRR, 
 　start_flag,
　 (CASE WHEN churn_MRR IS NOT NULL THEN 1 ELSE NULL END )AS churn_flag,
 NULLIF(sum(COALESCE(churn_MRR,0) -  COALESCE(revenue_share_churn_MRR,0) ),0)AS churn_MRR, 
 NULLIF(-sum(COALESCE(revenue_share_churn_MRR,0)),0)AS churn_revenue_share_MRR, 

 FROM `itandi-data.team_sales.base_contract_utilizationInfo_from_keiyakukanri` 
 WHERE 
 year_month <="2025-12-31"
 GROUP BY 1,2,3,4,5,6,7,8,18,19
),


final AS
(SELECT
 *
 FROM scalebase
UNION ALL
SELECT
 *
 FROM keiyakukanri
)

SELECT 
*
FROM final
ORDER BY 4,5,8,2;
