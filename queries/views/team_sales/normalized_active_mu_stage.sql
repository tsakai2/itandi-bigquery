CREATE OR REPLACE VIEW `itandi-data.team_sales.normalized_active_mu_stage` AS

SELECT 
  a.year_month,
  a.company_master_id,
  a.prefecture,
  --TTL
  w.count_rooms,--申込物件数
  w.count_stopped_rooms,--募集停止数（MU運用開始以降のみカウント）
  w.webratio,
  --一般媒介
  w.count_rooms_except_ippan,--申込物件数
  w.count_stopped_rooms_except_ippan,--募集停止数（MU運用開始以降のみカウント）
  w.webratio_except_ippan,
  /*MU active stage

  3 個人1件 and 法人1件 and web化率60%以上
  2 申込数1以上 and web化率30%以上
  1 申込数1以上 and web化率30%未満
  0 申込数0
  null 運用開始月
  */
  CASE
  WHEN DATE_TRUNC(a.mu_start_date, MONTH) = a.year_month THEN NULL
  WHEN SUM(a.kojin_moushikomi) >= 1 AND SUM(a.houjin_moushikomi) >= 1 AND w.webratio >= 0.6 THEN 3
  WHEN SUM(a.moushikomi) >= 1 AND w.webratio >= 0.3 THEN 2
  WHEN SUM(a.moushikomi) >= 1 AND w.webratio < 0.3 THEN 1
  WHEN SUM(a.moushikomi) = 0 THEN 0
  END AS stage,

  /*
  2025/2：ステージ条件変更
  https://ga-technologies.slack.com/archives/C05B7S0EDD3/p1736912671125729?thread_ts=1730966529.753459&cid=C05B7S0EDD3
  3：申込数 = 管理戸数*1.5%*季節係数以上
  2：申込数が管理戸数の0.75%*季節係数以上
  1：申込数1以上 and 申込数 = 管理戸数の0.75%*季節係数未満
  0：申込数0
  null：運用開始

  ＊会社の居住用管理戸数でやる（実際獲得管理戸数でなくてOK、拠点追加に気づけないから）
　＊キャンセル込みのTTL申込数
  */
  CASE
  WHEN DATE_TRUNC(a.mu_start_date, MONTH) = a.year_month THEN NULL
  WHEN SUM(a.moushikomi) >= SAFE_MULTIPLY(SAFE_MULTIPLY(active_count_managedrooms, 0.015), mua.variable) THEN 3
  WHEN SUM(a.moushikomi) >= SAFE_MULTIPLY(SAFE_MULTIPLY(active_count_managedrooms, 0.0075), mua.variable) THEN 2
  WHEN SUM(a.moushikomi) >= 1 AND SUM(a.moushikomi) < SAFE_MULTIPLY(SAFE_MULTIPLY(active_count_managedrooms, 0.0075), mua.variable) THEN 1
  WHEN SUM(a.moushikomi) = 0 THEN 0
  END AS NEW_stage,
  /*
  想定申込数：管理戸数*2.5%
  今月の想定申込数：管理戸数*2.5%*季節係数
  アクティブ基準申込数：管理戸数*1.5%*季節係数
  ※いずれも数字は繰り上げ整数

  202505：係数変更依頼あり
  https://ga-technologies.slack.com/archives/C08097JK2SX/p1747118474018169?thread_ts=1747111993.550419&cid=C08097JK2SX
  */
  --CEIL(SAFE_MULTIPLY(active_count_managedrooms,0.025)) AS soutei_mousihkomi,--変更：2025/5/9
  CASE
    WHEN a.prefecture = '東京都' THEN CEIL(SAFE_MULTIPLY(active_count_managedrooms,0.0278))
    ELSE CEIL(SAFE_MULTIPLY(active_count_managedrooms,0.0208))
    END AS soutei_mousihkomi,
  --CEIL(SAFE_MULTIPLY(SAFE_MULTIPLY(active_count_managedrooms,0.025), mua.variable)) AS soutei_mousihkomi_this_month,--変更：2025/5/9
  CASE
    WHEN a.prefecture = '東京都' THEN CEIL(SAFE_MULTIPLY(SAFE_MULTIPLY(active_count_managedrooms,0.0278), mua.variable))
    ELSE CEIL(SAFE_MULTIPLY(SAFE_MULTIPLY(active_count_managedrooms,0.0208), mua.variable))
    END AS soutei_mousihkomi_this_month,
  --CEIL(SAFE_MULTIPLY(SAFE_MULTIPLY(active_count_managedrooms,0.015), mua.variable)) AS base_active_mousihkomi,
  CASE
    WHEN a.prefecture = '東京都' THEN CEIL(SAFE_MULTIPLY(SAFE_MULTIPLY(active_count_managedrooms,0.01668), mua.variable))
    ELSE CEIL(SAFE_MULTIPLY(SAFE_MULTIPLY(active_count_managedrooms,0.01248), mua.variable))
    END AS base_active_mousihkomi,

  SUM(a.kojin_moushikomi) AS cm_kojin_mooushikomi,
  SUM(a.houjin_moushikomi) AS cm_houjin_moushikomi,
  SUM(a.moushikomi) AS cm_moushikomi,


FROM `itandi-data.team_bbcs.normalized_mu_active_data` a
LEFT JOIN `itandi-data.team_sales.normalized_active_mu_webratio_company` w ON w.year_month = a.year_month AND w.company_master_id = a.company_master_id
LEFT JOIN `itandi-data.raw_sales_sheets.base_mucs_active_stgae` mua on extract(MONTH FROM a.year_month) = mua.month
GROUP BY 1,2,3,4,5,6,7,8,9,mu_start_date,active_count_managedrooms,mua.variable
ORDER BY 1,2
