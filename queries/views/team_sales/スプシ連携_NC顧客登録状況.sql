-- View: itandi-data.team_sales.スプシ連携_NC顧客登録状況
--
-- 【概要】
--   NC（ノマクラ）顧客登録状況のスプシ連携ビュー。
--   更新頻度: AM 7〜8:00/日、管理者: 鬼塚さん
--   用途: NC顧客登録情報の進捗を追う用（admin表示値を再現）
--
-- 【スプシ URL】
--   https://docs.google.com/spreadsheets/d/17gTz4F9HJRROafjRZ_u03ip1r2mqMvxFZ862Ne9Lw6o/
--
-- 【ビジネスロジック】
--   - 契約期間内の登録数のみカウント（新規/更新/巻直し契約に絞る）
--   - マージ分は10%まで控除を認める（料金計算ルール）
--   - 月初以外スタートの場合は日割り期間を別計算
--
-- 【特殊運用: company_id の手動マッピング】
--   - 1368 / b90b72af-... → 29768 (レックス大興)
--   - 41 / f4d64d2c-... → 263234 (Live design)
--   - 35 / bdd70481-... → 24114 (エリオン)

WITH
-- ============================================================
-- 契約管理くん: NC 最新契約のみ抽出（新規/更新/巻直し に絞る）
-- ============================================================
nc_c AS (
  SELECT *
  FROM (
    SELECT
      CASE
        WHEN company_id = 1368 THEN 29768
        WHEN company_id = 41 THEN 263234
        WHEN company_id = 35 THEN 24114
        WHEN so.mu_company_master_id IS NULL THEN cm.company_master_id
        ELSE so.company_master_id
      END AS company_master_id,
      contract_month,
      DATE_DIFF(end_date, CURRENT_DATE('Asia/Tokyo'), MONTH) AS rest_contract_month,
      start_date,
      end_date,
      CASE
        WHEN SUBSTR(CAST(start_date AS STRING), 9, 2) = '01' THEN start_date
        ELSE DATE_TRUNC(DATE_ADD(start_date, INTERVAL 1 MONTH), MONTH)
      END AS next_start_date,
      CASE
        WHEN SUBSTR(CAST(start_date AS STRING), 9, 2) = '01' THEN NULL
        ELSE start_date
      END AS daily_start_date,
      ROW_NUMBER() OVER (
        PARTITION BY IF(so.mu_company_master_id IS NULL, cm.company_master_id, so.company_master_id)
        ORDER BY end_date DESC
      ) AS num
    FROM `itandi-data.team_sales.normalized_contract` AS cm
    LEFT JOIN (
      SELECT * FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
      WHERE subject = 'NC'
    ) AS so ON so.mu_company_master_id = cm.company_master_id
    WHERE product_code = 'NC'
      AND (contract_name LIKE '%新規%' OR contract_name LIKE '%更新%' OR contract_name LIKE '%巻直し%')
    ORDER BY 1, 3 DESC
  )
  WHERE num = 1
),

