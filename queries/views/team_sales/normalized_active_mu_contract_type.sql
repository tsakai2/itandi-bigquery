CREATE OR REPLACE VIEW `itandi-data.team_sales.normalized_active_mu_contract_type` AS
/*
MU公開中アカウントは設定内容から付帯or有償判断
非公開アカウント（導入前や開発中など）はHubspotのMU契約形態プロパティから情報取得
*/

SELECT DISTINCT
  IFNULL(result.company_master_id,hub.company_master_id) AS company_master_id,
  CASE
    WHEN IFNULL(result.company_master_id,hub.company_master_id) = 413415 THEN '有償付帯'
    WHEN result.contract_type IS NOT NULL THEN result.contract_type
    ELSE hub.contract_type_mu 
    END AS contract_type

FROM
(/*MU公開中アカウントの情報*/
  SELECT DISTINCT
    result.company_master_id,
    CASE
      WHEN ex.contract = '有償付帯' THEN '有償付帯'
      WHEN ex.contract = '付帯' THEN '付帯'
      WHEN ex.contract = '有償' THEN '有償'
      WHEN result.acc_com = '有償' THEN '有償'
      WHEN result.acc_com IN ('付帯設定なし','不明') THEN ''
      ELSE '付帯'
      END AS contract_type,
  FROM `itandi-data.wh_master_data.normalized_mucs_付帯企業情報` result
  /*特殊な契約形態（有償無償）企業を考慮
  https://docs.google.com/spreadsheets/d/12ZtZiybbBAo94Me6kbFIR-6nehH8-3_zGpwBeKI3rZs/edit#gid=679628720*/
  LEFT JOIN `itandi-data.raw_bbcs_sheets.mu_exceptional_contract_list` ex ON ex.company_master_id = result.company_master_id
) AS result

FULL JOIN
( /*非公開アカウントに契約形態持たせるために、Hubspot情報を取得*/
  SELECT 
    CASE
      WHEN so.mu_company_master_id IS NULL THEN c.company_master_id
      ELSE so.company_master_id
      END AS company_master_id,
    CASE
      WHEN contract_type_mu LIKE '%有償%' THEN '有償'
      WHEN contract_type_mu LIKE '%無償%' THEN '付帯'
      ELSE NULL END AS contract_type_mu

  FROM `itandi-data.team_sales.normalized_companies` AS c
  -- 特殊運用を考慮する(https://docs.google.com/spreadsheets/d/1LuggmSdibFBtrzRciUaNE2LchkJTSoOau0lucf2IVhg/edit#gid=0)
  LEFT JOIN
    (
      SELECT *
      FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
      WHERE subject = 'BB'
    ) AS  so ON so.mu_company_master_id = c.company_master_id 
  WHERE contract_type_mu IS NOT NULL
) AS hub
ON hub.company_master_id = result.company_master_id

WHERE IFNULL(result.company_master_id,hub.company_master_id) IS NOT NULL
ORDER BY 1


