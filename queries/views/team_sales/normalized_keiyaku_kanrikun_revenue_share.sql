-- View: itandi-data.team_sales.normalized_keiyaku_kanrikun_revenue_share

/*イタンジ契約管理くん：レベシェアを取得していくためのクエリ*/

SELECT
  '契約管理くん' AS db_name,
  PARSE_DATE('%Y%m', rev.start_year_month) AS start_date,--契約開始日
  DATE_SUB(DATE_ADD(PARSE_DATE('%Y%m', rev.end_year_month), INTERVAL 1 MONTH), INTERVAL 1 DAY) AS end_date, -- `契約終了日
  c.company_id,--契約管理くんのcompany id
  cm.company_master_id,
  /*CASE
    WHEN so.mu_company_master_id IS NULL THEN cm.company_master_id
    ELSE so.company_master_id
    END AS company_master_id,*/ --company master id（特殊運用考慮）
  cm.name AS company_name,--会社名
  c.id AS contract_id,--契約ID
  i.product_code,--商品コード
  CASE 
   WHEN (rev.sales_type = 0 AND rev.start_year_month = rev.end_year_month AND DATE_DIFF(c.end_date,c.start_date,MONTH)>=1) OR (rev.sales_type) = 1 
   THEN 1 ELSE rev.sales_type 
   END AS sales_type,
  --  無料獲得の場合、初期費用で送金するが、その後の契約期間中は送金がない場合が存在するため修正
  CASE rev.sales_type
    WHEN 0 THEN '無料'
    WHEN 1 THEN '初期費用'
    WHEN 2 THEN '日割金額'
    WHEN 3 THEN '月額費用'
    WHEN 4 THEN '売上調整（月額）'
    WHEN 5 THEN '請求調整'
    WHEN 6 THEN '売上調整（初期）'
    WHEN 9 THEN 'その他'
  END AS sales_type_name,--売上種類内訳
  CASE 
    WHEN (rev.sales_type = 1) 
      OR (rev.sales_type = 0 AND rev.start_year_month = rev.end_year_month AND DATE_DIFF(c.end_date,c.start_date,MONTH)>=1) 
    THEN SAFE_MULTIPLY(IFNULL(rev.amount,0),rev.quantity) 
    ELSE 0 END AS revenue_share_Initial_cost,--初期費用
  --  無料獲得の場合、初期費用で送金するが、その後の契約期間中は送金がない場合が存在するため修正
  CASE 
    WHEN (rev.sales_type = 3) 
      OR (rev.sales_type = 0 AND rev.start_year_month = rev.end_year_month AND DATE_DIFF(c.end_date,c.start_date,MONTH)<1) 
      OR (rev.sales_type = 0 AND rev.start_year_month != rev.end_year_month) 
    THEN SAFE_MULTIPLY(IFNULL(rev.amount,0),rev.quantity) 
    ELSE 0 END AS revenue_share_MRR, --月額費用
  CASE
    WHEN rev.sales_type = 2 
    THEN SAFE_MULTIPLY(IFNULL(rev.amount,0),rev.quantity) 
    ELSE 0 END AS revenue_share_MRR_daily_cost,--月額費用（日割り）
  CASE
    WHEN rev.sales_type = 6 
    THEN SAFE_MULTIPLY(IFNULL(rev.amount,0),rev.quantity) 
    ELSE 0 END AS revenue_share_adjustment_Initial_cost, --初期費用（調整）
  CASE 
    WHEN rev.sales_type = 4 
    THEN SAFE_MULTIPLY(IFNULL(rev.amount,0),rev.quantity) 
    ELSE 0 END AS revenue_share_adjustment_MRR_cost,--月額費用（調整）

FROM `raw_keiyakukanri_db.contract_revenue_shares` AS rev
LEFT JOIN `raw_keiyakukanri_db.contracts` AS c ON c.id = rev.contract_id
LEFT JOIN `raw_keiyakukanri_db.items` AS i ON i.id = rev.item_id
LEFT JOIN `raw_keiyakukanri_db.companies` AS cm ON cm.id = c.company_id
-- 特殊運用を考慮する https://docs.google.com/spreadsheets/d/1LuggmSdibFBtrzRciUaNE2LchkJTSoOau0lucf2IVhg/edit#gid=0
/*LEFT JOIN 
    (
      SELECT *
      FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
      WHERE subject = 'BB'
    ) AS so ON so.mu_company_master_id = cm.company_master_id*/
  
WHERE rev.title NOT LIKE '%DN送金%'
  AND rev.title NOT LIKE '%NSK%'
  AND c.name != '削除'  
  AND c.name not like "%失注%"   
  AND c.name not like "%1円%"
  AND 
    (
      c.name not like "%解約%"
      OR 
      (c.name like "%解約%" AND IFNULL(rev.amount,0) >=10 ) ----契約名に「解約」が含まれていても単価があるものは集計対象にする（メモがわりに入ってる場合などあるため）
    )
  AND i.id != 126
  AND c.discarded_at IS NULL;
