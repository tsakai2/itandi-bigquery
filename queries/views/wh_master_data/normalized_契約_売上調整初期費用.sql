-- View: itandi-data.wh_master_data.normalized_契約_売上調整初期費用

/*契約管理くん（イタンジ契約）とダンゴネットの契約：売上調整（初期費用）*/

SELECT DISTINCT
  db_name,
  DATE_TRUNC(start_date, MONTH) AS year_month,
  company_id,
  product_code,
  SUM(adjustment_Initial_cost) AS adjustment_Initial_cost,
      
FROM `itandi-data.team_sales.normalized_contract`
WHERE sales_type = 6 --費用タイプ：売上調整（初期費用）
GROUP BY 1,2,3,4;
