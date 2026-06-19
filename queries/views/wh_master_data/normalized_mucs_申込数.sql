-- View: itandi-data.wh_master_data.normalized_mucs_申込数
--
-- 【概要】
--   MU（申込受付くん）の月次・会社別・店舗別 申込数。
--   raw_mu_db.entry_heads を直接参照。
--
-- 【ビジネスロジック】
--   - 紙申込除外: paper = FALSE
--   - 部屋留め除外: entry_status_id NOT IN (5, 206)
--   - テストアカウント除外: company_master_id != 9992, broker_auth_id NOT IN (...)
--   - 居住用申込のみ: entry_apply_type IN (10, 20)
--   - 部屋申込のみ: room_id IS NOT NULL（駐車場除外）
--   - 特殊運用リスト: mu_exceptional_operation_list で会社ID/名前を上書き
--
-- 【注意: 既知の問題】
--   COUNT(eh.corp = TRUE OR NULL) は OR NULL パターンのため、
--   corp = NULL の行も houjin_not_canceled_moushikomi に含まれる可能性がある。

SELECT
  DATE_TRUNC(DATE(eh.created_at, 'Asia/Tokyo'), MONTH) AS year_month,
  DATE(eh.created_at, 'Asia/Tokyo')                    AS created_at_jp,
  -- 特殊運用リストに記載がある企業はそのid/nameを適用
  CASE WHEN so.mu_company_master_id IS NULL THEN eh.company_master_id
       ELSE so.company_master_id END                    AS company_master_id,
  CASE WHEN so.mu_company_master_id IS NULL THEN mcs.name
       ELSE so.name END                                 AS name,
  IFNULL(ss.auth_id, mcs.auth_id)                      AS auth_id,
  ss.name                                               AS store_name,
  ss.address                                            AS store_address,

  -- 申込種別カウント
  COUNTIF(eh.corp = FALSE)             AS ind_count,               -- 個人申込
  COUNTIF(eh.corp = TRUE)              AS corp_count,              -- 法人申込
  COUNT(eh.id)                         AS total_entry_count,       -- 累計申込数
  COUNT(eh.company_master_id  = broker_company_master_id OR NULL) AS jisya,  -- 自社申込
  COUNT(eh.company_master_id != broker_company_master_id OR NULL) AS tasya,  -- 他社申込

  -- キャンセル抜き
  COUNT((entry_status_id < 200) OR NULL)                                    AS not_canceled_moushikomi,
  COUNT((eh.corp = FALSE OR NULL) AND (entry_status_id < 200) OR NULL)      AS kojin_not_canceled_moushikomi,
  COUNT((eh.corp = TRUE  OR NULL) AND (entry_status_id < 200) OR NULL)      AS houjin_not_canceled_moushikomi

FROM `raw_mu_db.entry_heads` AS eh
LEFT JOIN `raw_mu_db.maintenance_company_settings` AS mcs
  ON eh.company_master_id = mcs.company_master_id
LEFT JOIN `raw_mu_db.maintenance_store_settings` AS ss
  ON ss.company_master_id = eh.company_master_id AND ss.auth_id = eh.auth_id
LEFT JOIN (
  SELECT * FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list` WHERE subject = 'BB'
) AS so ON so.mu_company_master_id = eh.company_master_id

WHERE eh.paper = FALSE
  AND eh.entry_status_id NOT IN (5, 206)
  AND eh.company_master_id != 327025
  AND eh.company_master_id != 9992
  AND eh.broker_auth_id NOT IN (3953, 296, 1148, 2167)
  AND eh.entry_apply_type IN (10, 20)
  AND eh.room_id IS NOT NULL
  AND (eh.company_master_id != 254647 OR DATE(eh.created_at, 'Asia/Tokyo') >= DATE '2025-08-31')

GROUP BY 1, 2, 3, 4, 5, 6, 7
ORDER BY 3, 2 DESC;
