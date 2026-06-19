-- View: itandi-data.new_simplified.base_MRR_MU
--
-- 【概要】
--   MU（申込受付くん）の月次 MRR サマリー。
--   基本MRR + 無償MU付帯料金（送客数 × 管理戸数帯単価）+ 有償MU従量課金を統合。
--   依存先を new_simplified.normalized_contract_utilizationInfo に変更（層数削減）。
--
-- 【MU 付帯単価テーブル（kyojuuyou_kanrikosu ベース）】
--   1〜100戸: 4,044円 / 101〜500戸: 3,893円 / 501〜1,000戸: 3,657円
--   1,001〜3,000戸: 2,822円 / 3,001〜5,000戸: 2,401円
--   5,001〜10,000戸: 2,328円 / 10,001〜100,000戸: 1,481円
--   100,001〜: 1,266円
--
-- 【注意: 既知の問題】
--   GROUP BY に番号指定あり（詳細は problems_simplified_views.md 参照）。
--   既存ビューの `team_sales.normalized_contract_utilizationInfo` への参照で
--   プロジェクト ID が欠落している点も修正済み。

CREATE OR REPLACE VIEW `itandi-data.new_simplified.base_MRR_MU` AS
SELECT DISTINCT
  cu.year_month,
  cu.company_id,
  cu.company_master_id,
  cu.company_name,

  -- 契約フラグ
  cu.start_flag     AS mu_flag_start,
  cu.ongoing_flag   AS mu_flag_ongoing,
  cu.churn_flag     AS mu_flag_churn,
  cu.upsell_flag    AS mu_flag_upsell,
  cu.downsell_flag  AS mu_flag_downsell,

  -- MRR 変動額
  cu.churn_MRR      AS mu_churn_MRR,
  cu.upsell_MRR     AS mu_upsell_MRR,
  cu.downsell_MRR   AS mu_downsell_MRR,
  cu.start_MRR      AS mu_start_MRR,

  s.churn_rate                AS mu_churn_rate,
  s.churn_rate_year_ave       AS mu_churn_rate_year_ave,

  -- 無償MU付帯料金（送客数 × 管理戸数帯単価）
  IFNULL(muf.cnt_soukyaku, 0) AS muf_cnt_soukyaku,
  IFNULL(muf.unit_price,   0) AS muf_unit_price,
  IFNULL(muf.fee,          0) AS muf_fee,

  -- 有償MU従量課金
  IFNULL(muy.count_moushikomi,       0) AS muy_cnt_moushikomi,
  IFNULL(muy.room_entry_unit_price,  0) AS muy_room_entry_unit_price,
  IFNULL(muy.fee,                    0) AS muy_fee,

  -- 基本 MRR・初期費用
  IFNULL(cu.Initial_cost, 0)            AS mu_Initial_cost,
  IFNULL(cu.MRR, 0)                     AS mu_MRR,

  -- 合計（初期費用 + 基本MRR + 付帯料金 + 従量課金）
  SAFE_ADD(SAFE_ADD(SAFE_ADD(
    IFNULL(cu.MRR, 0), IFNULL(muf.fee, 0)), IFNULL(muy.fee, 0)),
    IFNULL(cu.Initial_cost, 0))         AS ttl_month_mu,
  SAFE_ADD(SAFE_ADD(
    IFNULL(cu.MRR, 0), IFNULL(muf.fee, 0)), IFNULL(muy.fee, 0)) AS ttl_mrr_mu

FROM (
  -- MU / MU_free を会社単位に集約（重複排除）
  SELECT
    cu.year_month,
    cu.company_id,
    cu.company_master_id,
    cu.company_name,
    MAX(cu.start_flag)                        AS start_flag,
    MAX(cu.ongoing_flag)                      AS ongoing_flag,
    MAX(cu.churn_flag)                        AS churn_flag,
    MAX(cu.upsell_flag)                       AS upsell_flag,
    MAX(cu.downsell_flag)                     AS downsell_flag,
    SUM(IFNULL(cu.churn_MRR,    0))           AS churn_MRR,
    SUM(IFNULL(cu.upsell_MRR,   0))           AS upsell_MRR,
    SUM(IFNULL(cu.downsell_MRR, 0))           AS downsell_MRR,
    SUM(IFNULL(cu.start_MRR,    0))           AS start_MRR,
    SUM(IFNULL(cu.Initial_cost, 0))           AS Initial_cost,
    SUM(IFNULL(cu.Monthly_cost, 0))           AS MRR
  FROM `itandi-data.new_simplified.normalized_contract_utilizationInfo` AS cu
  WHERE cu.product_code IN ('MU', 'MU_free')
  GROUP BY
    cu.year_month,
    cu.company_id,
    cu.company_master_id,
    cu.company_name
) AS cu

