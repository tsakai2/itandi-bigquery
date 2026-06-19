-- View: itandi-data.team_corporate_planning.dango_keiyaku_for_scalebase

/*契約レコードを契約期間分単月データに加工しながら、月額費用を出す*/
WITH date_data AS
(
  SELECT *
  FROM UNNEST(GENERATE_DATE_ARRAY(
  "2015-01-01", 
  DATE_ADD(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL 1 YEAR), INTERVAL 1 MONTH)) AS year_month --今日から1年後まで

)
 -- 開始月のみ日割り月額を優先して合算（経営企画で正しく見るため）
SELECT DISTINCT
      db_name,
      year_month,
      company_id,
      product_code,
      SUM(MRR) AS MRR,
      SUM( 
        CASE 
          WHEN start_month = year_month AND MRR_daily_cost != 0 
          THEN MRR_daily_cost 
          ELSE MRR END) AS Monthly_cost
FROM
 ( -- 契約contractごとにgroupbyをして、MRRと日割り月額を集計
    SELECT DISTINCT
      db_name,
      year_month,
      start_month,
      company_id,
      contract_id,
      product_code,
      MRR,
      MRR_daily_cost
    FROM
    (  -- contract*契約年月分のデータにする、MRRと日割り月額を出しておく。
      SELECT DISTINCT
        db_name,
        DATE_TRUNC(start_date,MONTH) as start_month,
        year_month,
        company_id,
        contract_id,
        product_code,
        SUM(MRR) AS MRR,
        SUM(MRR_daily_cost) AS MRR_daily_cost,
        CASE
          WHEN year_month BETWEEN DATE_TRUNC(start_date,MONTH) AND DATE_TRUNC(end_date,MONTH) THEN 1
          ELSE NULL END AS flag_of_contract_period,--契約期間の間の日付だけ（year_month）抽出できるようにするフラグ
      FROM `itandi-data.team_sales.normalized_keiyaku_dango`
      CROSS JOIN date_data
      WHERE sales_type IN (0,2,3) --費用タイプ：0無料、2日割り、3月額　（無料も抜かないと、契約なしみたいになるので抽出）
      GROUP BY 1,2,3,4,5,6,9 
    )
    WHERE flag_of_contract_period = 1
  )    
GROUP BY 1,2,3,4
ORDER BY 1,3,2;
