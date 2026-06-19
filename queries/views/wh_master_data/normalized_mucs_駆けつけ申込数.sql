-- View: itandi-data.wh_master_data.normalized_mucs_駆けつけ申込数
--
-- 【概要】
--   MU 経由の駆けつけサービス（JBR: partner_accessory_company_id = 28）申込数。
--   entry_status_id BETWEEN 101 AND 199 のみ対象（審査通過・キャンセル除外）。
--   raw_mu_db.* を直接参照。
--
-- 【ビジネスロジック】
--   - JBR のみ対象: partner_accessory_company_id = 28
--   - 駆けつけ開始後のみ: ep.created_at >= '2023-10-01'
--   - 審査通過 & キャンセル除外: entry_status_id BETWEEN 101 AND 199
--   - 契約プラン: prototype_format_id = 2363 の任意項目

SELECT DISTINCT
  DATE_TRUNC(DATE(eh.created_at, 'Asia/Tokyo'), MONTH) AS year_month,
  pa.name                                              AS partner_accessory_company_name,
  cm.company_master_id,
  cm.name                                              AS company_name,
  cm.address,
  contracts_plan.choice                                AS contracts_plan,
  COUNT((entry_status_id < 200) OR NULL)               AS cnt_moushikomi

FROM `raw_mu_db.entry_heads` AS eh

-- ============================================================
-- JBR のみ（2023-10 駆けつけ開始以降）
-- ============================================================
INNER JOIN `raw_mu_db.entried_partner_accessories` AS ep
  ON eh.id = ep.entry_head_id
  AND ep.partner_accessory_company_id = 28
  AND ep.created_at >= '2023-10-01'

INNER JOIN `raw_mu_db.maintenance_company_settings` AS cm
  ON eh.company_master_id = cm.company_master_id

INNER JOIN `raw_mu_db.partner_accessory_companies` AS pa
  ON ep.partner_accessory_company_id = pa.id

-- ============================================================
-- 契約プラン（任意項目）
-- ============================================================
LEFT JOIN (
  SELECT DISTINCT
    eh2.id,
    cr.other,
    cr.choice
  FROM `raw_mu_db.entry_heads` AS eh2
  INNER JOIN `raw_mu_db.entry_bodies` AS eb
    ON eh2.id = eb.entry_head_id
  INNER JOIN `raw_mu_db.entry_body_formats` AS bf
    ON bf.id = eb.entry_body_format_id
    AND bf.prototype_format_id = 2363
    AND bf.formatable_type = 'FormatRadio'
  INNER JOIN `raw_mu_db.content_radios` AS cr
    ON eb.contentable_id = cr.id
  WHERE eh2.entry_status_id BETWEEN 101 AND 199
) AS contracts_plan ON eh.id = contracts_plan.id

WHERE eh.entry_status_id BETWEEN 101 AND 199
  AND eh.paper = FALSE
  AND eh.entry_status_id NOT IN (5, 206)
  AND eh.company_master_id != 327025
  AND eh.company_master_id != 9992
  AND eh.broker_auth_id NOT IN (3953, 296, 1148, 2167)
  AND eh.entry_apply_type IN (10, 20)
  AND eh.room_id IS NOT NULL

GROUP BY 1, 2, 3, 4, 5, 6
ORDER BY 3, 1 DESC;
