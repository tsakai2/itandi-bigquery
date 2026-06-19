-- View: itandi-data.team_corporate_planning.dango_churn_for_scalebase

/*契約管理くん（イタンジ契約）とダンゴネットの契約：チャーン*/

-- 契約終了翌月=チャーン月
SELECT DISTINCT *
FROM
  (
    SELECT DISTINCT
      db_name,
      /*year_monthを1ヶ月ずらして翌月契約なければチャーン*/
      CASE 
        WHEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) = next_year_month THEN NULL --翌月のレコードあり = 契約中のためnull
        WHEN next_year_month IS NULL AND base.year_month <= CURRENT_DATE("Asia/Tokyo") THEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) --翌月のレコードなし、year_monthが本日より過去 = チャーン済み
        WHEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) != next_year_month THEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) --翌月のレコードなし = 翌月チャーン月
        WHEN base.year_month IS NOT NULL AND next_year_month IS NULL THEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) --翌月のレコードなし = 翌月チャーン月
        ELSE NULL END AS churn_year_month,
      base.company_id,
      base.product_code,
      /*churn_year_monthと同様条件でMRRも抽出*/
      CASE
        WHEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) = next_year_month THEN NULL
        WHEN next_mrr IS NULL AND base.year_month <= CURRENT_DATE("Asia/Tokyo") THEN MRR
        WHEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) != next_year_month THEN MRR
        WHEN base.year_month IS NOT NULL AND next_year_month IS NULL THEN MRR
        ELSE NULL END AS MRR_churn,
    FROM
      (
        SELECT DISTINCT
          db_name,
          year_month,
          company_id,
          product_code,
          MRR,
          -- 翌月monthと翌月MRR
          LEAD (year_month, 1) OVER (PARTITION BY db_name,company_id,product_code ORDER BY year_month) AS next_year_month,
          LEAD (MRR, 1) OVER (PARTITION BY db_name,company_id,product_code ORDER BY year_month) AS next_mrr,
        FROM  `itandi-data.team_corporate_planning.dango_keiyaku_for_scalebase`
      ) AS base
  )
WHERE churn_year_month IS NOT NULL;
