CREATE OR REPLACE VIEW `itandi-data.team_bbcs.normalized_mu_active_data` AS
select  *,
   -- 旧ステージ判断
  /*
  3 個人1件 and 法人1件 and web化率60%以上
  2 申込数1以上 and web化率30%以上
  1 申込数1以上 and web化率30%未満
  0 申込数0
  null 運用開始月
  case
  when date_trunc(mu_start_date, MONTH) = year_month then null
  when kojin_moushikomi >= 1 and houjin_moushikomi >= 1 and web_ratio >= 0.6 then 3
  when moushikomi >= 1 and web_ratio >= 0.3 then 2
  when moushikomi >= 1 and web_ratio < 0.3 then 1
  when moushikomi = 0 then 0
  end as stage,
  */

  /*
  2025/2：ステージ条件変更
  https://ga-technologies.slack.com/archives/C05B7S0EDD3/p1736912671125729?thread_ts=1730966529.753459&cid=C05B7S0EDD3
  3：申込数 = 管理戸数*1.5%*季節係数以上
  2：申込数が管理戸数の0.75%*季節係数以上
  1：申込数1以上 and 申込数 = 管理戸数の0.75%*季節係数未満
  0：申込数0
  null：運用開始

  ＊会社の居住用管理戸数でやる（実際獲得管理戸数でなくてOK、拠点追加に気づけないから）
　＊キャンセル込みのTTL申込数
  */

  case
  when date_trunc(mu_start_date, MONTH) = year_month then null
  when moushikomi >= SAFE_MULTIPLY(SAFE_MULTIPLY(kyojuuyou_kanrikosu, 0.015), mua.variable) then 3
  when moushikomi >= SAFE_MULTIPLY(SAFE_MULTIPLY(kyojuuyou_kanrikosu, 0.0075), mua.variable) then 2
  when moushikomi >= 1 and moushikomi < SAFE_MULTIPLY(SAFE_MULTIPLY(kyojuuyou_kanrikosu, 0.0075), mua.variable) then 1
  when moushikomi = 0 then 0
  end as NEW_stage,

