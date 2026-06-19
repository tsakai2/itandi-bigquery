-- View: itandi-data.common.mu_exceptional_operation_bb
--
-- 【概要】
--   MU 特殊運用リスト（BB向け）。
--   company_master_id の名寄せ・変換に使用する共通ビュー。
--
-- 【使用方法】
--   LEFT JOIN `itandi-data.common.mu_exceptional_operation_bb` AS so
--     ON so.mu_company_master_id = eh.company_master_id
--
--   CASE
--     WHEN so.mu_company_master_id IS NULL THEN eh.company_master_id
--     ELSE so.company_master_id
--   END AS company_master_id

CREATE OR REPLACE VIEW `itandi-data.common.mu_exceptional_operation_bb` AS
SELECT
  mu_company_master_id,
  company_master_id,
  name,
  subject
FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
WHERE subject = 'BB';
