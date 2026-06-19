-- View: itandi-data.wh_master_data.normalized_契約_レベニューシェア売上調整初期費用

/*契約管理くん（イタンジ契約）：レベシェア売上調整初期費用*/

SELECT DISTINCT
  db_name,
  DATE_TRUNC(start_date, MONTH) AS year_month,
  company_id,
  product_code,
  SUM(revenue_share_adjustment_Initial_cost) AS revenue_share_adjustment_Initial_cost,
      
FROM `team_sales.normalized_keiyaku_kanrikun_revenue_share`
WHERE sales_type = 6 --費用タイプ：売上調整初期費用
GROUP BY 1,2,3,4;
