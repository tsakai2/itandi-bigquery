-- View: itandi-data.team_sales.normalized_keiyaku_dango

SELECT DISTINCT
  'ダンゴネット' AS db_name,
  CASE
    WHEN c.company_id IS NOT NULL THEN c.company_id 
    ELSE d.dango_company_id END AS company_id, --契約管理がある場合は契約管理くんIDになるよう調整
  d.company_master_id,
  CASE
    WHEN c.company_name IS NOT NULL THEN c.company_name
    ELSE d.company_name END AS company_name,
  d.dango_company_id AS contract_id,--ダンゴネットuniqueID
  'ダンゴネット' AS contract_name,
  d.created_at,--契約管理くん作成日の代わり（データ連携日）
  d.start_date,
  d.end_date,
  DATE_DIFF (
    DATE_TRUNC(DATE_ADD(d.end_date, INTERVAL 1 MONTH),MONTH), 
    --月内契約スタート時、翌月1日からスタートになるよう調整（※月内分は日割りになるため）
    ( CASE 
          WHEN SUBSTR(CAST(d.start_date AS STRING),9,2) = '01'THEN d.start_date --契約開始日が1日だったらそのまま
          ELSE DATE_TRUNC(DATE_ADD(d.start_date, INTERVAL 1 MONTH),MONTH) END --契約開始日が1日以外だったら翌月1日設定 
    ) ,MONTH ) AS contract_month,--各契約レコードの契約期間
  d.start_date AS first_charge_date,
  SAFE_CAST(NULL AS STRING) AS adjustment_year_month,
  DATE(NULL) AS discarded_at,
  /*
    リフォーム名人A単体
    リフォーム名人A連動
    リフォーム名人N単体
    リフォーム名人N連動
    賃貸名人A
    賃貸名人N
  */
  CASE
    WHEN d.contract_name LIKE '%リフォーム名人%' THEN 'リフォーム名人'
    WHEN d.contract_name LIKE '%賃貸名人%' THEN '賃貸名人'
    ELSE NULL END AS product_code,
  CONCAT('ダンゴネット_' , (d.contract_name)) AS contract_item_name,
  d.contract_name AS product_type,
  /*費用・単価は次回以降来る予定*/
  0 AS unit_cost,
  1 AS quantity,
  3 AS sales_type,
  '月額費用' AS sales_type_name,

  /*契約管理とunion allするためのカラム合わせ*/
  0 AS Initial_cost,
  0 AS MRR,
  0 AS MRR_daily_cost,
  0 AS adjustment_Initial_cost,
  0 AS adjustment_MRR_cost,
  0 AS Initial_cost_kt_mypage,
  0 AS Initial_cost_kt_update,
  0 AS Initial_cost_kt_out,
  0 AS Initial_cost_nsk_tachiai,
  0 AS Initial_cost_nsk_op,
  0 AS MRR_kt_mypage,
  0 AS MRR_kt_update,
  0 AS MRR_kt_out,
  0 AS MRR_nsk_tachiai,
  0 AS MRR_nsk_op,
  0 AS MRR_daily_cost_kt_mypage,
  0 AS MRR_daily_cost_kt_update,
  0 AS MRR_daily_cost_kt_out,
  0 AS MRR_daily_cost_nsk_tachiai,
  0 AS MRR_daily_cost_nsk_op,
  SAFE_CAST(NULL AS STRING) AS adjustment_reason,
  SAFE_CAST(NULL AS STRING) AS futai_plan,

  'ダンゴネット契約（company_master_idなし企業はhubspot会社ID）' AS memo_1,
  SAFE_CAST(d.contracts_store_count AS STRING) AS memo_2, --契約店舗数
  TRUE AS is_renewal,
  10 AS status_type,
  CASE
    WHEN c.zipcode IS NOT NULL THEN c.zipcode
    ELSE SAFE_CAST(d.zip_code AS STRING) END AS zipcode,	
  CASE
    WHEN c.address IS NOT NULL THEN c.address
    ELSE d.address END AS address,
  CASE
    WHEN c.tel IS NOT NULL THEN c.tel
    ELSE d.tel END AS tel,
  CASE
    WHEN c.fax IS NOT NULL THEN c.fax
    ELSE d.fax END AS fax,
  CASE
    WHEN c.homepage_url IS NOT NULL THEN c.homepage_url
    ELSE SAFE_CAST(NULL AS STRING) END AS homepage_url,


/*精査のみで使用*/
  --president_name,
  --prefecture
FROM `itandi-data.team_sales.csv_normalized_contract_dango` AS d
LEFT JOIN `itandi-data.team_sales.normalized_keiyaku_kanrikun` AS c ON d.company_master_id = c.company_master_id
WHERE dango_company_id IS NOT NULL
ORDER BY 1;