-- ============================================================
-- NC データベース: 顧客登録数（契約期間内のみ、マージ10%控除ルール適用）
-- ============================================================
nc AS (
  SELECT
    company_master_id,
    SUM(nc_number_of_customers) AS nc_number_of_customers,
    SUM(daily_nc_number_of_customers) AS daily_nc_number_of_customers,
    SUM(nc_number_of_customers_this_month) AS nc_number_of_customers_this_month,
    SUM(nc_number_of_customers_before_1month) AS nc_number_of_customers_before_1month,
    SUM(nc_number_of_customers_before_2month) AS nc_number_of_customers_before_2month
  FROM (
    SELECT
      base.company_master_id AS company_master_id,
      base.created_at AS month,
      CASE
        WHEN base.created_at BETWEEN DATE_TRUNC(next_start_date, MONTH) AND DATE_TRUNC(end_date, MONTH)
        THEN SUM(base.ttl_customer)
        ELSE NULL
      END AS nc_number_of_customers,
      CASE
        WHEN base.created_at BETWEEN DATE_ADD(next_start_date, INTERVAL -1 MONTH) AND daily_start_date
        THEN SUM(base.cnt)
        ELSE NULL
      END AS daily_nc_number_of_customers,
      CASE
        WHEN base.created_at = DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH)
        THEN SUM(base.ttl_customer)
        ELSE NULL
      END AS nc_number_of_customers_this_month,
      CASE
        WHEN base.created_at = DATE_ADD(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL -1 MONTH)
          AND DATE_TRUNC(next_start_date, MONTH) <= DATE_ADD(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL -1 MONTH)
        THEN SUM(base.ttl_customer)
        ELSE NULL
      END AS nc_number_of_customers_before_1month,
      CASE
        WHEN base.created_at = DATE_ADD(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL -2 MONTH)
          AND DATE_TRUNC(next_start_date, MONTH) <= DATE_ADD(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL -2 MONTH)
        THEN SUM(base.ttl_customer)
        ELSE NULL
      END AS nc_number_of_customers_before_2month
    FROM (
      SELECT
        a.year_month AS created_at,
        a.company_master_id,
        a.store_master_id,
        a.name AS store_name,
        a.cnt,
        b.cnt AS cnt_marge,
        CEILING(a.cnt * 0.1) AS celing_a,
        SAFE_SUBTRACT(a.cnt,
          CASE
            WHEN b.cnt IS NULL THEN 0
            WHEN b.cnt <= CEILING(a.cnt * 0.1) THEN b.cnt
            ELSE CEILING(a.cnt * 0.1)
          END
        ) AS ttl_customer
      FROM (
        SELECT
          DATE_TRUNC(DATE(cc.created_at, 'Asia/Tokyo'), MONTH) AS year_month,
          CASE
            WHEN so.mu_company_master_id IS NULL THEN sm.company_master_id
            ELSE so.company_master_id
          END AS company_master_id,
          sm.id AS store_master_id,
          sm.name,
          COUNT(*) AS cnt
        FROM `itandi-data.raw_nc_db.follow_up_client_clients` AS cc
        LEFT JOIN `itandi-data.raw_nc_db.follow_up_client_stores` AS s ON cc.account_id = s.account_id
        LEFT JOIN `raw_nc_db.accounts` a ON a.id = s.account_id
        LEFT JOIN `raw_itandi_accounts_db.accounts` AS ia ON ia.id = a.auth_id
        LEFT JOIN `raw_bk_db.store_masters` AS sm ON ia.store_master_id = sm.id
        LEFT JOIN (
          SELECT * FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
          WHERE subject = 'NC'
        ) AS so ON so.mu_company_master_id = sm.company_master_id
        GROUP BY 1, 2, 3, 4
      ) AS a
      LEFT JOIN (
        SELECT
          DATE_TRUNC(year_month_day, MONTH) AS year_month,
          company_master_id,
          store_master_id,
          name,
          SUM(cnt) AS cnt
        FROM `itandi-data.wh_master_data.normalized_nccs_マージされた顧客数`
        GROUP BY 1, 2, 3, 4
      ) AS b
        ON a.company_master_id = b.company_master_id
        AND a.year_month = b.year_month
        AND a.store_master_id = b.store_master_id
    ) AS base
    LEFT JOIN nc_c ON base.company_master_id = nc_c.company_master_id
    GROUP BY 1, 2, base.created_at, next_start_date, end_date, daily_start_date
  )
  WHERE company_master_id IS NOT NULL
  GROUP BY 1
)

