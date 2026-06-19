-- View: itandi-data.wh_master_data.normalized_nccs_マージされた顧客数

/*NC マージされた顧客数*/

SELECT 
  DATE(cc.created_at,"Asia/Tokyo") AS year_month_day, 
  s.company_id AS nc_company_id,
  s.account_id AS nc_account_id,
  CASE--nc独自の調整分
    WHEN so.mu_company_master_id IS NULL THEN sm.company_master_id
    ELSE so.company_master_id
    END AS company_master_id, --company master id（特殊運用考慮） 
  sm.id AS store_master_id,
  sm.name,
  COUNT(*) AS cnt 
          
FROM `itandi-data.raw_nc_db.follow_up_client_clients` AS cc
LEFT JOIN `itandi-data.raw_nc_db.follow_up_client_stores` AS s ON cc.account_id = s.account_id
LEFT JOIN `raw_nc_db.accounts` a ON a.id = s.account_id
LEFT JOIN `raw_itandi_accounts_db.accounts` AS ia ON ia.id= a.auth_id
LEFT JOIN `raw_bk_db.store_masters` AS sm ON ia.store_master_id = sm.id
-- 特殊運用を考慮する https://docs.google.com/spreadsheets/d/1LuggmSdibFBtrzRciUaNE2LchkJTSoOau0lucf2IVhg/edit#gid=0
LEFT JOIN 
  (
    SELECT *
    FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
    WHERE subject = 'NC'
  ) AS so ON so.mu_company_master_id = sm.company_master_id
WHERE merge_dest IS NOT NULL
GROUP BY 1,2,3,4,5,6;
