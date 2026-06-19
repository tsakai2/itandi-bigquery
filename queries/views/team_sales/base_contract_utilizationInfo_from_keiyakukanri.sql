-- View: itandi-data.team_sales.base_contract_utilizationInfo_from_keiyakukanri

--各月単位の契約状況
--契約期間の月別情報を抽出

/*イタンジ・ダンゴネットの契約とハウスマートをunion_allするためのwith区*/
WITH base_union_all_keiyaku_itandi_dango AS(
SELECT * 
FROM
  (
    WITH date_data AS
      (
        SELECT *
        FROM UNNEST(GENERATE_DATE_ARRAY(
        "2015-01-01", 
        DATE_ADD(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL 1 YEAR), INTERVAL 1 MONTH)) AS year_month --今日から1年後まで
      )

  /*ここから下はイタンジ・ダンゴネットの契約*/
  SELECT DISTINCT
    base.db_name,
    base.year_month,
    base.company_id,
    base.company_master_id,
    base.company_name,
    base.zipcode,
    base.address,
    base.product_code,
    Initial_cost.Initial_cost, --初期費用
    revenue_share_Initial_cost.revenue_share_Initial_cost,--初期費用レベシェア
    MRR.MRR,--月額費用
    revenue_share_MRR.revenue_share_MRR,--月額費用レベシェア
    MRR_daily_cost.MRR_daily_cost,--日割り月額費用
    revenue_share_MRR_daily_cost.revenue_share_MRR_daily_cost,--日割り月額費用レベシェア
    MRR.Monthly_cost, --日割り調整分月額費用
    revenue_share_MRR.revenue_share_Monthly_cost,--日割り調整分月額費用レベシェア
    churn.MRR_churn AS churn_MRR,--チャーン月額費用
    revenue_share_churn.revenue_share_MRR_churn AS revenue_share_churn_MRR,--チャーン月額費用レベシェア
    adjustment_Initial_cost.adjustment_Initial_cost, --売上調整（初期費用)
    revenue_share_adjustment_Initial_cost.revenue_share_adjustment_Initial_cost,--売上調整（初期費用)レベシェア
    adjustment_MRR_cost.adjustment_MRR_cost,--売上調整(月額費用)
    revenue_share_adjustment_MRR_cost.revenue_share_adjustment_MRR_cost,--売上調整(月額費用)レベシェア
    start.start_flag,--契約開始フラグ

  /*各企業の2015/1/1〜本日より1年後までのレコード　（これに対して、契約期間中・チャーン情報を名寄せして最後に不要な月レコード消せるようにwhere句指定）*/
  FROM  
    (
      SELECT DISTINCT
        db_name,
        year_month,
        company_id,
        company_master_id,
        company_name,
        product_code,
        zipcode,
        address,
      FROM `itandi-data.team_sales.normalized_contract` 
      CROSS JOIN date_data
      WHERE sales_type IN (0,1,2,3) 
      GROUP BY 1,2,3,4,5,6,7,8
    ) AS base

  /*初期費用*/
  LEFT JOIN `wh_master_data.normalized_契約_初期費用` AS Initial_cost
    ON Initial_cost.db_name = base.db_name
    AND Initial_cost.company_id = base.company_id 
    AND Initial_cost.product_code = base.product_code
    AND Initial_cost.year_month = base.year_month

  /*レベシェア初期費用*/
  LEFT JOIN `wh_master_data.normalized_契約_レベニューシェア初期費用` AS revenue_share_Initial_cost
    ON revenue_share_Initial_cost.db_name = base.db_name
    AND revenue_share_Initial_cost.company_id = base.company_id 
    AND revenue_share_Initial_cost.product_code = base.product_code
    AND revenue_share_Initial_cost.year_month = base.year_month

  /*月額費用・日割り込みの月額請求額,速報用に作成、contractごとに日割りがある月のみの日割りの値を優先して集計*/
  LEFT JOIN `wh_master_data.normalized_契約_月額費用` AS MRR
    ON base.year_month = MRR.year_month
    AND base.company_id = MRR.company_id
    AND base.product_code = MRR.product_code
    AND base.db_name = MRR.db_name

  /*レベシェア月額費用・日割り込みの月額請求額,速報用に作成、contractごとに日割りがある月のみの日割りの値を優先して集計*/
  LEFT JOIN `wh_master_data.normalized_契約_レベニューシェア月額費用` AS revenue_share_MRR
    ON base.year_month = revenue_share_MRR.year_month
    AND base.company_id = revenue_share_MRR.company_id
    AND base.product_code = revenue_share_MRR.product_code
    AND base.db_name = revenue_share_MRR.db_name

  /*日割り*/
  LEFT JOIN `wh_master_data.normalized_契約_日割り月額費用` AS MRR_daily_cost
    ON base.year_month = MRR_daily_cost.year_month
    AND base.company_id = MRR_daily_cost.company_id
    AND base.product_code = MRR_daily_cost.product_code
    AND base.db_name = MRR_daily_cost.db_name

  /*レベシェア日割り*/
  LEFT JOIN `wh_master_data.normalized_契約_レベニューシェア日割り月額費用` AS revenue_share_MRR_daily_cost
    ON base.year_month = revenue_share_MRR_daily_cost.year_month
    AND base.company_id = revenue_share_MRR_daily_cost.company_id
    AND base.product_code = revenue_share_MRR_daily_cost.product_code
    AND base.db_name = revenue_share_MRR_daily_cost.db_name

  /*売上調整(月額)*/
  LEFT JOIN `wh_master_data.normalized_契約_売上調整月額費用` AS adjustment_MRR_cost
    ON base.year_month = adjustment_MRR_cost.year_month
    AND base.company_id = adjustment_MRR_cost.company_id
    AND base.product_code = adjustment_MRR_cost.product_code
    AND base.db_name = adjustment_MRR_cost.db_name

  /*レベシェア売上調整(月額)*/
  LEFT JOIN `wh_master_data.normalized_契約_レベニューシェア売上調整月額費用` AS　revenue_share_adjustment_MRR_cost
    ON base.year_month = revenue_share_adjustment_MRR_cost.year_month
    AND base.company_id = revenue_share_adjustment_MRR_cost.company_id
    AND base.product_code = revenue_share_adjustment_MRR_cost.product_code
    AND base.db_name = revenue_share_adjustment_MRR_cost.db_name

  /*売上調整(初期)*/
  LEFT JOIN `wh_master_data.normalized_契約_売上調整初期費用` AS adjustment_Initial_cost
    ON base.year_month = adjustment_Initial_cost.year_month
    AND base.company_id = adjustment_Initial_cost.company_id
    AND base.product_code = adjustment_Initial_cost.product_code
    AND base.db_name =  adjustment_Initial_cost.db_name

  /*レベシェア売上調整(初期)*/
  LEFT JOIN `wh_master_data.normalized_契約_レベニューシェア売上調整初期費用` AS　revenue_share_adjustment_Initial_cost
    ON base.year_month = revenue_share_adjustment_Initial_cost.year_month
    AND base.company_id = revenue_share_adjustment_Initial_cost.company_id
    AND base.product_code = revenue_share_adjustment_Initial_cost.product_code
    AND base.db_name =  revenue_share_adjustment_Initial_cost.db_name

  /*チャーン*/
  LEFT JOIN `wh_master_data.normalized_契約_チャーン月額費用` AS churn
    ON churn.churn_year_month = base.year_month
    AND churn.company_id = base.company_id
    AND churn.product_code = base.product_code
    AND churn.db_name = base.db_name

  /*レベシェアチャーン*/
  LEFT JOIN `wh_master_data.normalized_契約_レベニューシェアチャーン月額費用`　AS revenue_share_churn
    ON revenue_share_churn.churn_year_month = base.year_month
    AND revenue_share_churn.company_id = base.company_id
    AND revenue_share_churn.product_code = base.product_code
    AND revenue_share_churn.db_name = base.db_name

  /*契約開始フラグ(月額費用で確認）*/
  LEFT JOIN
    ( 
      SELECT DISTINCT *
      FROM
        (
          SELECT DISTINCT
            db_name,
            CASE
              WHEN DATE_SUB(base.year_month,INTERVAL 1 MONTH) = before_year_month THEN NULL
              WHEN DATE_SUB(base.year_month,INTERVAL 1 MONTH) != before_year_month THEN 1
              WHEN before_year_month IS NULL AND base.year_month IS NOT NULL THEN 1
              ELSE NULL END AS start_flag,--year_monthを1ヶ月ずらして前月契約なければ契約開始月
            base.company_id,
            base.product_code,
            base.year_month,
          FROM
            (
              SELECT DISTINCT
                db_name,
                year_month,
                company_id,
                product_code,
                LAG (year_month, 1) OVER (PARTITION BY db_name,company_id,product_code ORDER BY year_month) AS before_year_month,
              FROM `wh_master_data.normalized_契約_月額費用`
            ) AS base
        )
      WHERE start_flag = 1
    ) AS start
    ON start.year_month = base.year_month
    AND start.company_id = base.company_id
    AND start.product_code = base.product_code
    AND start.db_name = base.db_name

  --契約期間中・チャーン月のみになるように条件指定
  WHERE Initial_cost.Initial_cost IS NOT NULL 
    OR MRR.MRR IS NOT NULL
    OR churn.MRR_churn IS NOT NULL
    OR MRR_daily_cost.MRR_daily_cost IS NOT NULL
    OR adjustment_Initial_cost.adjustment_Initial_cost IS NOT NULL
    OR adjustment_MRR_cost.adjustment_MRR_cost IS NOT NULL
  GROUP BY 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23
  ORDER BY 3,2,8 ASC
  )

/*ここから下はハウスマート契約（ハウスマートは元から単月*プロダクト**会社のデータのため、union allするためにカラムを合わせる*/
),base_union_all_keiyaku_housmart AS (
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
    NULL AS revenue_share_Initial_cost,
    MRR,
    NULL AS revenue_share_MRR,
    NULL AS MRR_daily_cost,
    NULL AS revenue_share_MRR_daily_cost,
    Monthly_cost,
    NULL AS revenue_share_Monthly_cost,
    MRR_churn AS churn_MRR,
    NULL AS revenue_share_churn_MRR,
    NULL AS adjustment_Initial_cost,
    NULL AS revenue_share_adjustment_Initial_cost,
    NULL AS adjustment_MRR_cost,
    NULL AS revenue_share_adjustment_MRR_cost,
    start_flag

  FROM `team_sales.normalized_keiyaku_housmart`
  
), base_union_all_finaly AS(
  SELECT * FROM base_union_all_keiyaku_itandi_dango UNION ALL
  SELECT * FROM base_union_all_keiyaku_housmart

)
  SELECT * FROM  base_union_all_finaly ORDER BY 3,1,2;
