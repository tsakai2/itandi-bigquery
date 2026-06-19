-- View: itandi-data.team_corporate_planning.base_scalebase_contract_utilizationinfo

with base AS (
  SELECT
   '契約管理くん' AS db_name,
    DATE_TRUNC(DATE(b.availability_term_start_at, "Asia/Tokyo"), MONTH) AS year_month,
    co.customer_id AS company_id,
    cu.optional_id AS company_master_id,
    cu.name AS company_name,
    cu.address_number AS zipcode,
    cu.prefecture AS address,
    ca.product_optional_id AS product_code,
    --   初期費用
    SUM(
      CASE WHEN 
      ((ca.charge_item_type = 'ONE_TIME')
      ) THEN (b.subtotal_value - b.discount_amount_value) END) AS Initial_cost,
      --   初期費用のレベニューシェア  
    SUM(
      CASE WHEN
      ((ca.charge_item_type = 'ONE_TIME')
        AND (REGEXP_CONTAINS(ca.optional_id, r'C21|revFD3|PH|IThojyo|HM'))
      ) THEN (b.subtotal_value - b.discount_amount_value) END) AS revenue_share_Initial_cost,
      --   MRR（日割り考慮なし）
    SUM(
      CASE WHEN
      ((ca.charge_item_type = 'RECURRING')
        AND (b.usage_unit_id IS NULL)
      ) THEN (b.list_price_value - b.discount_amount_value) END) AS MRR,
      --   MRRのレベニューシェアの金額
    SUM(
      CASE WHEN 
      ((ca.charge_item_type = 'RECURRING')
        AND (REGEXP_CONTAINS(ca.optional_id, r'C21|revFD3|PH|IThojyo|HM'))
        AND (b.usage_unit_id IS NULL)
      ) THEN b.list_price_value END) AS revenue_share_MRR,
      --   MRRの日割りのみの金額
    SUM(
      CASE WHEN
      ((ca.charge_item_type = 'RECURRING')
        AND (b.is_daily_rated = TRUE)
        AND (b.usage_unit_id IS NULL)
      ) THEN (b.subtotal_value - b.discount_amount_value) END) AS MRR_daily_cost,
      --   MRRのレベニューシェアの日割り
    SUM(
      CASE WHEN 
      ((ca.charge_item_type = 'RECURRING')
        AND (b.is_daily_rated = TRUE)
        AND (REGEXP_CONTAINS(ca.optional_id, r'C21|revFD3|PH|IThojyo|HM'))
        AND (b.usage_unit_id IS NULL)
      ) THEN (b.subtotal_value - b.discount_amount_value)END) AS revenue_share_MRR_daily_cost,
      --   日割りを考慮したMRR (ディスカウント後の金額）→実際の売上になる月額費用
    SUM(
      CASE WHEN 
      ((ca.charge_item_type = 'RECURRING')
        AND (b.usage_unit_id IS NULL)
      ) THEN (b.subtotal_value - b.discount_amount_value) END) AS Monthly_cost,
      --   日割りを考慮したMRRのレベニューシェア→実際の売上になる月額費用のレベニューシェアのみ
    SUM(
      CASE WHEN 
      ((ca.charge_item_type = 'RECURRING')
        AND (REGEXP_CONTAINS(ca.optional_id, r'C21|revFD3|PH|IThojyo|HM'))
        AND (b.usage_unit_id IS NULL)
      ) THEN (b.subtotal_value - b.discount_amount_value) END) AS revenue_share_Monthly_cost,   
       --   従量課金の金額
    SUM(
      CASE WHEN
      ((ca.charge_item_type = 'RECURRING')
        AND b.usage_unit_id IS NOT NULL -- 従量課金のみ抽出
      ) THEN b.list_price_value END) AS usage_MRR,

  
  FROM
  `itandi-data.team_corporate_planning.base_contract_unionall` AS b
  LEFT JOIN `itandi-data.raw_scalebase.contract` AS co ON co.id = b.contract_id AND co.contract_charge_item_id = b.contract_charge_item_id
  LEFT JOIN `itandi-data.wh_master_data.scalebase_nomalized_customer` AS cu ON cu.id = co.customer_id
   -- 補完したIDを使ってcatalogと結合
  LEFT JOIN `itandi-data.raw_scalebase.catalog` AS ca ON ca.catalog_charge_item_id = b.adjusted_catalog_charge_item_id
  GROUP BY
    1,2,3,4,5,6,7,8
),



-- IKCの従量課金がKT扱いなので修正するCTE
base2 AS (
  SELECT
    *,
    MAX(IF(product_code = 'IKC', 1, 0)) OVER (PARTITION BY year_month, company_id) AS has_ikc
  FROM base
),

base_add AS 
(SELECT
   db_name,
   year_month,
   company_id,
   company_master_id,
   company_name,
   zipcode,
   address,
   CASE
     WHEN product_code = 'KT' AND has_ikc = 1 THEN 'IKC'
      ELSE product_code
    END AS product_code,
   SUM(Initial_cost) AS Initial_cost,
   SUM(revenue_share_Initial_cost) AS revenue_share_Initial_cost,
   SUM(MRR) AS MRR,
   SUM(revenue_share_MRR) AS revenue_share_MRR,
   SUM(MRR_daily_cost) AS MRR_daily_cost,
   SUM(revenue_share_MRR_daily_cost) AS revenue_share_MRR_daily_cost,
   SUM(Monthly_cost) AS Monthly_cost,
   SUM(revenue_share_Monthly_cost) AS revenue_share_Monthly_cost,
   SUM(usage_MRR) AS usage_MRR
  FROM base2
  GROUP BY 1,2,3,4,5,6,7,8
),

with_flags AS (
  SELECT
    base_add.*,
    -- フラグ判定
    CASE
      WHEN LAG(1) OVER 
      (PARTITION BY company_master_id, product_code ORDER BY year_month) IS NULL THEN 1 ELSE NULL END AS start_flag,
    CASE
      WHEN LEAD(1) OVER 
      (PARTITION BY company_master_id,product_code ORDER BY year_month) IS NULL THEN 1 ELSE NULL END AS churn_flag
  FROM base_add
)

SELECT
  db_name,
  year_month,
  company_id,
  company_master_id,
  company_name,
  zipcode,
  address,
  product_code,
  Initial_cost,
  IFNULL(revenue_share_Initial_cost,0)AS revenue_share_Initial_cost,
  IFNULL(MRR,0)AS MRR,
  IFNULL(revenue_share_MRR,0)AS revenue_share_MRR,
  MRR_daily_cost,
  IFNULL(revenue_share_MRR_daily_cost,0)AS revenue_share_MRR_daily_cost,
  Monthly_cost,
  IFNULL(revenue_share_Monthly_cost,0)AS revenue_share_Monthly_cost,
  usage_MRR,
  start_flag,
  NULL AS churn_flag,
  NULL AS churn_MRR,
  NULL AS churn_revenue_share_MRR
FROM
  with_flags
UNION ALL
-- churn_flagが立った翌月にレコードを作って、churnのMRRを繋げる
SELECT
  db_name,
  DATE_ADD(year_month, INTERVAL 1 MONTH) AS year_month,
  -- 翌月
  company_id,
  company_master_id,
  company_name,
  zipcode,
  address,
  product_code,
  NULL AS Initial_cost,
  NULL AS revenue_share_Initial_cost,
  NULL AS MRR,
  NULL AS revenue_share_MRR,
  NULL AS MRR_daily_cost,
  NULL AS revenue_share_MRR_daily_cost,
  NULL AS Monthly_cost,
  NULL AS revenue_share_Monthly_cost,
  NULL AS usage_MRR,
  NULL AS start_flag,
  churn_flag,
  MRR AS churn_MRR,
  -- 解約MRR
  revenue_share_MRR AS churn_revenue_share_MRR -- 解約MRRのレベニューシェア
FROM
  with_flags
WHERE
  churn_flag = 1
ORDER BY
  4,2 DESC


;
