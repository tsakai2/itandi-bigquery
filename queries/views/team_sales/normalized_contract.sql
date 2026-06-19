-- View: itandi-data.team_sales.normalized_contract

/*契約管理+ダンゴネット契約*/

WITH base AS
(
  SELECT * 
  FROM `itandi-data.team_sales.normalized_keiyaku_dango`
  UNION ALL

  SELECT *
  FROM `itandi-data.team_sales.normalized_keiyaku_kanrikun`
)

SELECT * 
FROM base
ORDER BY 2,7 ASC



;
