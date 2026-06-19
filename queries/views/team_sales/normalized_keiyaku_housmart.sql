-- View: itandi-data.team_sales.normalized_keiyaku_housmart

/*
 ・ハウスマートの請求情報
 毎月〜10日前後に更新
 元データが請求月ベースのため、base_contract_utilizationInfoとunion allできるようにする
 https://docs.google.com/spreadsheets/d/1_b4k3u0pRO1fXnWGoFrjYw5Vh1QGxovuQmEHcn3z4xs/edit#gid=338196697
 アップセル、ダウンセル、日割りなどはこちらで判断できないので考慮なし
 https://ga-technologies.slack.com/archives/C069KB1KAR2/p1707821224229489?thread_ts=1705314263.952819&cid=C069KB1KAR2
 */
WITH import_csv_normalized_contract_housmart AS (
  SELECT
    * EXCEPT(company_master_id, housmart_company_id),
    SAFE_CAST(company_master_id as integer) AS company_master_id,
    SAFE_CAST(housmart_company_id as integer) AS housmart_company_id,
  FROM
    `itandi-data.team_sales.csv_normalized_contract_housmart`
),

base_contracts AS(
  SELECT
    'ハウスマート' AS db_name,
    DATE_TRUNC(h.year_month, MONTH) AS year_month, --元データが月末のため
    CASE
      WHEN c.company_id IS NOT NULL THEN c.company_id
      ELSE h.housmart_company_id
    END AS company_id, --契約管理がある場合は契約管理くんIDになるよう調整
    h.company_master_id,
    CASE
      WHEN c.company_name IS NOT NULL THEN c.company_name
      ELSE h.company_name
    END AS company_name,
    c.zipcode AS zipcode, --元データにないため
    CASE
      WHEN c.address IS NOT NULL THEN c.address
      ELSE h.address
    END AS address,
    h.deal_id,
    h.start_date,
    h.end_date,
    h.base_churn_flag,
    /*
before
・PropoCloud初期費用
・PropoCloud利用料金
・2秒でブッカク：初期費用
・2秒でブッカク：月額費用
・データベース利用料
・Datable連携
・その他：受託業務

after
・追客支援システム：初期費用（PropoCloud）
・追客支援システム：月額費用（PropoCloud）
・接客支援システム：初期費用（PropoCloud）
・接客支援システム:月額費用（PropoCloud）
・媒介契約管理システム：初期費用（PropoCloud）
・媒介契約管理システム：月額費用（PropoCloud）
・2秒でブッカク：初期費用
・2秒でブッカク：月額費用
・データベース利用料（PropoCloud）
・Datable連携（PropoCloud）
・その他：受託業務
     */
    CASE
      WHEN h.contract_name LIKE '%PropoCloud%'
        OR h.contract_name LIKE '%追客支援システム%'
        OR h.contract_name LIKE '%接客支援システム%'
        OR h.contract_name LIKE '%媒介契約管理システム%'
        OR h.contract_name LIKE '%データベース利用料%'
        OR h.contract_name LIKE '%Datable連携%'
        THEN 'PropoCloud'
      WHEN h.contract_name LIKE '%2秒%' THEN '2S'
      ELSE h.contract_name
    END AS product_code,
    CASE
      WHEN h.contract_name LIKE '%初期費用%' THEN SAFE_CAST(h.fee AS INT64)
      ELSE 0
    END AS Initial_cost,
    CASE
      WHEN h.contract_name NOT LIKE '%初期費用%' THEN SAFE_CAST(h.fee AS INT64)
      ELSE 0
    END AS MRR,
  FROM
    import_csv_normalized_contract_housmart AS h
    LEFT JOIN (
      SELECT
        DISTINCT company_id,
        company_master_id,
        company_name,
        address,
        zipcode
      FROM
        `itandi-data.team_sales.normalized_keiyaku_kanrikun`
    ) AS c ON h.company_master_id = c.company_master_id
  ORDER BY
    3,
    2
),
finaly_Initial_cost AS(
  SELECT
    DISTINCT year_month,
    company_id,
    company_master_id,
    company_name,
    product_code,
    SUM(Initial_cost) AS Initial_cost,
  FROM
    base_contracts AS base
  WHERE
    Initial_cost >= 1
  GROUP BY
    1,
    2,
    3,
    4,
    5
),
finaly_MRR AS(
  SELECT
    DISTINCT db_name,
    year_month,
    company_id,
    company_master_id,
    company_name,
    zipcode,
    address,
    product_code,
    SUM(MRR) AS MRR,
    null AS MRR_churn -- 0→nullに後段データのために変更
  FROM
    base_contracts
  GROUP BY
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8
  ORDER BY
    3,
    2
),
finaly_churn AS(
  SELECT
    DISTINCT db_name,
    churn_year_month AS year_month,
    company_id,
    company_master_id,
    company_name,
    zipcode,
    address,
    product_code,
    null AS MRR,
    -- 0→nullに後段データのために変更
    MRR_churn,
  FROM
    (
      SELECT
        DISTINCT *,
        CASE
          WHEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) = next_year_month THEN NULL
          WHEN next_year_month IS NULL
          AND base.year_month <= CURRENT_DATE("Asia/Tokyo") THEN DATE_ADD(base.year_month, INTERVAL 1 MONTH)
          WHEN DATE_ADD(year_month, INTERVAL 1 MONTH) != next_year_month THEN DATE_ADD(base.year_month, INTERVAL 1 MONTH)
          ELSE NULL
        END AS churn_year_month,
        --year_monthを1ヶ月ずらして翌月契約なければチャーン
        CASE
          WHEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) = next_year_month THEN NULL
          WHEN next_mrr IS NULL
          AND base.year_month <= CURRENT_DATE("Asia/Tokyo") THEN MRR
          WHEN DATE_ADD(base.year_month, INTERVAL 1 MONTH) != next_year_month THEN MRR
          ELSE NULL
        END AS MRR_churn,
      FROM
        (
          SELECT
            DISTINCT db_name,
            year_month,
            company_id,
            company_master_id,
            company_name,
            zipcode,
            address,
            product_code,
            MRR,
            LEAD (year_month, 1) OVER (
              PARTITION BY company_id,
              product_code
              ORDER BY
                year_month
            ) AS next_year_month,
            LEAD (MRR, 1) OVER (
              PARTITION BY company_id,
              product_code
              ORDER BY
                year_month
            ) AS next_mrr,
          FROM
            finaly_MRR
        ) AS base
    )
  WHERE
    churn_year_month IS NOT NULL
),
finaly AS(
  SELECT
    *
  FROM
    finaly_MRR
  UNION
  ALL
  SELECT
    *
  FROM
    finaly_churn
)
SELECT
  DISTINCT base.db_name,
  base.year_month,
  base.company_id,
  base.company_master_id,
  base.company_name,
  base.zipcode,
  base.address,
  base.product_code,
  SUM(ic.Initial_cost) AS Initial_cost,
  base.MRR,
  SAFE_ADD(
    IFNULL(SUM(ic.Initial_cost), 0),
    IFNULL(base.MRR, 0)
  ) AS Monthly_cost,
  base.MRR_churn,
  start.start_flag
