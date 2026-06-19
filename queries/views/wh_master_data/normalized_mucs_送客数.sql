-- View: itandi-data.wh_master_data.normalized_mucs_送客数
--
-- 【概要】
--   月次・会社別・付帯会社別の送客数（送客日ベース）。
--   CS の行動量を測る目的で使用。
--
-- 【集計ロジック】
--   送客データは 2 テーブルに分かれている：
--   1. raw_mu_db.entried_accessories        : 付帯連携のみ
--   2. raw_mu_db.entried_partner_accessories : 付帯+引越し+保険を含む
--   1 の情報と 2 の付帯に限定した情報を UNION ALL して集計する。
--
-- 【除外条件】
--   - 紙申込 (paper = FALSE)
--   - 部屋留め (entry_status_id NOT IN (5, 206))
--   - キャンセル申込 (entry_status_id < 200)
--   - テストアカウント・特定会社の除外
--   - 事業用除外: entry_apply_type IN (10, 20) で居住用のみ

SELECT
  -- 特殊運用リストに記載がある企業はそのid/nameを適用
  CASE WHEN so.mu_company_master_id IS NULL THEN eh.company_master_id
       ELSE so.company_master_id END       AS company_master_id,
  CASE WHEN so.mu_company_master_id IS NULL THEN mcs.name
       ELSE so.name END                    AS name,
  IFNULL(mss.auth_id, mcs.auth_id)        AS auth_id,
  DATE_TRUNC(CAST(ea.created_at AS DATE), MONTH) AS year_month,
  acccom,
  acccom_name,
  COUNT(DISTINCT eh.id)                   AS soukyaku,
  COUNT(DISTINCT CASE WHEN eh.corp = FALSE OR NULL THEN eh.id ELSE NULL END) AS kojin_soukyaku,
  COUNT(DISTINCT CASE WHEN eh.corp = TRUE  OR NULL THEN eh.id ELSE NULL END) AS houjin_soukyaku

FROM (
  -- ============================================================
  -- 1. entried_accessories（付帯連携のみ）
  -- ============================================================
  SELECT
    entry_head_id,
    DATE(created_at, 'Asia/Tokyo') AS created_at,
    DATE(canceled_at, 'Asia/Tokyo') AS canceled_at,
    accessory_company AS acccom,
    CASE
      WHEN accessory_company = 301 THEN 'スマサポ'
      WHEN accessory_company = 302 THEN 'ラストワンマイル'
      WHEN accessory_company = 303 THEN 'ライフアップ'
      WHEN accessory_company = 304 THEN 'デュアルHD'
      WHEN accessory_company = 305 THEN 'プレミアムウォーター'
      WHEN accessory_company = 306 THEN 'ライフセレクト'
      WHEN accessory_company = 307 THEN 'メヴィアス'
      WHEN accessory_company = 308 THEN 'アクア'
      WHEN accessory_company = 309 THEN 'SHC'
      WHEN accessory_company = 310 THEN 'U-MX'
      WHEN accessory_company = 311 THEN 'ベンダー'
      WHEN accessory_company = 312 THEN 'CDエナジーダイレクト'
      ELSE NULL END AS acccom_name
  FROM `itandi-data.raw_mu_db.entried_accessories`
  WHERE accessory_company IS NOT NULL

  UNION ALL

  -- ============================================================
  -- 2. entried_partner_accessories（付帯カテゴリのみ、駆けつけ系等は除外）
  -- ============================================================
  SELECT
    entry_head_id,
    DATE(epa.created_at, 'Asia/Tokyo') AS created_at,
    DATE(canceled_at, 'Asia/Tokyo')    AS canceled_at,
    partner_accessory_company_id        AS acccom,
    name                                AS acccom_name
  FROM `itandi-data.raw_mu_db.entried_partner_accessories` AS epa
  LEFT JOIN `itandi-data.raw_mu_db.partner_accessory_companies` AS pac
    ON pac.id = epa.partner_accessory_company_id
  WHERE (pac.group = 1 OR pac.code_name LIKE '%sophia%')
    AND epa.partner_accessory_company_id NOT IN (28, 149, 141, 131, 142, 152, 143)
    --  28: JBR  149: OSD  141: リベロ引越し  131: ファイテック  142/152: 東京ガス  143: JCOM
    AND pac.name NOT LIKE '%事業用%'
) AS ea

LEFT JOIN `raw_mu_db.entry_heads`                 AS eh  ON ea.entry_head_id = eh.id
LEFT JOIN `raw_mu_db.maintenance_company_settings` AS mcs ON eh.company_master_id = mcs.company_master_id
LEFT JOIN `raw_mu_db.maintenance_store_settings`   AS mss ON eh.auth_id = mss.auth_id
LEFT JOIN `raw_bk_db.accounts`                    AS a   ON a.auth_id = mss.auth_id
LEFT JOIN `raw_bk_db.store_masters`               AS sm  ON sm.id = a.store_master_id
LEFT JOIN (
  SELECT * FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list` WHERE subject = 'BB'
) AS so ON so.mu_company_master_id = eh.company_master_id

WHERE eh.paper = FALSE
  AND eh.entry_status_id NOT IN (5, 206)
  AND eh.company_master_id != 327025
  AND eh.company_master_id != 9992
  AND eh.broker_auth_id NOT IN (3953, 296, 1148, 2167)
  AND eh.entry_status_id < 200
  AND ea.acccom IS NOT NULL
  AND eh.entry_apply_type IN (10, 20)
  AND eh.room_id IS NOT NULL

GROUP BY 1, 2, 3, 4, 5, 6
ORDER BY 1, 5, 3 DESC;
