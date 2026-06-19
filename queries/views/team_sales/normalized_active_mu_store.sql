CREATE OR REPLACE VIEW `itandi-data.team_sales.normalized_active_mu_store` AS
/*MU店舗情報（company master id特殊企業の調整済み）*/

SELECT 
  CASE
    WHEN so.mu_company_master_id IS NULL THEN mu.company_master_id
    ELSE so.company_master_id END AS company_master_id,
  IFNULL(mu.auth_id,0) AS auth_id,
  mu.name AS store_name,
FROM `itandi-data.wh_master_data.account_mu` AS mu
-- 特殊運用を考慮する https://docs.google.com/spreadsheets/d/1LuggmSdibFBtrzRciUaNE2LchkJTSoOau0lucf2IVhg/edit#gid=0
LEFT JOIN
  (
    SELECT *
    FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
    WHERE subject = 'BB'
  ) AS so ON so.mu_company_master_id = mu.company_master_id  

ORDER BY 1,2
