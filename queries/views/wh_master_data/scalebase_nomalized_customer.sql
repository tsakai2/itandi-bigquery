-- View: itandi-data.wh_master_data.scalebase_nomalized_customer

SELECT 
 cu.id,
 cu.optional_id,
 cu.provider_id,
 cu.name,
 cu.sales_staff_first_name,
 cu.sales_staff_last_name,
 cu.crm_account_id,
 cu.default_payment_method,
 cu.created_at,
 cu.updated_at,
--  scalebaseのカスタムフィールドのデータが縦持ちなので、横に変換する
 MAX(CASE WHEN f.sort_order = 0 THEN f.value END) AS company_id,
 MAX(CASE WHEN f.sort_order = 2 THEN f.value END) AS houjin_number,
 MAX(CASE WHEN f.sort_order = 3 THEN f.value END) AS menkyo_number,
 MAX(CASE WHEN f.sort_order = 4 THEN f.value END) AS address_number,
 MAX(CASE WHEN f.sort_order = 5 THEN f.value END) AS prefecture,
 MAX(CASE WHEN f.sort_order = 6 THEN f.value END) AS address,
 MAX(CASE WHEN f.sort_order = 7 THEN f.value END) AS tel,
 MAX(CASE WHEN f.sort_order = 8 THEN f.value END) AS ceo_name,
 MAX(CASE WHEN f.sort_order = 9 THEN f.value END) AS homepage_url,
 MAX(CASE WHEN f.sort_order = 10 THEN f.value END) AS hansha_check,
 MAX(CASE WHEN f.sort_order = 12 THEN f.value END) AS hubspot_url,

  FROM　itandi-data.raw_scalebase.customer　AS cu 
  LEFT JOIN　itandi-data.raw_scalebase.custom_field AS f ON f.customer_id = cu.id
  group by 1,2,3,4,5,6,7,8,9,10

;
