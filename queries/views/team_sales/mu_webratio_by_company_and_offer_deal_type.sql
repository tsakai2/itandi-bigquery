-- View: itandi-data.team_sales.mu_webratio_by_company_and_offer_deal_type
--
-- 【概要】
--   取引態様（deal_type）ごとの MU Web 化率を月次・会社別に算出。
--   Web 化率の定義は 3 パターン：
--   1. count_rooms_without_cancel / count_stopped_rooms  ← キャンセル抜き申込物件数ベース
--   2. count_rooms               / count_stopped_rooms  ← 申込物件数ベース
--   3. count_entries             / count_stopped_rooms  ← 申込数ベース
--
-- 【MU 運用開始日について】
--   HubSpot の properties.mu_ny_unyou カラムで管理会社ごとの MU 運用開始日を参照。
--   運用開始以前の「募集停止」はカウントしない。
--
-- 【除外条件】
--   - 削除済み部屋 (deleted_at IS NULL)
--   - 退会アカウント (resign_at IS NULL)
--   - MU 未利用アカウント (moushikomi_uketsukekun_maintenance_company IS TRUE)
--   - テストアカウント (is_test_account = FALSE, ADMIN = FALSE)
--   - MU フォーム非公開のアカウント

WITH
-- ============================================================
-- 1. 最初の募集状況が「募集停止」の物件を特定
-- ============================================================
first_status_stopped_histories_per_room AS (
  SELECT
    id,
    room_id AS bk_room_id,
    created_at AS first_created_at
  FROM (
    SELECT
      id,
      room_id,
      status_changed_to,
      created_at,
      ROW_NUMBER() OVER (PARTITION BY room_id ORDER BY created_at ASC) AS row_num
    FROM `raw_bk_db.room_status_histories`
  )
  WHERE row_num = 1
    AND status_changed_to = 10
),

-- ============================================================
-- 2. 「最初から募集停止」を除いた「募集停止」レコード
-- ============================================================
room_status_histories_changed_to_stopped AS (
  SELECT
    FORMAT_TIMESTAMP('%Y-%m', created_at) AS month,
    rsh.id,
    rsh.room_id,
    created_at
  FROM `raw_bk_db.room_status_histories` AS rsh
  LEFT OUTER JOIN first_status_stopped_histories_per_room AS fist_sh_per_room
    ON rsh.id = fist_sh_per_room.id
  WHERE status_changed_to = 10
    AND fist_sh_per_room.bk_room_id IS NULL
)

-- ============================================================
-- 3. 月ごと・管理会社ごと・取引態様ごとに集計
-- ============================================================
SELECT
  rsh_to_stopped.month,
  COALESCE(so.company_master_id, sm.company_master_id) AS company_master_id,
  company_masters.name,
  CASE ama_p.offer.deal.type
    WHEN 'lender'      THEN '貸主'
    WHEN 'seller'      THEN '売主'
    WHEN 'placeholder' THEN '代理'
    WHEN 'strict'      THEN '専属専任媒介'
    WHEN 'exclusive'   THEN '専任媒介'
    WHEN 'agent'       THEN '一般媒介'
    WHEN 'distributor' THEN '仲介'
    WHEN 'other'       THEN 'その他'
    WHEN 'unspecified' THEN '未指定'
  END                                                   AS deal_type,
  -- 募集停止物件数（MU 運用開始以降のみカウント）
  COUNT(DISTINCT CASE WHEN DATE(rsh_to_stopped.created_at) >= hc.properties.mu_ny_unyou
                      THEN rsh_to_stopped.room_id END)  AS count_stopped_rooms,
  COUNT(DISTINCT eh.room_id)                            AS count_rooms,
  COUNT(DISTINCT CASE WHEN fh.entry_head_id IS NULL
                        OR TIMESTAMP_DIFF(fh.created_at, eh.created_at, DAY) > 60
                      THEN eh.room_id END)              AS count_rooms_without_cancel,
  COUNT(eh.room_id)                                     AS count_entries,
  -- Web 化率 3 パターン
  SAFE_DIVIDE(
    COUNT(DISTINCT eh.room_id),
    COUNT(DISTINCT CASE WHEN DATE(rsh_to_stopped.created_at) >= hc.properties.mu_ny_unyou
                        THEN rsh_to_stopped.room_id END)
  )                                                     AS web_ratio_count_rooms,
  SAFE_DIVIDE(
    COUNT(DISTINCT CASE WHEN fh.entry_head_id IS NULL
                          OR TIMESTAMP_DIFF(fh.created_at, eh.created_at, DAY) > 60
                        THEN eh.room_id END),
    COUNT(DISTINCT CASE WHEN DATE(rsh_to_stopped.created_at) >= hc.properties.mu_ny_unyou
                        THEN rsh_to_stopped.room_id END)
  )                                                     AS web_ratio_count_rooms_without_cancel,
  SAFE_DIVIDE(
    COUNT(eh.room_id),
    COUNT(DISTINCT CASE WHEN DATE(rsh_to_stopped.created_at) >= hc.properties.mu_ny_unyou
                        THEN rsh_to_stopped.room_id END)
  )                                                     AS web_ratio_count_entries

