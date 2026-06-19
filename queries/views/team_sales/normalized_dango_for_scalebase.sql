-- View: itandi-data.team_sales.normalized_dango_for_scalebase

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
    CAST(base.company_id AS STRING)AS company_id,
    CAST(base.company_master_id AS STRING)AS company_master_id ,
    base.company_name,
    base.zipcode,
    base.address,
    base.product_code,
    NULL AS Initial_cost, --初期費用
    0 AS revenue_share_Initial_cost,--初期費用レベシェア
    0 AS MRR,--月額費用
    0 AS revenue_share_MRR,--月額費用レベシェア
    NULL AS MRR_daily_cost,--日割り月額費用
    0 AS revenue_share_MRR_daily_cost,--日割り月額費用レベシェア
    0 AS Monthly_cost, --日割り調整分月額費用
    0 AS revenue_share_Monthly_cost,--日割り調整分月額費用レベシェア
    0 AS usage_MRR,--従量課金,
    start.start_flag,--契約開始フラグ
    (CASE WHEN churn.MRR_churn IS NOT NULL THEN 1 ELSE NULL END) AS churn_flag,
    churn.MRR_churn AS churn_MRR,--チャーン月額費用
    NULL AS churn_revenue_share_MRR,--チャーン月額費用レベシェア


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
      FROM `itandi-data.team_sales.normalized_keiyaku_dango`
      CROSS JOIN date_data
      WHERE sales_type IN (0,1,2,3) 
      GROUP BY 1,2,3,4,5,6,7,8
    ) AS base


  /*月額費用・日割り込みの月額請求額,速報用に作成、contractごとに日割りがある月のみの日割りの値を優先して集計*/
  LEFT JOIN `itandi-data.team_corporate_planning.dango_keiyaku_for_scalebase` AS MRR
    ON base.year_month = MRR.year_month
    AND base.company_id = MRR.company_id
    AND base.product_code = MRR.product_code
    AND base.db_name = MRR.db_name

  LEFT JOIN `itandi-data.team_corporate_planning.dango_churn_for_scalebase`AS churn
    ON churn.churn_year_month = base.year_month
    AND churn.company_id = base.company_id
    AND churn.product_code = base.product_code
    AND churn.db_name = base.db_name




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
              FROM  `itandi-data.team_corporate_planning.dango_keiyaku_for_scalebase`
            ) AS base
        )
      WHERE start_flag = 1
    ) AS start
    ON start.year_month = base.year_month
    AND start.company_id = base.company_id
    AND start.product_code = base.product_code
    AND start.db_name = base.db_name

  WHERE  MRR.MRR IS NOT NULL
       OR churn.MRR_churn IS NOT NULL
  GROUP BY 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21
  ORDER BY 3,2,8 ASC
  ))

  SELECT * FROM base_union_all_keiyaku_itandi_dango 
  WHERE year_month >= "2022-09-01"


;