SELECT DISTINCT
  -- 会社情報
  c.finaly_company_master_id AS company_master_id,
  c.company_name,
  c.address,
  ncs.hubspot_id,
  nc_c.start_date AS newest_start_date,
  nc_c.end_date AS newest_end_date,
  deals.nc_cs_member,

  -- プラン
  deals.nc_keiyakuplan,
  deals.nc_choka_plan,
  nc_c.contract_month,
  nc_c.rest_contract_month,

  -- 登録状況
  SAFE_MULTIPLY(SAFE_CAST(deals.plan_number AS INT64), nc_c.contract_month) AS max_nc_number_of_customers,
  nc.nc_number_of_customers,
  SAFE_DIVIDE(
    nc_number_of_customers,
    SAFE_MULTIPLY(SAFE_CAST(deals.plan_number AS INT64), nc_c.contract_month)
  ) AS rate,
  nc.daily_nc_number_of_customers,
  SAFE_ADD(
    IFNULL(nc.nc_number_of_customers, 0),
    IFNULL(nc.daily_nc_number_of_customers, 0)
  ) AS ttl,
  SAFE_DIVIDE(
    SAFE_ADD(IFNULL(nc.nc_number_of_customers, 0), IFNULL(nc.daily_nc_number_of_customers, 0)),
    SAFE_MULTIPLY(SAFE_CAST(deals.plan_number AS INT64), nc_c.contract_month)
  ) AS ttl_rate,
  nc_number_of_customers_this_month,
  nc_number_of_customers_before_1month,
  nc_number_of_customers_before_2month,

  -- 取引情報・確認情報
  deals.deal_id,
  deals.deal_stage,
  CASE
    WHEN hubspot_id IS NOT NULL AND deal_id IS NULL THEN '取引なし'
    WHEN hubspot_id IS NOT NULL AND deal_id IS NOT NULL AND nc_keiyakuplan IS NULL THEN 'プラン未入力'
    WHEN hubspot_id IS NULL AND deal_id IS NULL THEN 'cmid見直し'
    ELSE NULL
  END AS check

FROM (
  -- ============================================================
  -- 契約情報に特殊運用の company_master_id を適用
  -- ============================================================
  SELECT *,
    CASE
      WHEN company_id IN ('1368', 'b90b72af-481a-11f0-9086-0a1c3f94a23e') THEN 29768
      WHEN company_id IN ('41', 'f4d64d2c-481a-11f0-9086-0a1c3f94a23e') THEN 263234
      WHEN company_id IN ('35', 'bdd70481-481a-11f0-9086-0a1c3f94a23e') THEN 24114
      WHEN so.mu_company_master_id IS NULL THEN cm.company_master_id
      ELSE so.company_master_id
    END AS finaly_company_master_id
  FROM `itandi-data.team_sales.normalized_contract_utilizationInfo` AS cm
  LEFT JOIN (
    SELECT * FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
    WHERE subject = 'NC'
  ) AS so ON so.mu_company_master_id = cm.company_master_id
) AS c

LEFT JOIN `itandi-data.team_sales.normalized_companies` AS ncs
  ON ncs.company_master_id = c.finaly_company_master_id
LEFT JOIN nc_c ON c.finaly_company_master_id = nc_c.company_master_id
LEFT JOIN nc ON c.finaly_company_master_id = nc.company_master_id

-- ============================================================
-- HubSpot: ノマクラCS パイプライン
-- ============================================================
LEFT JOIN (
  SELECT
    company_id,
    company_master_id,
    id AS deal_id,
    nc_keiyakuplan,
    nc_choka_plan,
    nc_csm_success_member AS nc_cs_member,
    CASE
      WHEN nc_keiyakuplan = '無制限' THEN NULL
      ELSE nc_keiyakuplan
    END AS plan_number,
    deal_stage
  FROM `team_sales.normalized_deals`
  WHERE pipeline = 'ノマクラCS'
    AND deal_stage != '【使用不可】更新'
    AND deal_stage != '契約終了（チャーン）'
) AS deals ON ncs.hubspot_id = deals.company_id

WHERE c.product_code = 'NC'
  AND c.churn_flag IS NULL
ORDER BY 1, 8 DESC;
