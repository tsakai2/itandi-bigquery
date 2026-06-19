CREATE OR REPLACE VIEW `itandi-data.team_sales.normalized_hubspot_companies_unique_cmid_BB` AS
/*BB・NSK用*/
SELECT *,
FROM `itandi-data.team_sales.normalized_companies_cached`
WHERE hubspot_id NOT IN (6164243540, 9342471431) --同じcmid調整（チェック・ライフ、チェック・リーシング、合同会社ｓｂｔｂ、株式会社エスビーティービー）
