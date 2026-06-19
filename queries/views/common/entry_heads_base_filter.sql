-- View: itandi-data.common.entry_heads_base_filter
--
-- 【概要】
--   entry_heads の標準フィルタ済みベースビュー。
--   申込数・送客数等の集計で共通して使用する除外条件を適用済み。
--
-- 【除外条件】
--   - 紙申込除外 (paper = FALSE)
--   - ステータス除外 (entry_status_id NOT IN 5, 206)
--   - テストアカウント除外 (company_master_id != 327025, 9992)
--   - 特定ブローカー除外 (broker_auth_id NOT IN 3953, 296, 1148, 2167)
--   - 申込タイプ限定 (entry_apply_type IN 10, 20)
--   - room_id 必須

CREATE OR REPLACE VIEW `itandi-data.common.entry_heads_base_filter` AS
SELECT
  eh.*
FROM `itandi-data.raw_mu_db.entry_heads` AS eh
WHERE eh.paper = FALSE
  AND eh.entry_status_id NOT IN (5, 206)
  AND eh.company_master_id != 327025
  AND eh.company_master_id != 9992
  AND eh.broker_auth_id NOT IN (3953, 296, 1148, 2167)
  AND eh.entry_apply_type IN (10, 20)
  AND eh.room_id IS NOT NULL;
