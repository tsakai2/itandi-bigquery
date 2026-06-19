-- View: itandi-data.wh_master_data.normalized_契約_レベニューシェアチャーン月額費用

/*契約管理くん（イタンジ契約）：レベシェアチャーン*/

SELECT DISTINCT *
FROM
  (
    SELECT DISTINCT
      db_name,
      CASE 
        WHEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) = next_year_month THEN NULL
        WHEN next_year_month IS NULL AND base.year_month <= CURRENT_DATE("Asia/Tokyo") THEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) 
        WHEN DATE_ADD(year_month, INTERVAL 1 MONTH) != next_year_month THEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) 
        ELSE NULL END AS churn_year_month,--year_monthを1ヶ月ずらして翌月契約なければチャーン
      base.company_id,
      base.product_code,
      CASE
        WHEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) = next_year_month THEN NULL
        WHEN next_mrr IS NULL AND base.year_month <= CURRENT_DATE("Asia/Tokyo") THEN revenue_share_MRR
        WHEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) != next_year_month THEN revenue_share_MRR
        ELSE NULL END AS revenue_share_MRR_churn,
    FROM
      (
        SELECT DISTINCT
          db_name,
          year_month,
          company_id,
          product_code,
          revenue_share_MRR,
          LEAD (year_month, 1) OVER (PARTITION BY db_name,company_id,product_code ORDER BY year_month) AS next_year_month,
          LEAD (revenue_share_MRR, 1) OVER (PARTITION BY db_name,company_id,product_code ORDER BY year_month) AS next_mrr,
        FROM `wh_master_data.normalized_契約_レベニューシェア月額費用`
      ) AS base
      )
WHERE churn_year_month IS NOT NULL;
