-- View: itandi-data.team_sales.base_MRR_MU_option
--
-- 【概要】
--   MU オプション別（リベロ / 東京ガス / OSD / JCOM）概算MRR算出。
--   Looker 向け。半年〜1年に1回ロジック見直し推奨。
--   raw_mu_db.entried_partner_accessories を直接参照。
--
-- 【概算MRR算出ロジック】（係数の根拠は Slack スレッド参照）
--   リベロ  (id=141): 送客数 × 2,000円  × 0.1（成約率）
--   東京ガス(id=142): 送客数 × 15,000円 × 0.1（成約率）
--   OSD    (id=149): 送客数 × 8,000円  × 0.07 × 0.5342
--                    ↑ 0.07 = OSD 手数料率, 0.5342 = 成約率の根拠未確認 ← 要確認
--   JCOM   (id=143): 送客数 × 500円（固定）
--
-- 【注意: 既知の問題】
--   OSD の係数 0.5342 の根拠が未記載。

WITH
-- ============================================================
-- 特殊運用リストを考慮した company_master_id を確定
-- ============================================================
corrected_entries AS (
  SELECT
    e.id,
    e.entry_status_id,
    CASE
      WHEN so.mu_company_master_id IS NULL THEN e.company_master_id
      ELSE so.company_master_id
    END AS company_master_id
  FROM `itandi-data.raw_mu_db.entry_heads` AS e
  LEFT JOIN (
    SELECT * FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
    WHERE subject = 'BB'
  ) AS so ON so.mu_company_master_id = e.company_master_id
)

SELECT
  FORMAT_DATE('%Y/%m/01', `itandi-data.udf_common.to_jst_date`(epa.created_at, 'mu')) AS year_month,
  ce.company_master_id,
  hub.company_name,
  hub.bb_team,
  hub.member_of_bbcs,
  hub.member_of_ktcs,
  hub.kyojuuyou_kanrikosu,
  hub.range_of_managedrooms,
  hub.prefecture,
  hub.city,
  hub.mu_contract_type,
  hub.biz_area,
  hub.bb_area_team_option,
  hub.bbteam_cs,
  hub.bbteam_fs,

  -- オプション別送客数
  COUNT(CASE WHEN epa.partner_accessory_company_id = 141 THEN epa.id END) AS soukyaku_count_livero,
  COUNT(CASE WHEN epa.partner_accessory_company_id = 142 THEN epa.id END) AS soukyaku_count_tokyogas,
  COUNT(CASE WHEN epa.partner_accessory_company_id = 149 THEN epa.id END) AS soukyaku_count_osd,
  COUNT(CASE WHEN epa.partner_accessory_company_id = 143 THEN epa.id END) AS soukyaku_count_jcom,

  -- オプション別概算MRR
  CAST(COUNT(CASE WHEN epa.partner_accessory_company_id = 141 THEN epa.id END) * 2000 * 0.1        AS INT64) AS ttl_month_mu_livero,
  CAST(COUNT(CASE WHEN epa.partner_accessory_company_id = 142 THEN epa.id END) * 15000 * 0.1       AS INT64) AS ttl_month_mu_tokyogas,
  CAST(COUNT(CASE WHEN epa.partner_accessory_company_id = 149 THEN epa.id END) * 8000 * 0.07 * 0.5342 AS INT64) AS ttl_month_mu_osd,
  CAST(COUNT(CASE WHEN epa.partner_accessory_company_id = 143 THEN epa.id END) * 500               AS INT64) AS ttl_month_mu_jcom

FROM `itandi-data.raw_mu_db.entried_partner_accessories` AS epa
INNER JOIN corrected_entries AS ce ON epa.entry_head_id = ce.id
LEFT JOIN `itandi-data.team_sales.normalized_hubspot_companies_unique_cmid_BB` AS hub
  ON ce.company_master_id = hub.company_master_id

WHERE epa.canceled_at IS NULL
  AND ce.entry_status_id < 200
  AND epa.partner_accessory_company_id IN (141, 142, 149, 143)
  AND ce.company_master_id <> 9992

GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15
ORDER BY year_month DESC;