from
  (
    select  
      result.year_month,
      result.company_master_id,
      result.hs_object_id,
      result.name,
      IFNULL(result.auth_id,0) AS auth_id,
      result.kyojuuyou_kanrikosu,--居住用管理戸数
      result.active_count_managedrooms,
      result.mu_start_date,
      result.prefecture,
      -- nullの場合は0(運用開始しているのでnullではなく0が正しい)
      SUM(IFNULL(m.total_entry_count,0)) as moushikomi,
      SUM(IFNULL(m.jisya,0)) as jisya,
      SUM(IFNULL(m.tasya,0)) as tasya,
      SUM(IFNULL(m.corp_count,0)) as houjin_moushikomi,
      SUM(IFNULL(m.ind_count,0)) as kojin_moushikomi,
      SUM(IFNULL(m.not_canceled_moushikomi,0)) as not_canceled_moushikomi,
      SUM(IFNULL(m.kojin_not_canceled_moushikomi,0)) as kojin_not_canceled_moushikomi,
      SUM(IFNULL(m.houjin_not_canceled_moushikomi,0)) as houjin_not_canceled_moushikomi,
      IFNULL(s.soukyaku,0) as soukyaku,
      IFNULL(s.kojin_soukyaku,0) as kojin_soukyaku,
      IFNULL(s.houjin_soukyaku,0) as houjin_soukyaku,
    
    from
      (
        select  
          date_data.year_month,
          hub.company_master_id,
          hub.hs_object_id,
          kyojuuyou_kanrikosu,--居住用管理戸数
          active_count_managedrooms,
          hub.name,
          IFNULL(hub.auth_id,0)AS auth_id,
          hub.mu_start_date,
          hub.prefecture
        
        from
          (
            select  
              c.properties.new_company_master_id as company_master_id,
              c.properties.hs_object_id as hs_object_id,
              c.properties.name as name,
              st.auth_id,
              c.properties.mu_ny_unyou as mu_start_date,
              -- MU有償と無償を比較して小さい成約日を採用する
              case
                when (c.properties.mu_1 is null and c.properties.mu_yuusyou is not null) then c.properties.mu_yuusyou
                when (c.properties.mu_1 is not null and c.properties.mu_yuusyou is null) then c.properties.mu_1
                when (c.properties.mu_1 is not null and c.properties.mu_yuusyou is not null and c.properties.mu_1 < c.properties.mu_yuusyou) then c.properties.mu_1
                when (c.properties.mu_1 is not null and c.properties.mu_yuusyou is not null and c.properties.mu_1 >= c.properties.mu_yuusyou) then c.properties.mu_yuusyou
                else null end as mu_contract_date,
              safe_cast(properties.kyojuuyou_kanrikosu as INTEGER) as kyojuuyou_kanrikosu,--居住用管理戸数
              properties.mu_total_stors_managedrooms AS mu_total_stores_managedrooms,--MU導入拠点合計管理戸数
              ifnull(properties.mu_total_stors_managedrooms, safe_cast(properties.kyojuuyou_kanrikosu as INTEGER)) as active_count_managedrooms,
              properties.todouhuken as prefecture
              /*↑MU導入拠点管理戸数を優先にカウントするための指標（https://ga-technologies.slack.com/archives/C05B7S0EDD3/p1742866386269239）*/
            
            from `raw_hubspot.companies` as c
            -- MUの成約日が無償、有償どちらか設定されていることが条件 
            left join -- 店舗情報
                (
                        select 
                          case
                           when so.mu_company_master_id is null then mcs.company_master_id
                           else so.company_master_id end as company_master_id,
                          ifnull(mss.auth_id,mcs.auth_id) as auth_id
                        from `raw_mu_db.maintenance_company_settings` as mcs 
                        left join `raw_mu_db.maintenance_store_settings` as mss on mcs.company_master_id = mss.company_master_id
                        left join `raw_bk_db.accounts` as a on a.auth_id = mss.auth_id
                        -- 特殊運用を考慮する(https://docs.google.com/spreadsheets/d/1LuggmSdibFBtrzRciUaNE2LchkJTSoOau0lucf2IVhg/edit#gid=0)
                        left join
                          (
                            select *
                            from `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
                            where subject = 'BB'
                          ) as so on so.mu_company_master_id = mcs.company_master_id 
                ) as st on c.properties.new_company_master_id = st.company_master_id
            where c.properties.mu_yuusyou is not null or c.properties.mu_1 is not null
          ) as hub 

        -- 日付をcrossjoinして月✖️会社✖️店舗のデータを作成
        cross join
          (
            select *
            FROM UNNEST(GENERATE_DATE_ARRAY("2018-01-01", 
            DATE_TRUNC(CURRENT_DATE('Asia/Tokyo'), MONTH), INTERVAL 1 MONTH)) AS year_month
          ) as date_data

        -- 運用開始日以降のデータに絞る
        where date_trunc(CAST(hub.mu_start_date as date), MONTH) <= date_data.year_month
      ) as result -- 運用開始日以降の月間数✖️会社数のデータができる

    -- 申込情報をjoin（year_month_day型）
    left join `wh_master_data.normalized_mucs_申込数` as m
      on m.company_master_id = result.company_master_id
      and date_trunc(m.created_at_jp, MONTH) = result.year_month
      and m.auth_id = result.auth_id

    -- 送客数の情報をjoin
    left join
      (
        select distinct
          company_master_id,
          name,
          auth_id,
          year_month,
          SUM(soukyaku) AS soukyaku,
          SUM(kojin_soukyaku) AS kojin_soukyaku,
          SUM(houjin_soukyaku) AS houjin_soukyaku
        from `itandi-data.wh_master_data.normalized_mucs_送客数`
        group by 1,2,3,4
      )  as s
      on s.company_master_id = result.company_master_id
      and s.year_month = result.year_month
      and s.auth_id = result.auth_id
    group by 1,2,3,4,5,6,7,8,9,18,19,20

  ) mad
left join `itandi-data.raw_sales_sheets.base_mucs_active_stgae` mua on extract(MONTH FROM mad.year_month) = mua.month
order by 2,1,5 desc
