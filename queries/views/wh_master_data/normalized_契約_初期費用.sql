-- View: itandi-data.wh_master_data.normalized_契約_初期費用

/*契約管理くん（イタンジ契約）とダンゴネットの契約：初期費用*/

SELECT DISTINCT
  db_name,
  DATE_TRUNC(start_date, MONTH) AS year_month,
  company_id,
  product_code,
  SUM(Initial_cost) AS Initial_cost,

FROM `itandi-data.team_sales.normalized_contract`
WHERE sales_type = 1 --費用タイプ：初期費用
GROUP BY 1,2,3,4
ORDER BY 1,3,2;
