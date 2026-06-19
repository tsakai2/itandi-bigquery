-- View: itandi-data.team_corporate_planning.base_contract_unionall

WITH expected_billing_enriched AS 
  (
  SELECT
    b.*,
    -- ディスカウント行の場合は割引対象のIDを、それ以外は元のIDを使用する
    COALESCE
    (
     b.catalog_charge_item_id,
     target.catalog_charge_item_id
    ) AS adjusted_catalog_charge_item_id
  FROM
   `itandi-data.raw_scalebase.expected_billing` AS b
  LEFT JOIN `itandi-data.raw_scalebase.expected_billing` AS target ON b.discount_target_id = target.expected_billing_item_id
  ),



base_expect_billing AS
(
  -- 処理したもので必要なカラムだけ取り出す
  SELECT 
  expected_billing_group_key,
	provider_id,
  total_billing_price,
  total_billing_price_unit,
  billing_date,
  billing_due_date,
  contract_id,
  customer_id,
  customer_staff_id,
  expected_billing_item_id,
  contract_charge_item_id,
  catalog_charge_item_id,
  adjusted_catalog_charge_item_id,
  billing_item_type,
  invoice_item_name,
  unit_price_value,
  unit_price_unit,
  subtotal_value,
  subtotal_unit,
  list_price_value,
  list_price_unit,
  vat_rate,
  usage_unit_id,
  usage_value,
  quantity,
  sort_order,
  availability_term_start_at,
  availability_term_end_at,
  daily_rate_type,
  daily_rate_value,
  daily_rate_source_type,
  is_daily_rated,
  discount_amount_value,
  discount_amount_unit,
  discount_target_id

FROM expected_billing_enriched
),




billing_enriched AS 
  (
  SELECT
    b.*,
    -- ディスカウント行の場合は割引対象のIDを、それ以外は元のIDを使用する
    COALESCE
    (
     b.catalog_charge_item_id,
     target.catalog_charge_item_id
    ) AS adjusted_catalog_charge_item_id
  FROM
   `itandi-data.raw_scalebase.billing` AS b
  LEFT JOIN `itandi-data.raw_scalebase.billing` AS target ON b.discount_target_id = target.billing_item_id
  ),





base_billing AS
( 
SELECT
-- expect_billingテーブルの表示カラム名・内容に合わせた
  id AS expected_billing_group_key,
  provider_id,
  total_billing_price,
  total_billing_price_unit,
  billing_date,
  billing_due_date,
  contract_id,
  CAST(NULL AS STRING)　AS customer_id,
  CAST(NULL AS STRING) AS customer_staff_id,
  billing_item_id AS expected_billing_item_id,
  contract_charge_item_id,
  catalog_charge_item_id, 
  adjusted_catalog_charge_item_id,
  billing_item_type,
  invoice_item_name,
  unit_price_value,
  unit_price_unit,
  subtotal_value,
  subtotal_unit,
  list_price_value,
  list_price_unit,
  vat_rate,
  usage_unit_id,
  usage_value,
  quantity,
  CAST(sort_order AS INT64),
  availability_term_start_at,
  availability_term_end_at,
  daily_rate_type,
  daily_rate_value,
  daily_rate_source_type,
  is_daily_rated,
  discount_amount_value,
  discount_amount_unit,
  discount_target_id,
FROM billing_enriched 
)


SELECT
*
FROM 
　base_expect_billing 

union all
　
SELECT
　*
FROM
　base_billing



;
