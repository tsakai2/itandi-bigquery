-- View: itandi-data.team_sales.normalized_hubspot_owners_history
--
-- 【概要】
--   HubSpot オーナー（営業メンバー）のチーム所属履歴を月単位で管理するビュー。
--
--   データソースは 2 系統:
--   1) csv_hubspot_owners_past_history: 2024/7 以前の過去履歴（スプシ手動管理）
--      https://docs.google.com/spreadsheets/d/18yoEz-DCYdat07cjIpfCF3Iq3HhQPafHx9H7U-pc1m8/
--   2) team_sales_snapshot.normalized_hubspot_owners_*: 2024/7 以降のスナップショット
--
-- 【注意: 既知の問題】
--   ワイルドカードテーブル参照（normalized_hubspot_owners_*）を使用。
--   テーブルが追加・削除された際にクエリ結果が意図せず変わるリスクがある。
--
-- 【補足: スナップショット取得タイミング】
--   スナップショットは毎月 10 日に取得されるため、月初〜9 日は当月データが存在しない。
--   その期間は前月のデータを当月として代替する（last_month_snap_shot CTE）。
--
-- 【補足: 退職者への対応】
--   退職後はチームが付与されなくなるが、退職者の獲得数字の名寄せが崩れないよう、
--   退職後 6 ヶ月以内かつ当日より未来の月については最新チームを継続して付与する（future_team CTE）。

WITH
-- ============================================================
-- 1. 2024/7 以前の手動スプシ履歴
-- ============================================================
past AS (
  SELECT *
  FROM `team_sales_snapshot.csv_hubspot_owners_past_history`
),

-- ============================================================
-- 2. 2024/7 以降: スナップショットテーブルの全月分
-- ============================================================
snap_shot AS (
  SELECT
    PARSE_DATE('%Y%m%d', _TABLE_SUFFIX) AS year_month,
    id,
    name,
    email,
    team_name,
    team_id,
    role,
    product
  FROM `itandi-data.team_sales_snapshot.normalized_hubspot_owners_*`
),

-- ============================================================
-- 3. 当月スナップショット未作成の場合（月初〜9 日）に前月値で補完
-- ============================================================
last_month_snap_shot AS (
  SELECT
    CASE
      WHEN MAX(year_month) != DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH)
        THEN DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH)
      ELSE NULL
    END AS year_month,
    id,
    name,
    email,
    team_name,
    team_id,
    role,
    product
  FROM (
    SELECT
      PARSE_DATE('%Y%m%d', _TABLE_SUFFIX) AS year_month,
      o.id,
      name,
      email,
      team_name,
      team_id,
      role,
      product
    FROM `itandi-data.team_sales_snapshot.normalized_hubspot_owners_*` AS o
    LEFT JOIN (
      SELECT DISTINCT id
      FROM `itandi-data.team_sales_snapshot.normalized_hubspot_owners_*`
      WHERE PARSE_DATE('%Y%m%d', _TABLE_SUFFIX) >= DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH)
    ) AS this_month_data ON o.id = this_month_data.id
    WHERE this_month_data.id IS NULL
      AND PARSE_DATE('%Y%m%d', _TABLE_SUFFIX)
        = DATE_ADD(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL -1 MONTH)
    GROUP BY 1, 2, 3, 4, 5, 6, 7, 8
  )
  GROUP BY 2, 3, 4, 5, 6, 7, 8
),

-- ============================================================
-- 4. 全データのマージ（過去 + スナップショット + 前月補完）
-- ============================================================
result AS (
  SELECT * FROM past
  UNION ALL
  SELECT * FROM snap_shot
  UNION ALL
  SELECT * FROM last_month_snap_shot
),

-- ============================================================
-- 5. 各メンバーの最新チーム情報（退職後の名寄せ用）
-- ============================================================
newest AS (
  SELECT
    year_month,
    name,
    id,
    email,
    team_name AS newest_team,
    team_id,
    role       AS newest_role,
    product    AS newest_product
  FROM (
    SELECT DISTINCT
      year_month,
      name,
      id,
      email,
      team_name,
      team_id,
      role,
      product,
      ROW_NUMBER() OVER (PARTITION BY name ORDER BY year_month DESC) AS num
    FROM result
  )
  WHERE num = 1
),

-- ============================================================
-- 6. 退職後 6 ヶ月以内かつ未来月に最新チームを付与
-- ============================================================
future_team AS (
  SELECT
    date_data2.year_month,
    id,
    name,
    email,
    newest_team AS team_name,
    team_id,
    newest_role    AS role,
    newest_product AS product
  FROM newest
  CROSS JOIN (
    SELECT *
    FROM UNNEST(GENERATE_DATE_ARRAY(
      DATE_ADD(DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL 1 MONTH),
      DATE_ADD(CURRENT_DATE('Asia/Tokyo'), INTERVAL 2 MONTH),
      INTERVAL 1 MONTH
    )) AS year_month
  ) AS date_data2
  WHERE date_data2.year_month <= DATE_ADD(newest.year_month, INTERVAL 6 MONTH)
),

-- ============================================================
-- 7. 全期間データ
-- ============================================================
finaly AS (
  SELECT * FROM result
  UNION ALL
  SELECT * FROM future_team
)

SELECT DISTINCT
  finaly.year_month,
  finaly.id,
  finaly.name,
  finaly.email,
  finaly.team_name,
  finaly.team_id,
  finaly.role,
  finaly.product,
  IFNULL(`itandi-data.udf_sales.reTeam`(finaly.team_name), finaly.team_name) AS udf_team,
  `itandi-data.udf_sales.reTeam`(newest_team)                                AS newest_team,
  newest_role,
  newest_product
FROM finaly
LEFT JOIN newest ON finaly.name = newest.name
ORDER BY 2, 1 ASC;
