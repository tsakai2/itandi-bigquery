-- View: itandi-data.team_sales.normalized_keiyaku_kanrikun

/*
商品名：ITANDI BB 設定費用　
〜2024/3末：ITANDI BBアカウントの設定費用込み（MU、NKそれぞれの初期費用に入る）
2024/4〜：ITANDI BBアカウントの設定費用入らない
https://ga-technologies.slack.com/archives/C01PBNA7Z60/p1711954822230819?thread_ts=1711954731.680959&cid=C01PBNA7Z60
*/


  SELECT 
    /*契約明細*/
    '契約管理くん' AS db_name,
    --基本情報
    c.company_id,--契約管理くんのcompany id
    cm.company_master_id,
    cm.name AS company_name,--会社名
    c.id AS contract_id,--契約ID
    c.name AS contract_name,--契約名
    
    --日付
    DATE(c.created_at,'Asia/Tokyo') AS created_date,--作成日
    c.start_date,--契約開始日
    c.end_date, -- `契約終了日
    DATE_DIFF (
      DATE_TRUNC(DATE_ADD(c.end_date, INTERVAL 1 MONTH),MONTH), 
      --月内契約スタート時、翌月1日からスタートになるよう調整（※月内分は日割りになるため）
      ( CASE 
          WHEN SUBSTR(CAST(c.start_date AS STRING),9,2) = '01'THEN c.start_date --契約開始日が1日だったらそのまま
          ELSE DATE_TRUNC(DATE_ADD(c.start_date, INTERVAL 1 MONTH),MONTH) END --契約開始日が1日以外だったら翌月1日設定 
      ) ,MONTH ) AS contract_month,--各契約レコードの契約期間
    c.first_charge_date, -- 初回請求日
    adjustment_year_month,--調整年月
    DATE(discarded_at,'Asia/Tokyo') AS discarded_at, --値があるのは契約管理レコードを削除した対象のため、カウントに含めない

    --プロダクト
    CASE
      WHEN c.name LIKE '%BB掲載(データ連動)%' THEN 'BB' --BB掲載のみの時、この名称契約があると「データ連動プロダクト」のコードが入ってしまうため（例：https://sales.itandi.org/companies/355/contracts/15534/edit）
      ELSE i.product_code END AS product_code,--商品コード
    i.name AS contract_item_name, -- 商品名
    CASE 
        WHEN i.name LIKE '%イタンジRPAサービス(RD)%' THEN 'イタンジRPAサービス_RD'
        WHEN i.name LIKE '%イタンジRPAサービス(PC)%' THEN 'イタンジRPAサービス_PC'
        WHEN i.name LIKE '%更新退去くん 退去オプション%' THEN 'KT_退去機能'
        WHEN i.name LIKE '%更新退去くん 更新オプション%' THEN 'KT_更新機能'
        WHEN i.name = '更新退去くん' THEN 'KT_マイページ'
        WHEN i.name LIKE '%立会代行プラン%' THEN 'NSK_立会'
        WHEN i.name LIKE '%おまかせプラン%' THEN 'NSK_おまかせプラン'
        WHEN i.name LIKE '%付帯%' THEN '付帯'
        WHEN i.name LIKE '%一括出稿くん%' THEN 'IKS'
        WHEN i.name LIKE '%ラビーネット%' THEN 'ラビーネット'
        ELSE product_code END AS product_type,-- 各オプションがproduct codeだけでは判断できないため、タイプだけ別途抽出
    
    --費用・売上関連
    IFNULL(ci.sales,0) AS unit_cost,--単価
    ci.quantity, -- 数量
    ci.sales_type,--売上種類番号
    CASE ci.sales_type
        WHEN 0 THEN '無料'
        WHEN 1 THEN '初期費用'
        WHEN 2 THEN '日割金額'
        WHEN 3 THEN '月額費用'
        WHEN 4 THEN '売上調整（月額）'
        WHEN 5 THEN '請求調整'
        WHEN 6 THEN '売上調整（初期）'
        WHEN 9 THEN 'その他'
    END AS sales_type_name,--売上種類内訳
    CASE WHEN ci.sales_type = 1 THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS Initial_cost,--初期費用
    CASE WHEN ci.sales_type IN (0,3) THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS MRR, --月額費用
    CASE WHEN ci.sales_type = 2 THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS MRR_daily_cost,--月額費用（日割り）
    CASE WHEN ci.sales_type = 6 THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS adjustment_Initial_cost, --初期費用（調整）
    CASE WHEN ci.sales_type = 4 THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS adjustment_MRR_cost,--月額費用（調整）
    --オプション別金額（KT、NSKのみ）
    CASE WHEN ci.sales_type = 1 AND i.name = '更新退去くん' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS Initial_cost_kt_mypage,
    CASE WHEN ci.sales_type = 1 AND i.name LIKE '%更新退去くん 更新オプション%' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS Initial_cost_kt_update,
    CASE WHEN ci.sales_type = 1 AND i.name LIKE '%更新退去くん 退去オプション%' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS Initial_cost_kt_out,
    CASE WHEN ci.sales_type = 1 AND i.name LIKE '%立会代行プラン%' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS Initial_cost_nsk_tachiai,
    CASE WHEN ci.sales_type = 1 AND i.name LIKE '%おまかせプラン%' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS Initial_cost_nsk_op,

    CASE WHEN ci.sales_type IN (0,3) AND i.name = '更新退去くん' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END 　AS MRR_kt_mypage,
    CASE WHEN ci.sales_type IN (0,3) AND i.name LIKE '%更新退去くん 更新オプション%' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END 　AS MRR_kt_update,
    CASE WHEN ci.sales_type IN (0,3) AND i.name LIKE '%更新退去くん 退去オプション%' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END 　AS MRR_kt_out,
    CASE WHEN ci.sales_type IN (0,3) AND i.name LIKE '%立会代行プラン%' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END 　AS MRR_nsk_tachiai,
    CASE WHEN ci.sales_type IN (0,3) AND i.name LIKE '%おまかせプラン%' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END 　AS MRR_nsk_op, 

    CASE WHEN ci.sales_type = 2 AND i.name = '更新退去くん' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS MRR_daily_cost_kt_mypage,
    CASE WHEN ci.sales_type = 2 AND i.name LIKE '%更新退去くん 更新オプション%' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS MRR_daily_cost_kt_update,
    CASE WHEN ci.sales_type = 2 AND i.name LIKE '%更新退去くん 退去オプション%' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS MRR_daily_cost_kt_out,
    CASE WHEN ci.sales_type = 2 AND i.name LIKE '%立会代行プラン%' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS MRR_daily_cost_nsk_tachiai,
    CASE WHEN ci.sales_type = 2 AND i.name LIKE '%おまかせプラン%' THEN SAFE_MULTIPLY(IFNULL(ci.sales,0),ci.quantity) ELSE 0 END AS MRR_daily_cost_nsk_op,

    --その他
    adjustment_reason,--調整理由（契約開始通知書遅れなど、売上の調整を行った際に値が入る https://ga-technologies.slack.com/archives/CNE11RUK1/p1694153969788509）
    c.futai AS futai_plan, --プランコード
    c.memo AS memo_1,
    c.memo2 AS memo_2,
    is_renewal, 
    status_type,
    
    /*契約管理：会社情報*/
    cm.zipcode,
    cm.address,
    cm.tel,
    cm.fax,
    cm.homepage_url,

  FROM `raw_keiyakukanri_db.contract_items` AS ci
  LEFT JOIN `raw_keiyakukanri_db.contracts` AS c ON c.id = ci.contract_id
  LEFT JOIN `raw_keiyakukanri_db.items` AS i ON i.id = ci.item_id
  LEFT JOIN `raw_keiyakukanri_db.companies` AS cm ON cm.id = c.company_id
  
  --契約レコード名に入ってる文言で、抽出不要なレコードを除外する条件
  WHERE c.name != '削除' 
    AND c.name not like "%失注%"   
    AND c.name not like "%1円%"
    /*解約と文言がつくけど抽出が必要なのが複数あるため、個別に不要な条件を設定（「更新せず解約」などは必要レコード）
    https://ga-technologies.slack.com/archives/CNE11RUK1/p1725278230302959*/
    AND 
      (
        (c.name not like "%解約%" AND c.name not like "%調整%") 
        OR 
        (c.name like "%解約%" AND IFNULL(ci.sales,0) >=10 ) 
        OR
        (c.name not like "%解約%" AND c.name not like "%レコード%")
        OR
        (c.name not like "%解約//%" and c.name not like "解約_%" and c.name not like "%規約移行につき解約%")
      )
    AND i.id != 126
    AND c.discarded_at IS NULL
  ORDER BY 2,8  DESC;
