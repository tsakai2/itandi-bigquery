-- View: itandi-data.team_sales.スプシ連携_企画_BBプロダクト導入状況

/*
https://docs.google.com/spreadsheets/d/1xYxyaD2jlkeYtJwGnOFYrUhie4rR9cgW_oLiwNVco5U/edit?gid=0#gid=0
更新頻度：AM7〜8:00/日
スプシ管理者：熊野さん
用途：BBCS （MUDKNKBK）の導入状況
最終利用状況確認：2024/10
依頼スレ：https://ga-technologies.slack.com/archives/C05B7S0EDD3/p1730347237594399
*/

WITH date_data AS
  (
    SELECT *
    FROM UNNEST(GENERATE_DATE_ARRAY(
    "2015-01-01", 
    DATE_ADD(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL 1 YEAR), INTERVAL 1 MONTH)) AS year_month --今日から1年後まで

  ), mu_data AS(
    SELECT
      'MU' AS type,
      MIN(m.created_at_jp) AS year_month_day,
      c.date_of_start_mu,
      m.company_master_id,
    FROM `itandi-data.wh_master_data.normalized_mucs_申込数` m
    LEFT JOIN `team_sales.normalized_companies` c ON m.company_master_id = c.company_master_id
    WHERE m.created_at_jp >= c.date_of_start_mu
    GROUP BY  1,3,4

  ), result AS(
    SELECT * FROM `itandi-data.team_sales.base_企画_BBproduct_mu_cached` UNION ALL
    SELECT * FROM `itandi-data.team_sales.base_企画_BBproduct_dk_cached` UNION ALL
    SELECT * FROM `itandi-data.team_sales.base_企画_BBproduct_nk_cached` UNION ALL
    SELECT * FROM `itandi-data.team_sales.base_企画_BBproduct_bk_cached`
  
  ), finaly AS(
    --Hubspot会社情報に取引情報・日付データ名寄せ
    SELECT DISTINCT
      year_month,
      c.hubspot_id AS company_id,
      c.company_master_id,
      c.company_name,
      c.prefecture,
      c.bbteam_cs,--FY25：BBCS担当チーム
      c.bbteam_fs,--FY25：BBFS担当チーム
      CASE
        WHEN d.type = 'MU' 
        THEN IFNULL(c.mu_total_stores_managedrooms,c.kyojuuyou_kanrikosu) --MUの場合は導入拠点管理戸数優先
        ELSE c.kyojuuyou_kanrikosu END AS residential_managedrooms,--居住用管理戸数
      c.member_of_bbcs,--BBCS担当者
      d.type,
      d.date_of_close,--成約日
      d.date_of_start, --運用開始日
      d.date_of_churn, --チャーン日
      d.date_of_ns_churn,--獲得後失注日
      CASE WHEN year_month = DATE_TRUNC(d.date_of_close, MONTH) THEN 1 ELSE NULL END AS flag_close,
      CASE WHEN year_month = DATE_TRUNC(d.date_of_start, MONTH) THEN 1 ELSE NULL END AS flag_start,
      CASE WHEN year_month = DATE_TRUNC(d.date_of_churn, MONTH) THEN 1 ELSE NULL END AS flag_churn,
      CASE WHEN year_month = DATE_TRUNC(d.date_of_ns_churn, MONTH) THEN 1 ELSE NULL END AS flag_not_start_churn,
      CASE 
        WHEN year_month = DATE_TRUNC(d.date_of_churn, MONTH) THEN NULL --チャーン日と同月null
        WHEN year_month = DATE_TRUNC(d.date_of_ns_churn, MONTH) THEN NULL --獲得後失注日と同月null
        ELSE 1 END AS flag_ongoing, --成約〜チャーン日までとかにすると、再契約や契約移管などの情報修正漏れなどでフラグ立たないため、チャーン日ないレコードにフラグ立てる
      CASE 
        WHEN DATE_TRUNC(d.date_of_close, MONTH) = DATE_ADD(DATE_TRUNC(date_of_start, MONTH), INTERVAL -1 MONTH) THEN NULL --成約開始 同月 then null
        WHEN d.date_of_close <= d.date_of_start
          AND year_month BETWEEN DATE_TRUNC(d.date_of_close,MONTH) AND DATE_ADD(DATE_TRUNC(d.date_of_start,MONTH), INTERVAL -1 MONTH) THEN 1 --成約 < 開始  then 成約 to 開始前月
        WHEN date_of_close <= date_of_start
          AND year_month >= DATE_TRUNC(date_of_start,MONTH) THEN NULL --成約 < 開始 and 開始より後null
        WHEN DATE_TRUNC(d.date_of_close, MONTH) = DATE_TRUNC(d.date_of_ns_churn, MONTH) THEN NULL --成約獲得後失注 同月 then null
        WHEN d.date_of_close <= d.date_of_ns_churn
          AND year_month BETWEEN DATE_TRUNC(d.date_of_close,MONTH) AND DATE_ADD(DATE_TRUNC(d.date_of_ns_churn,MONTH), INTERVAL -1 MONTH) THEN 1 --成約 < 獲得後失注 then 成約 to 獲得後失注前月
        WHEN date_of_close <= date_of_ns_churn
          AND year_month >= DATE_TRUNC(date_of_ns_churn,MONTH) THEN NULL --成約 < 獲得後失注 and 失注より後null
        WHEN d.date_of_close >= d.date_of_start
          AND year_month BETWEEN DATE_TRUNC(d.date_of_close,MONTH) AND DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'),MONTH) THEN 1 --成約 > 開始　then 成約　to TODAY
        WHEN d.date_of_close IS NOT NULL AND d.date_of_ns_churn IS NOT NULL
          AND d.date_of_close >= d.date_of_ns_churn
          AND year_month BETWEEN DATE_TRUNC(d.date_of_close,MONTH) AND DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'),MONTH) THEN 1 --成約 > 獲得後失注 then 成約 to TODAY
        WHEN d.date_of_close IS NOT NULL AND d.date_of_start IS NULL AND d.date_of_churn IS NULL AND d.date_of_ns_churn IS NULL
          AND year_month BETWEEN DATE_TRUNC(d.date_of_close,MONTH) AND DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'),MONTH) THEN 1 --成約notnull、開始チャーン失注null then 成約 to TODAY
        ELSE NULL END AS flag_before_start, --成約null、開始notnull などは不明で入れられない 
      d.Date_entered_stage_first_use, --stage：H）初回利用確認完了に入った日
      CASE WHEN year_month = DATE_TRUNC(d.Date_entered_stage_first_use, MONTH) THEN 1 ELSE NULL END AS flag_entrede,
      d.dounyu_member,--導入したCS担当
      d.member_of_first_use_check_cs,--初回利用確認CS担当
      d.cnt_start AS cnt_contract_start,--契約開始回数
      m.year_month_day AS mu_first_use_date,--MU初回利用日（運用開始日以降の初回）
      d.contracts_change_start_date,--契約切り替え取引の運用開始日
      d.contracts_change_churn_date,--契約切り替え取引のチャーン日
      c.member_of_bbfs,--BBFS担当者
      c.mu_no_use,--MU利用意思なし
      c.mu_cs_startday,--申込受付くん _CS集計開始日
      c.status_mu, --申込受付くん

    FROM `team_sales.normalized_companies` c
    /*プロダクト毎にjoin（パイプライン分行が分かれているため）*/
    LEFT JOIN result d ON c.hubspot_id = d.company_id --Hubspot取引情報
    LEFT JOIN mu_data m ON c.company_master_id = m.company_master_id AND d.type = m.type
    CROSS JOIN date_data 
    WHERE year_month BETWEEN DATE_TRUNC(d.startdate,MONTH) AND DATE_TRUNC(d.enddate, MONTH) 
      AND c.company_name NOT LIKE '%イタンジ株式会社%' --イタンジ株式会社を除外
    ORDER BY 1 DESC
  )
  SELECT *
  FROM finaly
  WHERE year_month BETWEEN '2022-11-01' AND DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH) --finaly時点で本日までにするとチャーン後も抜いてしまうためここで調整
;
