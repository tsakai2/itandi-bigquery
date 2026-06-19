-- ========================================================
-- 全ビュー一括検証クエリ
-- BigQuery Console で実行してください
-- ========================================================

-- 各ビューの行数を比較（重大な差異がないか確認）
-- 注意: OR NULL → COUNTIF の修正は、corp=NULLの行がある場合に結果が変わる可能性あり

WITH view_counts AS (
  -- 1. normalized_mucs_申込数
  SELECT 'normalized_mucs_申込数' AS view_name, COUNT(*) AS row_count
  FROM `itandi-data.wh_master_data.normalized_mucs_申込数`

  UNION ALL

  -- 2. normalized_mucs_送客数
  SELECT 'normalized_mucs_送客数', COUNT(*)
  FROM `itandi-data.wh_master_data.normalized_mucs_送客数`

  UNION ALL

  -- 3. normalized_mucs_駆けつけ申込数
  SELECT 'normalized_mucs_駆けつけ申込数', COUNT(*)
  FROM `itandi-data.wh_master_data.normalized_mucs_駆けつけ申込数`

  UNION ALL

  -- 4. 主要KPI指標_NRR_プロダクト別
  SELECT '主要KPI指標_NRR_プロダクト別', COUNT(*)
  FROM `itandi-data.team_corporate_planning.主要KPI指標_NRR_プロダクト別`

  UNION ALL

  -- 5. 主要KPI指標_NRR_事業部別
  SELECT '主要KPI指標_NRR_事業部別', COUNT(*)
  FROM `itandi-data.team_corporate_planning.主要KPI指標_NRR_事業部別`

  UNION ALL

  -- 6. 主要KPI指標_GRR_プロダクト別
  SELECT '主要KPI指標_GRR_プロダクト別', COUNT(*)
  FROM `itandi-data.team_corporate_planning.主要KPI指標_GRR_プロダクト別`

  UNION ALL

  -- 7. 主要KPI指標_GRR_事業部別
  SELECT '主要KPI指標_GRR_事業部別', COUNT(*)
  FROM `itandi-data.team_corporate_planning.主要KPI指標_GRR_事業部別`

  UNION ALL

  -- 8. mu_active_data_for_looker_store
  SELECT 'mu_active_data_for_looker_store', COUNT(*)
  FROM `itandi-data.team_bbcs.mu_active_data_for_looker_store`

  UNION ALL

  -- 9. normalized_futai_details
  SELECT 'normalized_futai_details', COUNT(*)
  FROM `itandi-data.team_corporate_planning.normalized_futai_details`

  UNION ALL

  -- 10. base_MRR_MU_option
  SELECT 'base_MRR_MU_option', COUNT(*)
  FROM `itandi-data.team_sales.base_MRR_MU_option`

  UNION ALL

  -- 11. mu_webratio_by_company_and_offer_deal_type
  SELECT 'mu_webratio_by_company_and_offer_deal_type', COUNT(*)
  FROM `itandi-data.team_sales.mu_webratio_by_company_and_offer_deal_type`

  UNION ALL

  -- 12. 主要KPI指標_企業付帯会社別_申込送客数
  SELECT '主要KPI指標_企業付帯会社別_申込送客数', COUNT(*)
  FROM `itandi-data.team_corporate_planning.主要KPI指標_企業付帯会社別_申込送客数`
)

SELECT * FROM view_counts
ORDER BY view_name;

-- ========================================================
-- 重要: OR NULL 修正による影響確認
-- corp = NULL のレコードがあるか確認
-- ========================================================

-- SELECT
--   'entry_heads with corp=NULL' AS check_type,
--   COUNT(*) AS cnt
-- FROM `raw_mu_db.entry_heads`
-- WHERE corp IS NULL
--   AND paper = FALSE
--   AND entry_status_id NOT IN (5, 206);
