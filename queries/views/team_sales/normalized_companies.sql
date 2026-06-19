-- View: itandi-data.team_sales.normalized_companies

SELECT 
  --基本情報  
  properties.hs_object_id AS hubspot_id,--会社ID
  CONCAT("https://app.hubspot.com/contacts/6532992/record/0-2/",properties.hs_object_id) AS company_url,
  properties.new_company_master_id AS company_master_id,--company master id
  properties.name AS company_name,--会社名
  CASE
    WHEN properties.todouhuken IS NOT NULL THEN properties.todouhuken
    WHEN SUBSTR(properties.addresscompany,1,3) = '神奈川' THEN '神奈川県'
    WHEN SUBSTR(properties.addresscompany,1,3) = '和歌山' THEN '和歌山県'
    WHEN SUBSTR(properties.addresscompany,1,3) = '鹿児島' THEN '鹿児島県'
    ELSE SUBSTR(properties.addresscompany,1,3) END AS prefecture, --都道府県がnullの時、住所から都道府県抽出
  properties.prefecture_business_area,--都道府県（事業エリア）
  properties.zip, --郵便番号
  properties.addresscompany AS address,--住所
  properties.city,--市区町村
  properties.phone,--電話番号
  properties.fax_ AS fax,--fax番号
  properties.daihyou_name, --代表者名
  properties.menkyo,--免許番号
  properties.first_license_date,--最初の免許年月日
  properties.chintaijuutaku_kanrigyou_bangou,--賃貸住宅管理業番号
  properties.domain, -- ドメイン
  properties.website,--WebサイトURL
  properties.organization_registration_corporatenumber,--法人番号
  properties.corporate_individual,--法人・個人
  properties.cs______ AS cs_clients_folder, --顧客管理(CS用)フォルダ
  properties.date_of_last_check_info, --会社情報最終確認日
  properties.keiyaku_kanrikun_id, --イタンジ契約管理くんID
  properties.company_info_not_found,--会社情報不明
  properties.company_closed_date,--企業閉鎖日


  --共通
  SAFE_CAST(properties.kyojuuyou_kanrikosu AS INTEGER) AS kyojuuyou_kanrikosu,--居住用管理戸数
  `itandi-data.udf_sales.toManagedroomsRange`(SAFE_CAST(properties.kyojuuyou_kanrikosu AS INT64)) AS range_of_managedrooms,--居住用管理戸数帯(予実の管理戸数帯と同じ)
  `itandi-data.udf_sales.toManagedroomsRangeCS`(SAFE_CAST(properties.kyojuuyou_kanrikosu AS INT64)) AS range_of_managedrooms_cs,--居住用管理戸数帯(0〜499など細かい方)
  `itandi-data.udf_sales.toManagedroomsRangeNum`(SAFE_CAST(properties.kyojuuyou_kanrikosu AS INT64)) AS num_range_of_managedrooms,--looker番号用
  `itandi-data.udf_sales.toManagedroomsRangeNumCS`(SAFE_CAST(properties.kyojuuyou_kanrikosu AS INT64)) AS num_range_of_managedrooms_cs,--looker番号用
  properties.mu_total_stors_managedrooms AS mu_total_stores_managedrooms,--MU導入拠点合計管理戸数
  properties.mu_total_stores,--MU導入拠点数
  properties.sales_managedromms_ippan,--居住用+一般媒介物件数
  properties.inhouse_managed_properties,--自社管理物件数(居住用)	
  properties.ippan_baikai,--一般媒介物件数
  properties.total_store,--総拠点数
  properties.fs______new_ AS fs_area, --セールスエリア（東か西）
  properties.area_bb_smb AS bb_team, --BBチーム（イレギュラーチーム考慮済み）
  properties.bb_area_team_option,--エリア別担当チーム(BB内訳用)
  properties.irregular_bb_team, --イレギュラーBBチームフラグ
  properties.bbteam_cs,--FY25：BBCS担当チーム
  properties.bbteam_fs,--FY25：BBFS担当チーム
  /*FY24用bizエリア（管理戸数関係なく）
  東日本
    ① 東京23区（新宿区/江戸川区/葛飾区/墨田区/江東区/足立区/荒川区/台東区/文京区/北区/千代田区/中央区/港区）
    ② 東京23区+東京その他ALL（豊島区/板橋区/大田区/品川区/渋谷区/杉並区/世田谷区/中野区/練馬区/目黒区）
    ③ 東京以外の東日本（千葉/埼玉/神奈川/北関東/甲信越/東北/北陸【石川/福井/富山/長野/山梨】/北海道）
  西日本
    ① 大阪/京都/兵庫/滋賀
    ② 近畿/中部【愛知/岐阜/三重/静岡】/東海/四国/中国/九州/沖縄）*/
  CASE
    WHEN properties.todouhuken LIKE '東京都' 
      AND properties.city IN ('新宿区','江戸川区','葛飾区','墨田区','江東区','足立区', '荒川区', '台東区','文京区','北区','千代田区','中央区','港区') THEN "東日本①"
    WHEN properties.todouhuken LIKE '東京都' 
      AND properties.city  NOT IN ('新宿区','江戸川区','葛飾区','墨田区','江東区','足立区', '荒川区', '台東区','文京区','北区','千代田区','中央区','港区') THEN "東日本②"
    WHEN properties.fs______new_ LIKE '%東%' 
      AND properties.todouhuken NOT LIKE '東京都' THEN "東日本③"
    WHEN properties.fs______new_ LIKE '%西%' 
      AND properties.todouhuken IN('大阪府','京都府','兵庫県','滋賀県') THEN "西日本①"
    WHEN properties.fs______new_ LIKE '%西%' 
      AND properties.todouhuken NOT IN('大阪府','京都府','兵庫県','滋賀県') THEN "西日本②"
    ELSE NULL END AS biz_area,
  properties.syozoku, --所属協会
  properties.fc______ AS fc, --FC加盟店
  properties.a11947 AS hankyo_year, --反響件数（年間）
  properties.h AS chukai_tempo,--仲介店舗数
  properties.count_store_agent_buy,
  properties.convert,--コンバーター
  properties.kikansystem,--基幹システム
  properties.crm_company AS crm,--CRM
  properties.gyousya,--利用業者間サイト
  properties.keyman,--キーマン
  properties.reins_ AS count_reins,--reins掲載数
  properties.athome___ AS athome,--athome掲載数
  properties.notes_last_updated AS date_of_last_active, --前回のアクティビティ日
  properties.createdate,--作成日
  properties.is_management_unit_source,--IS_管理戸数_情報源
  properties.web____________ AS use_web_apply_service,--利用：web申込サービス
  properties.owner_app AS use_owner_app, --利用：オーナーアプリ
  properties.densikeiyaku_service AS use_dk_contracts_service,--利用：電子契約サービス
  properties.nyukyosha_app AS use_tenant_app,--利用：入居者アプリ
  properties.client_of_housmart,--ハウスマート既存顧客
  properties.hosho_company,--保証会社：会社
  properties.jishaduke AS in_house_retio,--自社付率（%）

  --homes
  properties.homes_publish AS homes,--homes賃貸掲載数
  properties.homes_count_buy AS count_homes_buy, --homes売買掲載数：INTEGER
  properties.hones_url, --homes URL：STRING
  properties.homes_flag,--homes過去掲載履歴あり：INTEGER
  properties.homes_status, --homes掲載数確認ステータス：STRING
  properties.homes_check_last_date, --homes掲載数最終確認日:DATE

  --suumo
  properties.suumo___ AS count_suumo, --SUUMO賃貸掲載数
  properties.suumo_count_buy AS count_suumo_buy, --SUUMO売買掲載数：INTEGER
  properties.suumo_url, --SUUMO URL：STRING
  properties.suumo_clear, --SUUMOデータクリア対象：INTEGER
  properties.suumo_flag,--SUUMO過去掲載履歴あり：INTEGER
  properties.suumo_status, --SUUMO掲載数確認ステータス：STRING
  properties.suumo_last_check_date, --SUUMO掲載数最終確認日:DATE

  --駆けつけ
  properties.closing_service_of_kaketsuke,--成約_駆けつけサービス
  properties.kaketsuke_sinki_kizon,--駆けつけ新規or既存
  properties.company_name_of_tossup_kaketsuke,--トスアップ_駆けつけ企業名
  properties.reason_lost_kaketsuke,--駆けつけ_失注理由
  properties.kaketsuke_irregular_fee,--駆けつけイレギュラー金額_契約形態
  properties.kaketsuke_irregular_fee_shinki_monthly,--駆けつけイレギュラー金額_新規/月額
  properties.kaketsuke_irregular_fee_shinki_year,--駆けつけイレギュラー金額_新規/年払い
  properties.kaketsuke_irregular_fee_kizon,--駆けつけイレギュラー金額_新規/既存
  properties.kaketsuke_ng_reason, -- 駆けつけトスアップNG理由
  properties.kaketsuke_monthly_plan,--駆けつけ_月額プラン
  properties.kaketsuke_yearly_plan,--駆けつけ_年額プラン

  --担当者名
 `itandi-data.udf_sales.reMember`(properties.cs_1) AS member_of_bbcs,--ITANDIBBCS担当
 `itandi-data.udf_sales.reMember`(properties.cs_11) AS member_of_nccs,--NCCS担当
 `itandi-data.udf_sales.reMember`(properties.is_acquired_number_of_managed_units) AS member_of_get_managedrooms,--管理戸数取得担当者
 `itandi-data.udf_sales.reMember`(properties.member_of_tossup_kaketsuke) AS member_of_tossup_kaketsuke,--駆けつけトスアップ担当,（※名称変更：駆けつけ営業担当）
 `itandi-data.udf_sales.reMember`(properties.member_of_study) AS individual_study_session_member,--個別勉強会担当者
 `itandi-data.udf_sales.reMember`(properties.hubspot_owner_id) AS company_owner,--会社の担当者
  `itandi-data.udf_sales.reMember`(properties.member_of_ktcs) AS member_of_ktcs,--KTCS担当（2024/11/1〜）
  `itandi-data.udf_sales.reMember`(properties.member_of_ikccs) AS member_of_ikccs,--IKCCS担当
  `itandi-data.udf_sales.reMember`(properties.member_of_nsk_agt) AS member_of_nsk_agt,--NSKAGT担当
  `itandi-data.udf_sales.reMember`(properties.member_of_bbfs) AS member_of_bbfs,--BBFS担当
  `itandi-data.udf_sales.reMember`(properties.member_of_nsksaascs) AS member_of_nsksaascs,--NSKSaaSCS担当
  `itandi-data.udf_sales.reMember`(properties.member_of_ikcfs) AS member_of_ikcfs,--IKCFS担当
  
  --名寄せ用キー
  REPLACE(NORMALIZE(properties.name,NFKD)," ","")AS key_company_name,--半角カナ→全角カナ、全角英語→半角英語、半角スペース削除
  REPLACE (NORMALIZE(properties.phone,NFKD),"-","") AS key_tel,--ハイフン削除
  `itandi-data.udf_sales.toMakeKeyMenkyo`(properties.menkyo) AS key_menkyo,--変更回数削除
  `itandi-data.udf_sales.reCanonicalize`(properties.addresscompany) AS key_address,

  --個別勉強会
  properties.new_individual_study_session_channel AS individual_study_session_channel,--個別勉強会_流入経路(2407複数選択に置き換え)
  properties.individual_study_session_true_false,--個別勉強会をしたか？
  properties.date_of_study AS individual_study_session_date,--個別勉強会した日
  
  --インバウンド
  properties.first_conversion_event_name,--初回コンバージョン
  properties.first_conversion_date,--初回コンバージョン日

  --サービス関連（※hubspot内部値：入居者管理→更新退去、内装工事くん（おまかせ）→内装工事くん（マケプレ）で抽出されるため要注意）
  properties.seiyakuzumi_service AS service_of_closing,--成約済みのサービス
  properties.past_proposal_service AS service_of_past_proposal,--過去提案したサービス
  properties.sales_update_count_nk,--【sales定期更新】仲介としての累計NK利用数

  --プロダクト
  properties.nc AS status_nc, ---ノマドクラウド
  properties.nc_1 AS date_of_closing_nc, --NC成約日
  properties.nc_chan AS date_of_churn_nc,--NCチャーン日 
  properties.nc_unyou AS date_of_start_nc,--NC運用開始日
  properties.date_closing_lost_company AS date_closing_lost_comany_nc,--NC獲得後失注日

  properties.mu AS status_mu, --申込受付くん
  properties.mu_yuusyou AS date_of_closing_mu_yusho,--MU成約日有償
    properties.mu_____ AS date_of_last_suggest_mu,--申込受付くん最終提案日
  properties.mu_1 AS date_of_closing_mu_musho,--MU成約日無償
  properties.nk_mu_ AS check_of_yusho_mu_nk, --MUNK有償チェック
  properties.mu_ny_unyou AS date_of_start_mu,--MU運用開始日
  properties.muchuushajou_unnyoukaisi AS date_of_start_pmu,--MU（駐車場）運用開始日
  properties.date_of_start_mu_business AS date_of_start_muj,--MU（事業用）運用開始日
  properties.mu_chan AS date_of_churn_mu,--MUチャーン日
  properties.mu_churn_confirmed_date,--MUチャーン確定日
  properties.mu_active_stage_last_month_ AS mu_active_stage_last_month, --申込受付くん_アクティブステージ（前月）※自動インポート値
  CASE 
    WHEN properties.nk_mu_ LIKE '%申込%' AND properties.mu_yuusyou IS NOT NULL THEN '有償'
    WHEN properties.nk_mu_ NOT LIKE '%申込%' AND properties.mu_yuusyou IS NOT NULL THEN '無償'
    WHEN properties.nk_mu_ LIKE '%申込%' THEN '有償'
    WHEN properties.mu_yuusyou IS NOT NULL THEN '有償'
    WHEN properties.mu_yuusyou IS NOT NULL THEN '無償'
    ELSE NULL END AS mu_contract_type,--有償無償
  properties.date_of_closing_mu_all,--申込受付くん成約日（202405〜）
  properties.mu_cs_startday, --申込受付くん _CS集計開始日
  properties.contract_type_mu,--申込受付くん_契約形態（202405〜）
  properties.date_closing_lost_comany_mu,--申込受付くん獲得後失注日
  properties.zumen AS zumen_change_ope,--図面変更案内をしたか？（取引からコピーされてる）
  properties.chukai1 AS maisoku_change_ope,--図面帯(マイソク)変更したか
  properties.hp___________ AS hp_not_dissemination_reason, --自社HPで仲介周知できない理由
  properties.hp_________ AS hp_dissemination,--自社HPで仲介周知をしたか
  properties.mu_______ AS mu_operation_start_notice, --申込受付くん運用開始通知書
  properties.mu_no_use,--MU利用意思なし
  
  properties.ktm AS status_kt_mypage,--入居者管理くん（マイページ）
  properties.ktk AS status_kt_update,--入居者管理くん（更新機能）
  properties.ktt AS status_kt_out,--入居者管理くん（退去機能）
  properties.kt_seiyaku AS date_of_closing_kt_mypage,--成約日
  properties.kt___ AS date_of_closing_kt_update,
  properties.kt___s AS date_of_closing_kt_out,
  properties.kt_unyostart AS date_of_start_kt_mypage,--運用開始日
  properties.ktk_ud AS date_of_start_kt_update,
  properties.ktt_ud AS date_of_start_kt_out,
  properties.kt_mcd AS date_of_churn_kt_mypage, --チャーン日
  properties.ktk_cd AS date_of_churn_kt_update,
  properties.ktt_cd AS date_of_churn_kt_out,
  properties.date_closing_lost_comany_kt_mypage,--獲得後失注日
  properties.date_closing_lost_comany_kt_koshin,
  properties.date_closing_lost_comany_kt_taikyo,
 
  properties.dk AS status_dk,--電子契約くん
  properties.dk_1 AS date_of_closing_dk, --DK成約日
  properties.dk_cs_startday, --電子契約くん_CS集計開始日
  properties.dk_startdate AS date_of_start_dk,--DK運用開始日
  properties.dk_churn AS date_of_churn_dk,--DKチャーン日
  properties.active_stage_dk AS dk_active_stage_last_month,--電子契約くん_アクティブステージ（前月）※自動インポート値
  properties.dk_______ AS dk_operation_start_notice,--電子契約くん運用開始通知書
  properties.date_closing_lost_comany_dk AS date_closing_lost_comany_dk,--DK獲得後失注日

  properties.nk AS status_nk,--内見予約くん
  properties.nk_1 AS date_of_closing_nk_musho,--NK成約日無償,
  properties.nk_yuusyou AS date_of_closing_nk_yusho,--NK成約日有償,
  properties.nk_cs_startday, --内見予約くん_CS集計開始日
  properties.bk_nk_unyou AS date_of_start_nk,--NK運用開始日
  properties.nk_chan AS date_of_churn_nk,--NKチャーン日
  properties.contract_type_nk,--内見予約くん_契約形態（202405〜）
  properties.date_of_closing_nk_all,--内見予約くん成約日（202405〜）
  properties.nk_churn_beforeadopt_com AS date_closing_lost_comany_nk,--NK獲得後失注日

  properties.bk AS status_bk,--ぶっかくん
  properties.bk_1 AS date_of_closing_bk,--BK成約日
  properties.bk_cs_startday, --ぶっかくん_CS集計開始日
  properties.bk_unyou AS date_of_start_bk,--BK運用開始日
  properties.bk_chan as date_of_churn_bk,--BKチャーン日
  properties.bk_com_churn_beforeadopt AS date_closing_lost_comany_bk,--BK獲得後失注日

  properties.status_nsk_op, --内装工事くん（おまかせ）
  SAFE_CAST(properties.nsk_mp_date_of_closing AS DATE) AS date_of_closing_nsk_op,--おまかせプラン成約日（獲得時点で運用開始のため運用開始日プロパティなし）
  properties.nskop_contacts,--NSKおまかせプラン_先方窓口
  properties.nskop_ng_company,--NSKおまかせプラン_施工NG企業
  properties.nskop_memo, --NSKおまかせプラン_差配メモ
  properties.manual_url,--個社マニュアルURL
  properties.scope_of_authority,--代理権受理
  properties.nsk_managedrooms,--NSK利用管理戸数
  properties.nsk_saas AS status_nsk_saas, --内装工事くん（SaaS）
  SAFE_CAST(properties.nsk_saas_date_of_start AS DATE)  AS date_of_start_nsk_saas,--NSKSaaS運用開始日

  properties.is_acquisition_date_of_managed_units_select_date AS date_of_get_mangedrooms,--戸数取得日
  properties.last_detailchecked_date,--BB検索_最終詳細確認日
  properties.last_30days_detailchecked_count,--BB検索_直近30日の詳細確認数
  properties.option_rushed_stage AS status_kaketsuke,--駆けつけ*
  properties.option_rushed_closing_date AS date_of_close_kaketsuke,--駆けつけ成約日
  properties.option_rushed_lost_date AS date_of_lost_kaketsuke,--駆けつけ失注日
  properties.option_rushed_churn_date AS date_of_churn_kaketsuke,--駆けつけチャーン日
  properties.date_of_start_kaketsuke,--駆けつけ運用開始日
  properties.date_of_tossup_kaketsuke,--駆けつけトスアップ日
  properties.rush AS name_of_kaketsuke, --現在利用中の駆けつけ企業名

  properties.rpa_____pc___ AS status_itandi_rpa_pc,--イタンジRPAサービス_PCプラン
  properties.rpa_____remotedesktop___ AS status_itandi_rpa_remote_desktop,--イタンジRPAサービス_RemoteDesktopプラン

  properties.status_sk,--精算管理くん
  properties.date_of_start_sk,--精算管理くん運用開始日
  properties.status_yk,--家主管理くん

  properties.status_bb_advance,--BBアドバンスプラン
  properties.date_of_start_bb_advance_plan,--BBアドバンスプラン運用開始日
  properties.date_of_churn_bb_advance,--BBアドバンスプランチャーン日
  properties.bb_option_count_obigae_30days,--BB帯替えカウント数（直近30日利用）

  properties.date_of_start_iks_rent AS date_of_start_iks,--一括出稿くん（賃貸）運用開始日
  
  --全日用
  properties.zn_yakuin_name,--【全日】役員名
  properties.zn_yakuin_zennnichi,--【全日】役員役職：全日本不動産協会
  properties.zn_yakushoku_fudosan_hoshou,--【全日】役員役職：不動産保証協会
  properties.zn_chihou_honbuchou,--【全日】役員：地方本部長地域
  properties.zn_committee_bensai,--【全日】弁済委員会（保証）
  properties.zn_committee_chuki_bijyon,--【全日】中期ビジョン検討特別委員会（全日・保証）
  properties.zn_committee_houmu_zeisei,--【全日】法務税制委員会（全日）
  properties.zn_committee_hyosho_senkou,--【全日】表彰選考委員会（全日・保証）
  properties.zn_committee_ippan_hoshou,--【全日】一般保証業務委員会（保証）
  properties.zn_committee_koekijigyou,--【全日】公益事業推進特別委員会（全日）
  properties.zn_committee_koho,--【全日】広報委員会（全日・保証）
  properties.zn_committee_kouki,--【全日】綱紀委員会（全日・保証）
  properties.zn_committee_kyouikukenshu,--【全日】教育研修委員会（全日・保証）
  properties.zn_committee_kyusho_tetsukekin,--【全日】求償 / 手付金保証業務 / 手付金等保管業務委員会（保証）
  properties.zn_committee_ryutsu_suishin,--【全日】流通推進委員会（全日）
  properties.zn_committee_shikaku_shinsa,--【全日】資格審査委員会（全日・保証）
  properties.zn_committee_soshiki,--【全日】組織委員会（全日・保証）
  properties.zn_committee_soumu,--【全日】総務委員会（全日・保証）
  properties.zn_committee_zaimu,--【全日】財務委員会（全日・保証）
  properties.flag_of_zen_not_active,--全日退会フラグ

  --付帯企業 
  properties.futai,--付帯（ステータス）
  properties.futai_c AS date_of_churn_futai,--付帯チャーン日
  properties.f_s AS date_of_closing_futai,--付帯成約日
  properties.hutaiko_do AS futai_code,
  properties.incidental_plan_smasupo AS futai_smasapo,
  properties.incidental_plan_lifeup AS futai_lifeup,
  properties.hutai_becder AS futai_vender,
  properties.incidental_plan_lastonemile AS futai_marutto_change,
  properties.hutai_aqua AS futai_aqua,
  properties.um_x AS futai_um_x,
  properties.futai_plan_shc AS futai_shc,
  properties.futai_premiumwater AS futai_premium_water,
  properties.futai_dual2 AS futai_dual,
  properties.futai_enkusu2 AS futai_enks,
  properties.company_futai_enechange AS futai_ene_change,
  properties.incidental_plan_sumaeru AS futai_sumaeru,
  properties.futai_itandi_company AS futai_itandi,
  properties.futai_jbr AS futai_jbr,
  properties.futai_classlab_vacancy,--クラスラボ（空室）
  properties.futai_classlab_normal,--クラスラボ（通常）
  properties.futai_libero,
  properties.futai_company_setting,--設定付帯会社（自動インポート）

  --売買関連
  properties.assessment,--一括査定サイト
  properties.count_reins_buy_sennin,--reins掲載数（売買）専任
  properties.client_of_housmart_sale_appraisal,--ハウスマート既存顧客（売却査定）
  properties.client_of_housmart_propocloud,--ハウスマート既存顧客（プロポクラウド）
  properties.client_of_housmart_2s,--ハウスマート既存顧客（2秒でブッカク！）



FROM `itandi-data.raw_hubspot.companies` AS c
;
