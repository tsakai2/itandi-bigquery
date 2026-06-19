-- View: itandi-data.team_corporate_planning.主要KPI指標_企業付帯会社別_申込送客数
--
-- 【概要】
--   月次・会社別・付帯会社別の申込数と送客数を同一クエリで算出する。
--   normalized_mucs_申込数 と normalized_mucs_送客数 を合体させた統合ビュー。
--   申込月（moushikomi_year_month）と送客月（soukyaku_year_month）の 2 軸を持つ。
--
-- 【集計の注意点】
--   送客がない申込も落とさないよう、申込 LEFT JOIN 送客 の形にしている。
--   申込数は COUNT(DISTINCT entry_head_id) で増殖を防止。

WITH
-- ============================================================
-- 1. 申込データ明細（1 entry_head_id につき 1 レコード）
-- ============================================================
moushikomi_base AS (
  SELECT
    eh.id AS entry_head_id,
    DATE_TRUNC(DATE(eh.created_at, 'Asia/Tokyo'), MONTH) AS moushikomi_year_month,
    CASE WHEN so.mu_company_master_id IS NULL THEN eh.company_master_id
         ELSE so.company_master_id END                    AS company_master_id,
    CASE WHEN so.mu_company_master_id IS NULL THEN mcs.name
         ELSE so.name END                                 AS name,
    IFNULL(ss.auth_id, mcs.auth_id)                      AS auth_id,
    ss.name                                               AS store_name,
    ss.address                                            AS store_address,
    eh.corp,
    eh.company_master_id                                  AS eh_company_master_id,
    eh.broker_company_master_id,
    eh.entry_status_id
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
),

-- ============================================================
-- 2. 送客データ明細（1 entry_head_id × 付帯会社 につき 1 レコード）
-- ============================================================
soukyaku_base AS (
  SELECT
    ea.entry_head_id,
    DATE_TRUNC(CAST(ea.created_at AS DATE), MONTH) AS soukyaku_year_month,
    ea.acccom,
    ea.acccom_name
  FROM (
    -- entried_accessories（付帯連携のみ）
    SELECT
      entry_head_id,
      DATE(created_at, 'Asia/Tokyo') AS created_at,
      accessory_company               AS acccom,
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

    -- entried_partner_accessories（付帯カテゴリのみ）
    SELECT
      entry_head_id,
      DATE(epa.created_at, 'Asia/Tokyo') AS created_at,
      partner_accessory_company_id        AS acccom,
      CASE
        WHEN partner_accessory_company_id = 155 THEN 'ソフィア'
        WHEN partner_accessory_company_id = 4   THEN 'エネチェンジ'
        WHEN partner_accessory_company_id = 138 THEN 'リベロ'
        WHEN partner_accessory_company_id = 23  THEN 'すまえる'
        WHEN partner_accessory_company_id = 29  THEN 'クラスラボ'
        WHEN partner_accessory_company_id = 146 THEN 'フォーカスタマーズ'
        WHEN partner_accessory_company_id = 17  THEN 'JBR'
        WHEN partner_accessory_company_id = 3   THEN 'トライバルユニット'
        WHEN partner_accessory_company_id = 2   THEN 'エンクス'
        WHEN partner_accessory_company_id = 125 THEN 'デュアルHD'
        WHEN partner_accessory_company_id = 31  THEN 'Wiz'
        WHEN partner_accessory_company_id = 154 THEN 'ソフィア'
        ELSE name END AS acccom_name
    FROM `itandi-data.raw_mu_db.entried_partner_accessories` AS epa
    LEFT JOIN `itandi-data.raw_mu_db.partner_accessory_companies` AS pac
      ON pac.id = epa.partner_accessory_company_id
    WHERE (pac.group = 1 OR pac.code_name LIKE '%sophia%')
      AND epa.partner_accessory_company_id NOT IN (28, 149, 141, 131, 142, 143, 152)
      --  28: JBR  149: OSD  141: リベロ引越し  131: ファイテック  142/152: 東京ガス  143: JCOM
      AND pac.name NOT LIKE '%事業用%'
  ) AS ea
  INNER JOIN `raw_mu_db.entry_heads` AS eh ON ea.entry_head_id = eh.id
  WHERE eh.paper = FALSE
    AND eh.entry_status_id NOT IN (5, 206)
    AND eh.company_master_id != 327025
    AND eh.company_master_id != 9992
    AND eh.broker_auth_id NOT IN (3953, 296, 1148, 2167)
    AND eh.entry_status_id < 200  -- 送客はキャンセル抜きが仕様
    AND ea.acccom IS NOT NULL
    AND eh.entry_apply_type IN (10, 20)
    AND eh.room_id IS NOT NULL
)

-- ============================================================
-- 3. 申込と送客を entry_head_id で結合して集計
-- ============================================================
SELECT
  m.moushikomi_year_month AS year_month,
  s.soukyaku_year_month,
  m.company_master_id,
  m.name,
  m.auth_id,
  m.store_name,
  m.store_address,
  s.acccom,
  s.acccom_name,
  -- 申込数カウント（COUNT(DISTINCT) で増殖を防止）
  COUNT(DISTINCT CASE WHEN m.corp = FALSE THEN m.entry_head_id ELSE NULL END)                               AS ind_count,
  COUNT(DISTINCT CASE WHEN m.corp = TRUE  THEN m.entry_head_id ELSE NULL END)                               AS corp_count,
  COUNT(DISTINCT m.entry_head_id)                                                                            AS total_entry_count,
  COUNT(DISTINCT CASE WHEN m.eh_company_master_id  = m.broker_company_master_id THEN m.entry_head_id ELSE NULL END) AS jisya,
  COUNT(DISTINCT CASE WHEN m.eh_company_master_id != m.broker_company_master_id THEN m.entry_head_id ELSE NULL END) AS tasya,
  COUNT(DISTINCT CASE WHEN m.entry_status_id < 200 THEN m.entry_head_id ELSE NULL END)                      AS not_canceled_moushikomi,
  COUNT(DISTINCT CASE WHEN m.corp = FALSE AND m.entry_status_id < 200 THEN m.entry_head_id ELSE NULL END)   AS kojin_not_canceled_moushikomi,
  COUNT(DISTINCT CASE WHEN m.corp = TRUE  AND m.entry_status_id < 200 THEN m.entry_head_id ELSE NULL END)   AS houjin_not_canceled_moushikomi,
  -- 送客数カウント
  COUNT(DISTINCT s.entry_head_id)                                                                            AS soukyaku,
  COUNT(DISTINCT CASE WHEN m.corp = FALSE THEN s.entry_head_id ELSE NULL END)                               AS kojin_soukyaku,
  COUNT(DISTINCT CASE WHEN m.corp = TRUE  THEN s.entry_head_id ELSE NULL END)                               AS houjin_soukyaku
FROM moushikomi_base AS m
LEFT JOIN soukyaku_base AS s ON m.entry_head_id = s.entry_head_id
GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9
ORDER BY company_master_id, year_month DESC, soukyaku_year_month DESC;
