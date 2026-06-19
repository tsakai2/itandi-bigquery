-- View: itandi-data.common.mu_exceptional_operation_nc
--
-- 【概要】
--   MU 特殊運用リスト（NC向け）。
--   company_master_id の名寄せ・変換に使用する共通ビュー。

CREATE OR REPLACE VIEW `itandi-data.common.mu_exceptional_operation_nc` AS
SELECT
  mu_company_master_id,
  company_master_id,
  name,
  subject
FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
WHERE subject = 'NC';
