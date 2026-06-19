-- 検証クエリ: mu_active_data_for_looker_store
-- INTERVAL 0 MONTH修正 + GROUP BY追加の検証

-- 注意: このビューは多くのテーブルを参照するため、
-- 変更した部分（thismonth_cm, lastmonth, thismonth サブクエリ）のみを抽出して検証

-- 変更点1: INTERVAL 0 MONTH → DATE_TRUNC
-- 変更点2: lastmonth, thismonth サブクエリに GROUP BY 追加

-- 以下のクエリで差分を確認:
SELECT
  '既存ビュー行数' AS check_type,
  COUNT(*) AS cnt
FROM `itandi-data.team_bbcs.mu_active_data_for_looker_store`

UNION ALL

-- thismonth_cm の修正確認 (INTERVAL 0 MONTH)
SELECT
  'thismonth_cm_check' AS check_type,
  COUNT(DISTINCT company_master_id) AS cnt
FROM `itandi-data.team_sales.normalized_active_mu_stage`
WHERE year_month = DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH)

UNION ALL

-- lastmonth サブクエリの重複チェック（GROUP BY追加前後）
SELECT
  'lastmonth_duplicates' AS check_type,
  COUNT(*) - COUNT(DISTINCT CONCAT(CAST(company_master_id AS STRING), '_', CAST(auth_id AS STRING))) AS cnt
FROM `itandi-data.team_bbcs.normalized_mu_active_data`
WHERE year_month = DATE_SUB(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL 1 MONTH)

UNION ALL

-- thismonth サブクエリの重複チェック
SELECT
  'thismonth_duplicates' AS check_type,
  COUNT(*) - COUNT(DISTINCT CONCAT(CAST(company_master_id AS STRING), '_', CAST(auth_id AS STRING))) AS cnt
FROM `itandi-data.team_bbcs.normalized_mu_active_data`
WHERE year_month = DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH);

-- 重複が0であれば、GROUP BY追加は出力に影響なし
-- 重複が1以上の場合、JOIN時に行が増殖していた可能性あり（修正により改善）