-- チャーン率（スプシ連携データ）
LEFT JOIN (
  SELECT DISTINCT
    cu2.year_month,
    s1.churn_rate,
    s1.churn_rate_year_ave
  FROM `itandi-data.new_simplified.normalized_contract_utilizationInfo` AS cu2
  LEFT JOIN `itandi-data.raw_sales_sheets.base_contract_utilizationInfo_yearmonth_sheets` AS s1
    ON cu2.year_month = s1.year_month AND cu2.product_code = s1.product_code
  WHERE cu2.product_code = 'MU'
    AND s1.churn_rate IS NOT NULL
) AS s ON cu.year_month = s.year_month

-- MU 付帯料金（無償: 送客数 × 管理戸数帯単価）
LEFT JOIN (
  SELECT
    month,
    company_master_id,
    name,
    kyojuuyou_kanrikosu,
    unit_price,
    SUM(cnt_soukyaku)                          AS cnt_soukyaku,
    SAFE_MULTIPLY(SUM(cnt_soukyaku), unit_price) AS fee
  FROM (
    SELECT
      m.year_month AS month,
      m.company_master_id,
      m.name,
      nc.kyojuuyou_kanrikosu,
      m.soukyaku AS cnt_soukyaku,
      -- 管理戸数帯別単価（変更時は スプシ連携_企画_契約プロダクト_概算請求金額突合用 も要確認）
      CASE
        WHEN nc.kyojuuyou_kanrikosu BETWEEN 1      AND 100     THEN 4044
        WHEN nc.kyojuuyou_kanrikosu BETWEEN 101    AND 500     THEN 3893
        WHEN nc.kyojuuyou_kanrikosu BETWEEN 501    AND 1000    THEN 3657
        WHEN nc.kyojuuyou_kanrikosu BETWEEN 1001   AND 3000    THEN 2822
        WHEN nc.kyojuuyou_kanrikosu BETWEEN 3001   AND 5000    THEN 2401
        WHEN nc.kyojuuyou_kanrikosu BETWEEN 5001   AND 10000   THEN 2328
        WHEN nc.kyojuuyou_kanrikosu BETWEEN 10001  AND 100000  THEN 1481
        WHEN nc.kyojuuyou_kanrikosu BETWEEN 100001 AND 1000000 THEN 1266
        ELSE NULL
      END AS unit_price
    FROM (
      SELECT DISTINCT
        company_master_id,
        name,
        auth_id,
        year_month,
        SUM(soukyaku)        AS soukyaku,
        SUM(kojin_soukyaku)  AS kojin_soukyaku,
        SUM(houjin_soukyaku) AS houjin_soukyaku
      FROM `itandi-data.wh_master_data.normalized_mucs_送客数`
      GROUP BY 1, 2, 3, 4
    ) AS m
    LEFT JOIN `itandi-data.team_sales.normalized_hubspot_companies_unique_cmid_BB` AS nc
      ON nc.company_master_id = m.company_master_id
  )
  GROUP BY month, company_master_id, name, kyojuuyou_kanrikosu, unit_price
) AS muf ON cu.company_master_id = muf.company_master_id AND cu.year_month = muf.month

-- MU 有償従量課金
LEFT JOIN `itandi-data.wh_master_data.normalized_mucs_有償契約従量課金` AS muy
  ON cu.company_master_id = muy.company_master_id AND cu.year_month = muy.month

GROUP BY
  cu.year_month, cu.company_id, cu.company_master_id, cu.company_name,
  mu_flag_start, mu_flag_ongoing, mu_flag_churn, mu_flag_upsell, mu_flag_downsell,
  mu_churn_MRR, mu_upsell_MRR, mu_downsell_MRR, mu_start_MRR,
  mu_churn_rate, mu_churn_rate_year_ave,
  muf_cnt_soukyaku, muf_unit_price, muf_fee,
  muy_cnt_moushikomi, muy_room_entry_unit_price, muy_fee,
  mu_Initial_cost, mu_MRR, ttl_month_mu, ttl_mrr_mu
ORDER BY cu.company_id, cu.year_month DESC;
