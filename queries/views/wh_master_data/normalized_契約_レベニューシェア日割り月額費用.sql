-- View: itandi-data.wh_master_data.normalized_契約_レベニューシェア日割り月額費用

/*契約管理くん（イタンジ契約）：レベシェア日割り月額費用*/

SELECT DISTINCT
  db_name,
  DATE_TRUNC(start_date, MONTH) AS year_month,
  company_id,
  product_code,
  SUM(revenue_share_MRR_daily_cost) AS revenue_share_MRR_daily_cost,
      
FROM `team_sales.normalized_keiyaku_kanrikun_revenue_share`
WHERE sales_type = 2 --費用タイプ：日割り
GROUP BY 1,2,3,4
ORDER BY 1,3,2;
