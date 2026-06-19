-- 検証クエリ: normalized_mucs_申込数
-- リファクタリング後のSQLと既存ビューの出力差分を確認
-- 差分が0行であれば出力一致

-- 既存ビュー → 新SQL の差分
(
  SELECT * FROM `itandi-data.wh_master_data.normalized_mucs_申込数`
  EXCEPT DISTINCT
  SELECT
    DATE_TRUNC(DATE(eh.created_at, 'Asia/Tokyo'), MONTH) AS year_month,
    DATE(eh.created_at, 'Asia/Tokyo')                    AS created_at_jp,
    CASE WHEN so.mu_company_master_id IS NULL THEN eh.company_master_id
         ELSE so.company_master_id END                    AS company_master_id,
    CASE WHEN so.mu_company_master_id IS NULL THEN mcs.name
         ELSE so.name END                                 AS name,
    IFNULL(ss.auth_id, mcs.auth_id)                      AS auth_id,
    ss.name                                               AS store_name,
    ss.address                                            AS store_address,
    COUNTIF(eh.corp = FALSE)             AS ind_count,
    COUNTIF(eh.corp = TRUE)              AS corp_count,
    COUNT(eh.id)                         AS total_entry_count,
    COUNTIF(eh.company_master_id = broker_company_master_id) AS jisya,
    COUNTIF(eh.company_master_id != broker_company_master_id) AS tasya,
    COUNTIF(entry_status_id < 200) AS not_canceled_moushikomi,
    COUNTIF(eh.corp = FALSE AND entry_status_id < 200) AS kojin_not_canceled_moushikomi,
    COUNTIF(eh.corp = TRUE AND entry_status_id < 200) AS houjin_not_canceled_moushikomi
  FROM `raw_mu_db.entry_heads` AS eh
  LEFT JOIN `raw_mu_db.maintenance_company_settings` AS mcs
    ON eh.company_master_id = mcs.company_master_id
  LEFT JOIN `raw_mu_db.maintenance_store_settings` AS ss
    ON ss.company_master_id = eh.company_master_id AND ss.auth_id = eh.auth_id
  LEFT JOIN (
    SELECT mu_company_master_id, company_master_id, name, subject
    FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
    WHERE subject = 'BB'
  ) AS so ON so.mu_company_master_id = eh.company_master_id
  WHERE eh.paper = FALSE
    AND eh.entry_status_id NOT IN (5, 206)
    AND eh.company_master_id != 327025
    AND eh.company_master_id != 9992
    AND eh.broker_auth_id NOT IN (3953, 296, 1148, 2167)
    AND eh.entry_apply_type IN (10, 20)
    AND eh.room_id IS NOT NULL
    AND (eh.company_master_id != 254647 OR DATE(eh.created_at, 'Asia/Tokyo') >= DATE '2025-08-31')
  GROUP BY 1, 2, 3, 4, 5, 6, 7
)
UNION ALL
-- 新SQL → 既存ビュー の差分
(
  SELECT
    DATE_TRUNC(DATE(eh.created_at, 'Asia/Tokyo'), MONTH) AS year_month,
    DATE(eh.created_at, 'Asia/Tokyo')                    AS created_at_jp,
    CASE WHEN so.mu_company_master_id IS NULL THEN eh.company_master_id
         ELSE so.company_master_id END                    AS company_master_id,
    CASE WHEN so.mu_company_master_id IS NULL THEN mcs.name
         ELSE so.name END                                 AS name,
    IFNULL(ss.auth_id, mcs.auth_id)                      AS auth_id,
    ss.name                                               AS store_name,
    ss.address                                            AS store_address,
    COUNTIF(eh.corp = FALSE)             AS ind_count,
    COUNTIF(eh.corp = TRUE)              AS corp_count,
    COUNT(eh.id)                         AS total_entry_count,
    COUNTIF(eh.company_master_id = broker_company_master_id) AS jisya,
    COUNTIF(eh.company_master_id != broker_company_master_id) AS tasya,
    COUNTIF(entry_status_id < 200) AS not_canceled_moushikomi,
    COUNTIF(eh.corp = FALSE AND entry_status_id < 200) AS kojin_not_canceled_moushikomi,
    COUNTIF(eh.corp = TRUE AND entry_status_id < 200) AS houjin_not_canceled_moushikomi
  FROM `raw_mu_db.entry_heads` AS eh
  LEFT JOIN `raw_mu_db.maintenance_company_settings` AS mcs
    ON eh.company_master_id = mcs.company_master_id
  LEFT JOIN `raw_mu_db.maintenance_store_settings` AS ss
    ON ss.company_master_id = eh.company_master_id AND ss.auth_id = eh.auth_id
  LEFT JOIN (
    SELECT mu_company_master_id, company_master_id, name, subject
    FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
    WHERE subject = 'BB'
  ) AS so ON so.mu_company_master_id = eh.company_master_id
  WHERE eh.paper = FALSE
    AND eh.entry_status_id NOT IN (5, 206)
    AND eh.company_master_id != 327025
    AND eh.company_master_id != 9992
    AND eh.broker_auth_id NOT IN (3953, 296, 1148, 2167)
    AND eh.entry_apply_type IN (10, 20)
    AND eh.room_id IS NOT NULL
    AND (eh.company_master_id != 254647 OR DATE(eh.created_at, 'Asia/Tokyo') >= DATE '2025-08-31')
  GROUP BY 1, 2, 3, 4, 5, 6, 7
  EXCEPT DISTINCT
  SELECT * FROM `itandi-data.wh_master_data.normalized_mucs_申込数`
);

-- 結果が0行 = 出力一致
-- 結果が1行以上 = 差分あり（要確認）
