-- View: itandi-data.wh_master_data.normalized_契約_日割り月額費用

/*契約管理くん（イタンジ契約）とダンゴネットの契約：日割り月額費用*/

SELECT DISTINCT
  db_name,
  DATE_TRUNC(start_date, MONTH) AS year_month,
  company_id,
  product_code,
  SUM(MRR_daily_cost) AS MRR_daily_cost,

FROM `itandi-data.team_sales.normalized_contract`
WHERE sales_type = 2 --費用タイプ：日割り月額費用
GROUP BY 1,2,3,4
ORDER BY 1,3,2;
