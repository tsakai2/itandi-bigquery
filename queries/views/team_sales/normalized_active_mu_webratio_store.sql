CREATE OR REPLACE VIEW `itandi-data.team_sales.normalized_active_mu_webratio_store` AS
/*
2025/1/15〜
web化率（元クエリ管理PdM）＊店舗別
元；deal_type別に出しているため、企業別の全体数値をここで出す
web化率の計算は『申込物件数 / 募集停止物件数』
https://ga-technologies.slack.com/archives/C058LCQJA4C/p1736850958216409?thread_ts=1732099419.565519&cid=C058LCQJA4C
*/
SELECT
  PARSE_DATE('%Y-%m-%d',CONCAT(a.month,'-01')) AS year_month,
  a.company_master_id,
  a.auth_id,
  a.company_name,
  a.store_name,
  --WEB化率TTL
  SUM(a.count_rooms) AS count_rooms,--申込物件数
  SUM(a.count_stopped_rooms) AS count_stopped_rooms,--募集停止数（MU運用開始以降のみカウント）
  SAFE_DIVIDE(SUM(a.count_rooms), SUM(a.count_stopped_rooms)) AS webratio,
  --WEB化率（一般媒介物件数除く）
  count_rooms_except_ippan,--申込物件数
  count_stopped_rooms_except_ippan,--募集停止数（MU運用開始以降のみカウント）
  webratio_except_ippan,
FROM `itandi-data.team_sales.mu_webratio_by_store_and_offer_deal_type_cached` a
LEFT JOIN
  (
    SELECT
      month,
      company_master_id,
      auth_id,
      SUM(count_rooms) AS count_rooms_except_ippan,--申込物件数
      SUM(count_stopped_rooms) AS count_stopped_rooms_except_ippan,--募集停止数（MU運用開始以降のみカウント）
      SAFE_DIVIDE(SUM(count_rooms), SUM(count_stopped_rooms)) AS webratio_except_ippan,
    FROM `itandi-data.team_sales.mu_webratio_by_store_and_offer_deal_type_cached`
    WHERE deal_type != '一般媒介'
    GROUP BY 1,2,3
  ) b ON a.month = b.month AND a.company_master_id = b.company_master_id AND a.auth_id = b.auth_id
GROUP BY 1,2,3,4,5,9,10,11
ORDER BY 1,2