FROM room_status_histories_changed_to_stopped AS rsh_to_stopped
INNER JOIN `raw_bk_db.rooms`                      AS bk_r ON bk_r.id = rsh_to_stopped.room_id
INNER JOIN `raw_bk_db.accounts`                   AS a    ON a.id = bk_r.account_id
INNER JOIN `raw_bk_db.store_masters`              AS sm   ON sm.id = a.store_master_id
INNER JOIN `raw_amateras_db.properties`           AS ama_p
  ON bk_r.amateras_property_id = ama_p.property.id AND ama_p.property.type = 'room'
INNER JOIN `raw_mu_db.maintenance_company_settings` AS mcs
  ON mcs.company_master_id = sm.company_master_id
LEFT OUTER JOIN `raw_mu_db.maintenance_store_settings` AS mss
  ON mss.auth_id = a.auth_id
-- 居住用 Web 申込（3 ヶ月以内かつ募集停止時点まで）
LEFT OUTER JOIN `raw_mu_db.entry_heads` AS eh
  ON rsh_to_stopped.room_id = eh.room_id
  AND eh.entry_apply_type IN (10, 20)
  AND eh.paper = FALSE
  AND eh.created_at >= TIMESTAMP(DATE_SUB(DATE(rsh_to_stopped.created_at), INTERVAL 3 MONTH))
  AND eh.created_at <= rsh_to_stopped.created_at
-- キャンセル判定（申込後にキャンセルステータスになった履歴）
LEFT OUTER JOIN `raw_mu_db.entry_head_flow_histories` AS fh
  ON eh.id = fh.entry_head_id AND fh.after_entry_status_id >= 200
LEFT OUTER JOIN (
  SELECT * FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list` WHERE subject = 'BB'
) AS so ON so.mu_company_master_id = sm.company_master_id
LEFT OUTER JOIN `raw_hubspot.companies` AS hc
  ON COALESCE(so.company_master_id, sm.company_master_id) = hc.properties.new_company_master_id
INNER JOIN `raw_bk_db.company_masters` AS company_masters
  ON COALESCE(so.company_master_id, mcs.company_master_id) = company_masters.id

WHERE bk_r.deleted_at IS NULL
  AND a.resign_at IS NULL
  AND a.moushikomi_uketsukekun_maintenance_company IS TRUE
  AND a.is_test_account = FALSE
  AND ADMIN = FALSE
  AND ((mcs.management_type = 0 AND mcs.form_enabled IS TRUE) OR mss.form_enabled IS TRUE)

GROUP BY rsh_to_stopped.month, company_master_id, company_masters.name, deal_type
ORDER BY rsh_to_stopped.month DESC, company_master_id;
