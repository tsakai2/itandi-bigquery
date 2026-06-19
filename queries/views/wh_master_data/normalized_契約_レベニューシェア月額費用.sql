-- View: itandi-data.wh_master_data.normalized_契約_レベニューシェア月額費用

/*契約管理くん（イタンジ契約）：レベシェア*/

WITH date_data AS
(
  SELECT *
  FROM UNNEST(GENERATE_DATE_ARRAY(
  "2015-01-01", 
  DATE_ADD(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL 1 YEAR), INTERVAL 1 MONTH)) AS year_month --今日から1年後まで

)
SELECT DISTINCT
  db_name,
  year_month,
  company_id,
  product_code,
  SUM(revenue_share_MRR) AS revenue_share_MRR,
  SUM(CASE WHEN start_month = year_month AND revenue_share_MRR_daily_cost != 0 THEN revenue_share_MRR_daily_cost ELSE revenue_share_MRR END) AS revenue_share_Monthly_cost
 
FROM
  (   -- 契約contractごとにgroupbyをして、MRRと日割り月額を集計
    SELECT DISTINCT
      db_name,
      year_month,
      start_month,
      company_id,
      contract_id,
      product_code,
      revenue_share_MRR,
      revenue_share_MRR_daily_cost
    FROM
    (  -- contract*契約年月分のデータにする、MRRと日割り月額を出しておく。
      SELECT DISTINCT
        db_name,
        DATE_TRUNC(start_date,MONTH) as start_month,
        year_month,
        company_id,
        contract_id,
        product_code,
        SUM(revenue_share_MRR) AS revenue_share_MRR,
        SUM(revenue_share_MRR_daily_cost) AS revenue_share_MRR_daily_cost,
        CASE
          WHEN year_month BETWEEN DATE_TRUNC(start_date,MONTH) AND DATE_TRUNC(end_date,MONTH) THEN 1
          ELSE NULL END AS flag_of_contract_period,--契約期間の間の日付だけ（year_month）抽出できるようにするフラグ
      FROM `team_sales.normalized_keiyaku_kanrikun_revenue_share`
      CROSS JOIN date_data
      WHERE sales_type IN (0,2,3)
      GROUP BY 1,2,3,4,5,6,9 
    )
    WHERE flag_of_contract_period = 1
  )    
GROUP BY 1,2,3,4
ORDER BY 1,3,2;