FROM
  finaly AS base
  LEFT JOIN finaly_Initial_cost AS ic --初期費用
  ON ic.year_month = base.year_month
  AND ic.company_id = base.company_id
  AND ic.product_code = base.product_code
  LEFT JOIN --契約開始フラグ(月額費用で確認）
  (
    SELECT
      DISTINCT *
    FROM
      (
        SELECT
          DISTINCT CASE
            WHEN DATE_SUB(base.year_month, INTERVAL 1 MONTH) = before_year_month THEN NULL
            WHEN DATE_SUB(base.year_month, INTERVAL 1 MONTH) != before_year_month THEN 1
            WHEN before_year_month IS NULL
            AND base.year_month IS NOT NULL THEN 1
            ELSE NULL
          END AS start_flag,
          --year_monthを1ヶ月ずらして前月契約なければ開始
          base.company_id,
          base.product_code,
          base.year_month,
        FROM
          (
            SELECT
              DISTINCT year_month,
              company_id,
              product_code,
              LAG (year_month, 1) OVER (
                PARTITION BY company_id,
                product_code
                ORDER BY
                  year_month
              ) AS before_year_month,
            FROM
              finaly
          ) AS base
      )
    WHERE
      start_flag >= 1
  ) AS start ON start.year_month = base.year_month
  AND start.company_id = base.company_id
  AND start.product_code = base.product_code
GROUP BY
  1,
  2,
  3,
  4,
  5,
  6,
  7,
  8,
  10,
  12,
  13
ORDER BY
  3,
  2;
