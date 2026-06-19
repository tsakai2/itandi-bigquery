CREATE OR REPLACE VIEW `itandi-data.team_corporate_planning.normalized_futai_details` AS
SELECT 
  (CASE WHEN so.mu_company_master_id IS NULL THEN cm.company_master_id
   ELSE so.company_master_id END
   ) AS company_master_id, --company master id（特殊運用考慮）
 auth_id,
 company_name,
 category_name,
 item_name,
 nyukin_year_month,
 nyukin_amount,
 soukin_amount,
 revenue_amount,
 count,
 kanrikosuu

FROM `itandi-data.team_corporate_planning.futai_detail` as cm

-- 特殊運用を考慮する https://docs.google.com/spreadsheets/d/1LuggmSdibFBtrzRciUaNE2LchkJTSoOau0lucf2IVhg/edit#gid=0
LEFT JOIN 
    (
      SELECT *
      FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
      WHERE subject = 'BB'
    ) AS so ON so.mu_company_master_id = cm.company_master_id
    
WHERE cm.item_name NOT IN ('ITANDI直営', 'リベロ引っ越し', 'OSD引っ越し')
