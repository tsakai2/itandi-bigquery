-- View: itandi-data.team_sales.normalized_deals

SELECT
/*基本*/
  da.id, --HubSpotの取引のレコードID
  da.properties.dealname,--取引名
  da.properties.asset_management_company AS company_name, --会社名
  da.properties.prefecture, -- 都道府県
  da.properties.menkyo,--免許番号
  da.associations.companies.results[SAFE_OFFSET(0)].id AS company_id,--hubspotの会社のレコードID
  da.properties.company_ids, -- NC用の会社id(複数ある時は/にて結合) 
  da.properties.store_master_id,--store_master_id
  CONCAT("https://app.hubspot.com/contacts/6532992/record/0-3/",da.id) AS deal_url,--取引URL
  `itandi-data.udf_sales.reStage`(da.properties.dealstage)AS deal_stage, --取引ステージ
  `itandi-data.udf_sales.rePipeline`(da.properties.pipeline)AS pipeline, --パイプライン  
/*戸数*/
  `itandi-data.udf_sales.toManagedroomsRangeMinute`(da.properties.managed_rooms) AS section_managed_rooms, -- 管理戸数区分（sales_居住用管理戸数）
  `itandi-data.udf_sales.toManagedroomsRangeMinute`(da.properties.kyoju_kanri) AS section_managed_rooms_cs, -- 管理戸数区分（【会社】居住用管理戸数）
  `itandi-data.udf_sales.toManagedroomsRangeNumMinute`(da.properties.managed_rooms) AS num_range_of_managedrooms,--looker番号用(営業)
  da.properties.managed_rooms, -- sales_居住用管理戸数
  da.properties.add_managedrooms_ippan,--sales_居住用管理戸数+一般媒介物件数
  da.properties.kyoju_kanri AS managed_rooms_cs,--【会社】居住用管理戸数
  da.properties.tenpo_koju_kanrikosu AS managed_romms_store,--【店舗】居住用管理戸数
  da.properties.get_managed_rooms,--実際獲得管理戸数
  da.properties.rental_offer_rooms,--募集戸数
  da.properties.assumption_managedrooms,--想定獲得管理戸数
/*共通*/
  da.properties.ryuunyukeiro,  -- 流入経路
  da.properties.department AS ap_department,-- アポ獲得部署
  da.additional_properties.seminar_shurui, --セミナーの種類
  da.properties.shokai_saijyoi_ AS shokai_saijyoi,  -- 初回商談相手_最上位レイヤー
  da.properties.kikansystmem,  -- 基幹システム　★複数選択
  da.properties.a11083 AS meeting_way, --商談方法　★複数選択
  da.properties.association AS shozoku_kyokai,--所属協会
  CASE 
    WHEN da.properties.a11083 LIKE '%WEB%' THEN 1 
    ELSE NULL END AS flag_way_web, --商談方法：web
  CASE 
    WHEN da.properties.a11083 LIKE '%訪問%' THEN 1 
    ELSE NULL END AS flag_way_visit, --商談方法：訪問
  CASE da.properties.fs______new_  
    WHEN '関東' THEN '東日本'
    WHEN '関西' THEN '西日本'
    WHEN '中部' THEN '中部'
  ELSE NULL END AS sales_area , -- FS担当エリア
  da.properties.zenkyo_cha, --全拠点でチャーンしますか
  da.properties.non_operation_chern,--導入前失注（はい・いいえ）
  da.properties.a11374 AS number_of_sales,--営業人数
  da.properties.hosho_deal AS deals_insurance_company,--保証会社：取引
  da.properties.company_type,--業態：取引
  da.properties.syougaku AS deals_small_amount_short_term_insurance,--少額短期保険：取引
  da.properties.chukai_authorizer AS mediation_department_approver,--仲介部門決裁者
  da.properties.oheyago_2 AS permission_oheyago,--OHEYAGO掲載許可
  da.properties.ploblem,--顧客が抱えている課題/描いている理想
  da.properties.new_or_old,--新規orアップセルorクロスセル
  da.properties.keyman,--キーマン
  da.properties.a11931 AS final_decision_maker,--最終意思決定者
  da.properties.kanri_authorizer AS management_department_approver,--管理部門決裁者
  da.properties.moushikomisho_url, --申込書フォルダURL
  da.properties.prospects_monthly_cost,--提案金額（月額）（元名称：見込み_アップセルMRR）
  da.properties.prospects_initial_cost,--提案金額（初期）（元名称：見込み_アップセル初期費用）
  da.properties.regular_price_monthly_cost,--定価（月額）
  da.properties.regular_price_initial_cost,--定価（初期）
  da.properties.get_number_of_locations,--拠点数
  da.properties.futai_company,--付帯会社（選択）
  da.properties.nextaction_day,--次回連絡日
  da.properties.possible_obstacles,--想定されるネック
  da.properties.nc_churn_nextaction_sumarry AS nextaction_sumarry,--ネクストアクション内容
  da.properties.closing_type,--成約の種類
  da.properties.bbcs_tossup_type,--トスアップタイプ
  da.properties.churn_type,--アカウントの切り替え（すでに関連企業で利用中）によるチャーンですか？
  da.additional_properties.itandi_expectation,--顧客の理想
  da.additional_properties.assignment_risk,--課題を放置する具体的なリスク
  da.additional_properties.assignment,--課題
  da.additional_properties.competition_batting,--競合バッティング
  da.additional_properties.competition,--競合
  da.additional_properties.competition_batting_reason_text,--勝った/負けた理由
  da.properties.next_shodan_date,--次回商談日
  da.additional_properties.isib_cv_date,--CV日|ISIB用
  da.additional_properties.isib_mail,--メールアドレス｜ISIB用
  da.additional_properties.area_strategy,--エリア戦略で成約したか
  da.additional_properties.flowchart,--システム連携図
  da.additional_properties.gyoumu_flowchart,--業務フロー図
  da.additional_properties.organization_chart,--組織図
  da.additional_properties.ikc_project_url,--案件（提案）資料URL
  da.additional_properties.minutes_url,--議事録URL

/*プロダクト選択肢（※hubspot内部値：入居者管理→更新退去、内装工事くん（おまかせ）→内装工事くん（マケプレ）で抽出されるため要注意）*/
  da.properties.needs_fs AS service_needs, --ニーズのあるサービス　★複数選択
  da.properties.anken_s AS service_anken, --案件化したサービス　★複数選択
  da.properties.teian_s AS service_teian, --提案したサービス　★複数選択
  da.properties.seiyakuservie_torihiki AS service_seiyaku,--この取引で成約したサービス　★複数選択
  da.properties.lost_service AS service_lost, --提案したが失注したサービス　　★複数選択
  da.properties.seiyaku_service1 AS service_company,--この会社の成約済サービス　★複数選択
  da.properties.target_products, --対象プロダクト
  da.properties.service_of_needs_sonota,--対象プロダクト（その他）
  da.properties.bb_up_option,--BB_アップセルしたオプション
  da.properties.bb_cross_option,--BB_クロスセルしたオプション
  da.properties.bb_down_option,--BB_ダウンセルしたオプション
  da.properties.needs_bb_option,--ニーズのあるオプション
  da.additional_properties.bb_needs_option_upsell,--ニーズのあるアップセルオプション

/*担当者*/
  `itandi-data.udf_sales.reMember`(da.properties.inseidesales_membaer) AS insidesales_member,--アポ数（アポ獲得担当）
  `itandi-data.udf_sales.reMember`(da.properties.hubspot_owner_id) AS deal_owner_member,--商談数・案件化数（取引担当者）
  `itandi-data.udf_sales.reMember`(da.properties.fs_member) AS fs_member,--失注数・成約数（クロージング担当者）
  `itandi-data.udf_sales.reMember`(da.properties.cs_kuratinn) AS cs_tossup_member,--bbcsトスアップ数（トスアップ担当者→BBCS担当にプロパティ変更されたため）
  `itandi-data.udf_sales.reMember`(da.properties.tosup_member) AS tosup_member,--トスアップ担当者
  `itandi-data.udf_sales.reMember`(da.properties.inseidesales_membaer) AS countclosing_insidesales_member,--アポ獲得担当者別確認用
  `itandi-data.udf_sales.reMember`(da.properties.cs_kuratinn) AS countclosingcs_tossup_member,--bbcsトスアップ担当者別確認用（トスアップ担当者→BBCS担当にプロパティ変更されたため）
  `itandi-data.udf_sales.reMember`(da.properties.csql_toss_up_cs) AS countclosingcs_nctossup_member,--nccsトスアップ担当者別確認用
  `itandi-data.udf_sales.reMember`(da.properties.nc_csm_success) AS nc_csm_success_member,--NC_CSM_success**  
  `itandi-data.udf_sales.reMember`(da.properties.nc_csm_onboarding) AS nc_csm_onboarding_member,--NC_CSM_onboarding
  `itandi-data.udf_sales.reMember`(da.properties.cs_kuratinn) AS member_of_bbcs,--BBCS担当者
  `itandi-data.udf_sales.reMember`(SAFE_CAST(da.properties.member_of_nskop_re_sales AS INT64)) AS member_of_nsk_op_reclose,--内装工事くん（おまかせプラン）_再獲得担当
  `itandi-data.udf_sales.reMember`(da.properties.member_of_ikc_cs) AS member_of_ikc_cs, --IKCCS担当
  `itandi-data.udf_sales.reMember`(da.properties.member_of_ktcs) AS member_of_ktcs,--KTCS担当（2024/11/1〜）
  `itandi-data.udf_sales.reMember`(da.properties.member_of_nskagt) AS member_of_nskagt,--NKSAGT
  `itandi-data.udf_sales.reMember`(da.properties.mu_introducer) AS member_of_mu_cs_dounyu,--MU導入したCS担当
  `itandi-data.udf_sales.reMember`(SAFE_CAST(da.properties.member_of_cs_dounyu AS INT64)) AS member_of_dk_cs_dounyu,--DK導入したCS担当
  `itandi-data.udf_sales.reMember`(da.properties.ktcs__) AS member_of_kt_cs_dounyu,--KT導入したCS担当
  `itandi-data.udf_sales.reMember`(da.properties.member_of_ikc_introduce) AS member_of_ikc_cs_dounyu,--IKC導入したCS担当
  `itandi-data.udf_sales.reMember`(SAFE_CAST(da.properties.bk_introducer AS INT64)) AS member_of_bk_cs_dounyu,--BK導入したCS担当
  `itandi-data.udf_sales.reMember`(SAFE_CAST(da.properties.nk_introducer AS INT64)) AS member_of_nk_cs_dounyu,--NK導入したCS担当
  `itandi-data.udf_sales.reMember`(da.properties.member_of_first_use_check_cs) AS member_of_first_use_check_cs,--初回利用確認CS担当
  

/*日付*/
--共通
  DATE(da.properties.createdate,'Asia/Tokyo') AS createdate,--作成日
  da.properties.appoint_get_date AS date_of_appointment,--アポ獲得日
  da.properties.date_of_first_meet,--初回商談日
  da.properties.date_of_close,--成約/失注日
  da.properties.date_of_close_true,--本成約日  
  da.properties.date_of_tossup,--トスアップ日
  da.properties.apo_cancel_day AS date_of_apocancel,--アポキャンセル
  da.properties.date_of_anken,--案件化した日
  da.properties.closedate,--クローズ日
  IFNULL(da.properties.date_of_anken,da.properties.date_of_first_meet) AS date_of_anken_deal_action,--2024/3/1〜案件化した日を追加、値が入っていない場合は初回商談日を利用するため
  da.properties.expected_order_date,--受注想定時期
  da.properties.reschedule_day,--リスケ日
  da.properties.nc_churn_nextaction_date AS next_action_date,--ネクストアクション日
  da.properties.initial_cost_3films,--三之助_初期費用
  da.properties.mrr_3films,--三之助_月額費用


--BBダウンセル
  da.properties.cost_of_downsell,--ダウンセル金額
  da.properties.date_of_downsell,--ダウンセル日
--NC
  da.properties.nc_operation_start_date AS date_of_start_nc, --ノマドクラウド運用開始日
  da.properties.nc_finish AS date_of_nc_churn,--ノマクラ契約終了日（チャーン日）
  SAFE_CAST(da.properties.date_of_nc_down_selling AS DATE) AS date_of_nc_down_selling, --ノマドクラウド_ダウンセル日
  SAFE_CAST(da.properties.date_of_nc_not_downsell AS DATE) AS date_of_nc_not_downsell,--ノマクラダウンセル回避日
  da.properties.date_closing_lost AS date_closing_lost_nc, --獲得後失注日
  da.properties.date_of_modoshi AS date_of_closing_lost_nccs,--獲得後チャーン日時（ノマクラCSで使用中）
  da.properties.nc_seiyakubi AS date_of_closing_nc,--ノマドクラウド成約日（営業の成約日をCS取引へコピー時に使用）
  da.properties.date_of_fix_churn_nc,--ノマドクラウドチャーン確定日
  da.properties.nc_kaishiyotei AS date_of_expected_start_nc,--運用開始予定日
  da.additional_properties.nc_csm_success_sub, --NC_CSM_success_sub
--MU
  da.properties.date_closing_lost_mu,--獲得後失注日
  da.properties.mu_date AS date_of_start_mu,--MU運用開始日
  da.properties.mu_churn AS date_of_mu_churn,--MUチャーン日
  da.properties.mu_expected_date AS date_of_expected_start_mu,--運用開始予定日
  da.properties.mu_no_use,--MU利用意思なし
  da.additional_properties.room_data_resource,--物件登録方法  

--BK
  da.properties.bk_date AS date_of_start_bk,--ぶっかくん運用開始日
  da.properties.bk_churn AS date_of_bk_churn,--ぶっかくんチャーン日
  da.properties.bk_expected_date AS date_of_expected_start_bk,--運用開始予定日
--NK
  da.properties.nk_date AS date_of_start_nk,--内見予約くん運用開始日
  da.properties.nk_churn AS date_of_nk_churn,--内見予約くんチャーン日
  da.properties.nk_expected_date AS date_of_expected_start_nk,--運用開始予定日
--DK
  da.properties.dk_date AS date_of_start_dk,--DK運用開始日
  da.properties.dk_churn AS date_of_dk_churn,--DKチャーン日
  SAFE_CAST( da.properties.date_closing_lost_dk AS DATE) AS date_closing_lost_dk,--獲得後失注日
  da.properties.dk_scheduled_operation_start_date AS date_of_expected_start_dk,--運用開始予定日
--KT
  SAFE_CAST( da.properties.date_closing_lost_dk_mypage AS DATE) AS date_closing_lost_kt_mypage,--獲得後失注日
  SAFE_CAST( da.properties.date_closing_lost_kt_koshin AS DATE) AS date_closing_lost_kt_koshin,
  SAFE_CAST( da.properties.date_closing_lost_kt_taikyo AS DATE) AS date_closing_lost_kt_taikyo,
  da.properties.kt_date AS date_of_start_kt_mypage,--入居者管理くん（マイページ）運用開始日
  da.properties.ktk_udate AS date_of_start_kt_update,---入居者管理くん（更新機能）運用開始日,
  da.properties.ktt_udate AS date_of_start_kt_out,---入居者管理くん（退去機能）運用開始日
  da.properties.kt_churn As date_of_churn_kt_mypage,---入居者管理くん（マイページ）チャーン日
  da.properties.ktk_c As date_of_churn_kt_update,---入居者管理くん（更新機能）チャーン日
  da.properties.ktt_c As date_of_churn_kt_out,---入居者管理くん（退去機能）チャーン日
  da.additional_properties.kt_mypage_expected_date AS date_of_expected_start_ktm,--運用開始予定日マイページ
  da.additional_properties.kt_update_expected_date AS date_of_expected_start_ktu,--運用開始予定日更新機能
  da.additional_properties.kt_move_out_expected_date AS date_of_expected_start_kto,--運用開始予定日退去機能
--IKS
  da.additional_properties.date_of_start_iks_rent AS date_of_start_iks,--一括出稿くん（賃貸）運用開始日

--NSKおまかせ
  SAFE_CAST( da.properties.date_closing_lost_nsk AS DATE) AS date_closing_lost_nsk,--獲得後失注日
  da.properties.date_of_first_order_nskop,--内装工事くんおまかせプランCSPLの初回依頼日
  da.properties.nskop_re_approach_department,--NSKおまかせプラン_再アプローチ部署
  da.additional_properties.customer_layer,--商談者レイヤー
  da.additional_properties.customer_nsk,--顧客カテゴリー_NSK

--IKC
  da.properties.date_of_fix_churn_ikc, --イタンジ管理クラウド_チャーン確定日
  da.properties.date_of_churn_ikc, --イタンジ管理クラウド_チャーン日
  da.properties.date_of_start_ikc, --イタンジ管理クラウド_運用開始日
  da.properties.scheduled_date_of_strat_ikc, --イタンジ管理クラウド_運用開始予定日
  da.properties.monthly_cost_scheduled_month_to_start_recording_sales, --イタンジ管理クラウド_月額利用料発生予定日（営業時点）
  da.properties.scheduled_regular_end_date_update, --イタンジ管理クラウド_自走化(定例終了) 予定日
  da.properties.date_of_self_propelled_ikc, --イタンジ管理クラウド_自走化(定例終了)日
  da.properties.date_of_initial_cost_ikc, --イタンジ管理クラウド_初期発生日
  da.properties.scheduled_date_of_initial_cost_ikc, --イタンジ管理クラウド_初期発生予定日
  da.properties.initial_cost_scheduled_month_to_start_recording_sales, --イタンジ管理クラウド_初期発生予定日（営業時点）
  da.properties.date_of_ikc_kickoff_fix, --キックオフ実施日
  da.properties.dte_of_ikc_kickoff, --キックオフ実施予定日
  da.properties.trial_completion_date, --トライアル完了日
  da.properties.expected_trial_completion_date, --トライアル完了予定日
  da.properties.ikc_date_of_ankenka_yosan, --案件化・予算化した日付
  da.properties.trial_closing, --トライアル成約
  da.additional_properties.date_of_next_suggestion,--次回提案日
  da.additional_properties.stack_reason,--滞留理由（NA日が1ヶ月以上先の理由）
  da.additional_properties.request_probability,--【機能要望】要望確度
  da.additional_properties.feature_request_change,--【機能要望】機能イメージ/変更して欲しい点
  da.additional_properties.feature_request_problem,--【機能要望】機能がないことによる課題
  da.additional_properties.feature_request_situation,--【機能要望】業務レベルでの具体的な利用シーン
  da.additional_properties.evaluated_points,--評価された点（具体的な機能、金額、実績など）
  da.properties.mu_active_stage_last_month_,--申込受付くん_アクティブステージ（前月）
  da.additional_properties.effect_measurement, --効果測定



--駆けつけ
  da.properties.date_of_tossup_kaketsuke,--駆けつけトスアップ日

/*ディメンション：プロダクト依存*/
--NC
  da.properties.a11085 AS hankyo_year,  -- 反響件数（年間）
  da.properties.a13472 AS hankyo_raitenritsu,  -- 反響来店率
  da.properties.chukaitenposu,  -- 賃貸仲介店舗数
  da.properties.number_of_brokerage_stores,  -- 売買仲介店舗数  
  da.properties.suumo___ AS suumo_publication_count,  -- SUUMO掲載数
  da.properties.crm,  -- CRM
  da.properties.nc_keiyakuplan,  -- 契約プラン
  da.properties.initial_cost, -- 初期費用（成約のみ）
  da.properties.monthly_cost, -- 月額費用（成約のみ）
  da.properties.nc_sales_amount,  -- ノマドクラウド_売上げ金額
  da.properties.sales_nc_downmrr,--【sales管理用】NCアップセル一時ダウンセル金額（成約のアップセル金額出すのに使う）
  da.properties.nc_upsell_options,-- ノマドクラウド_アップセルオプション
  da.properties.nc_option_sales,--ノマドクラウドオプション（新規）
  da.properties.nc_op,--ノマドクラウドオプション（CS取引で使用中）
  da.properties.converter,--コンバーター
  da.properties.fc_ AS fc,--FC店舗
  da.properties.is______________ AS layer_change,--レイヤーチェンジ
  CASE 
   WHEN da.properties.chukaitenposu BETWEEN 0 AND 1 THEN '〜1'
   WHEN da.properties.chukaitenposu BETWEEN 2 AND 3 THEN '〜3'
   WHEN da.properties.chukaitenposu BETWEEN 4 AND 5 THEN '〜5'
   WHEN da.properties.chukaitenposu BETWEEN 6 AND 9 THEN '〜9'
   WHEN da.properties.chukaitenposu >= 10 THEN '10〜'
   ELSE NULL END AS section_chukaitenposu, -- 仲介店舗数区分
  CASE 
   WHEN da.properties.a11085 BETWEEN 0 AND 600 THEN '0〜600'
   WHEN da.properties.a11085 BETWEEN 601 AND 1200 THEN '601〜1200'
   WHEN da.properties.a11085 BETWEEN 1201 AND 2400 THEN '1201〜2400'
   WHEN da.properties.a11085 BETWEEN 2401 AND 3600 THEN '2401〜3600'
   WHEN da.properties.a11085 BETWEEN 3601 AND 4600 THEN '3601〜4600'
   WHEN da.properties.a11085 BETWEEN 4601 AND 6000 THEN '4601〜6000'
   WHEN da.properties.a11085 BETWEEN 6001 AND 12000 THEN '6001〜12000'
   WHEN da.properties.a11085 >= 12001 THEN '12001〜'
   ELSE NULL END AS section_hankyo_year, -- 反響年間区分
  SAFE_CAST(da.properties.mrr AS INT64) AS nccs_mrr,--ノマクラCSで利用中のMRR
  da.properties.nc_choka_plan,--超過料金プラン（新/旧）
  da.properties.nc_downselling,--ノマドクラウド_ダウンセル項目（複数選択）
  SAFE_CAST(da.properties.fee_of_nc_downselling AS INT64) AS fee_of_nc_downselling,--ノマドクラウド_ダウンセル金額
  da.properties.nc_______ AS nc_number_not_start_store,--ノマドクラウド_未導入店舗数
  da.properties.ncc_agreement_authorizer,--決済者合意（EPZ：関係値、SMB：費用対効果）
  da.properties.ncc_agreement_member,--現場キーマン合意（EPZ：費用対効果、SMB：満足度）
--MU
  IF(SAFE_ADD(da.properties.managed_rooms,da.properties.ippan_baikai) >= 500,1,0) AS flag_mu_seiyaku, -- MU成約フラグ（一般媒介含む）500戸以上
  SAFE_ADD(IFNULL(da.properties.managed_rooms,0), IFNULL(da.properties.ippan_baikai,0)) AS all_managed_rooms, --管理戸数(一般媒介物件数含む)  
  da.properties.n0yen_service AS paid_nk_mu,-- NK,MU有償であればチェック　★複数選択
  da.properties.ippan_baikai, -- 一般媒介物件数
  da.properties.mu_initial_cost,--MU初期費用
  da.properties.mu_monthly_cost,--MU想定MRR
  da.properties.contract_mu,--申込受付くん_契約形態
  da.properties.cost_of_initial_cost_mu_business AS mu_jigyo_initial_cost,--MU（事業用）初期費用
  da.properties.cost_of_monthly_mu_jigyo AS mu_jigyo_monthly_cost,--MU（事業用）想定MRR
  da.properties.contracts_mu_business AS contracts_mu_jigyo,--申込受付くん（事業用）_契約形態
  da.properties.mu_us_ds_contracts AS contract_mu_us_ds,--申込受付くん_契約形態（アップセル/ダウンセル）
  da.properties.mu_not_active_reason,--MU未アクティブ理由
  da.properties.reason_not_active_text,--未アクティブ理由（フリーテキスト）

--BK
  da.properties.bk_initial_cost AS intial_cost_of_bk,--BK初期費用
  da.properties.bk_monthly_cost AS monthly_cost_of_bk,--BK月額費用
--NK
  da.properties.nk_initial_cost AS intial_cost_of_nk,--NK初期費用
  da.properties.nk_monthly_cost AS monthly_cost_of_nk,--NK月額費用
  da.properties.contracts_nk,--内見予約くん_契約形態
--DK
  da.properties.dk_initial_cost,--DK初期費用
  da.properties.dk_monthly_cost,--DK想定MRR
  da.properties.dk_not_active_reason AS dkcs_not_active_reason,--DK未アクティブ理由
  da.properties.preparation_time AS dkcs_time_preparation,--事前準備時間(分)
  da.properties.operation_construction_time AS dkcs_time_operation_construction,--運用構築時間（分）
  da.properties.dk_delay_reason AS dkcs_reason_of_delay,--DK導入ビハインド理由
  da.properties.dounyu_yomi,--導入ヨミ（他プロダクトでも使用中）
  da.properties.implementing_comment AS dounyu_comment,--導入コメント（他プロダクトでも使用中）
--KT
  da.properties.kt_mrr AS monthly_cost_mypage, ---入居者管理くん(マイページ)MRR
  da.properties.kt_initial_cost AS initial_cost_mypage, ---入居者管理くん(マイページ)初期費用
  da.properties.mrr_ktk AS monthly_cost_koshinkinou, ---入居者管理くん(更新機能)MRR
  da.properties.ktk_s AS initial_cost_koshinkinou, ---入居者管理くん(更新機能)初期費用
  da.properties.mrr_ktt AS monthly_cost_taikyokinou, ---入居者管理くん(退去機能)MRR
  da.properties.ktt_s AS initial_cost_taikyokinou,  ---入居者管理くん(退去機能)初期費用
  da.additional_properties.kt_option_to_be_introduced,--入居者管理くん_導入予定機能
  da.properties.kt_yomi_mypage,--導入ヨミ_入居者管理くん（マイページ）
  da.properties.kt_yomi_move_out,--導入ヨミ_入居者管理くん（退去機能）
  da.properties.kt_yomi_update,--導入ヨミ_入居者管理くん（更新機能）

  CASE
    WHEN da.properties.seiyakuservie_torihiki IS NOT NULL AND da.properties.date_of_close >= '2022-11-01' AND da.properties.managed_rooms >= 200 THEN 1
    WHEN da.properties.seiyakuservie_torihiki IS NOT NULL AND da.properties.date_of_close <= '2022-10-31' THEN 1
    ELSE NULL END AS flag_closing_kpi_kt, --2022/11/1〜管理戸数200戸以上の条件が追加
  CASE
    WHEN da.properties.date_closing_lost_dk_mypage IS NOT NULL THEN 1
    WHEN da.properties.date_closing_lost_kt_koshin IS NOT NULL THEN 1
    WHEN da.properties.date_closing_lost_kt_taikyo IS NOT NULL THEN 1
    ELSE 0 END AS flag_kt_closing_lost,
--NSKおまかせ
  da.properties.nsk_proposal, -- NSK頭出しした？ 
  da.properties.nsk_________ AS nsk_reason_closing, --NSK成約の理由（選択）  
  da.properties.nsk_reason_lost, --NSK失注の理由（選択）　★複数選択
  da.properties.nsk_closed_lost_reason AS nsk_reason_lost_frree, --NSK失注の理由（フリーテキスト） 
  SAFE_CAST(da.properties.nsk_monthlycost AS INT64) AS nsk_monthlycost,--NSK月額費用
  SAFE_CAST(da.properties.nsk_intialcost AS INT64) AS nsk_intialcost,--NSK初期費用
  da.properties.nskop_soutei_mrr AS nsk_op_monthlycost,--内装工事くん（おまかせプラン）_想定MRR
  da.properties.mrr_nskop_reclose AS nsk_op_re_monthlycost,--内装工事くん（おまかせプラン）_想定MRR（再獲得）
  da.properties.nsk_trial, --NSKトライアル中か
  da.properties.nsk_mp_kokyaku_kadai,--NSKop顧客課題
  da.properties.nsk_mp_taikyotantou_meeting,--NSKop退去担当MTG
  da.properties.nsk_mp_form_ok,--NSKopフォームOK
  da.properties.nsk_managedrooms,--NSK利用戸数
  da.properties.scheduled_date_project_request,--案件依頼予定日（ヒアリングフォーム回答ベース）
  da.properties.nsk_closed_lost_reason, --NSK失注の理由（フリーテキスト）
  da.additional_properties.free_nskop_neck, --NSK-opネック

--NSK SaaS
  da.properties.nsk_saas_date_of_churn__,--内装工事くん（SaaS）チャーン日
  da.properties.nsk_saas_start,--内装工事くん（SaaS）運用開始日
  da.properties.member_of_nsksaascs,--NSKCS担当（SaaS）

--IKC 
  da.properties.intial_cost_of_sk AS intial_cost_of_ikc,--IKC初期費用
  da.properties.monthly_cost_of_sk AS monthly_cost_of_ikc,--IKC月額費用
  da.properties.product_decision_period, --業者・製品決定時期
  da.properties.decision_time, --決定時期
  da.properties.jurisdictional_department, --管轄部署  
  da.properties.date_of_discontinuation_consideration, --検討中止日
  da.properties.date_of_end_contracts_for_change, --切り替え用_契約終了日
  da.properties.proposal_deadline, --提案期限
  da.properties.desired_introduction_period, --導入希望時期（新システム稼働時期）
  da.properties.budget_application_period, --予算申請時期
  da.properties.discontinuation_of_consideration_reason_choice, --イタンジ管理クラウド_検討中止の理由（選択）
  da.properties.ikc_lost_reason_choice, --イタンジ管理クラウド_失注の理由（選択）
  da.properties.ikc_option, --イタンジ管理クラウド_案件タイプ
  da.properties.ikc_closing_reason_choice, --イタンジ管理クラウド_成約の理由（選択）
  da.properties.project_keyman, --プロジェクトキーマン
  da.properties.project_manager, --プロジェクト責任者
  da.properties.reason_of_change_contracts_free, --契約切り替えの理由（フリーテキスト）
  da.properties.needs_make_recontracts_deals, --契約切り替え後取引作成しますか？
  da.properties.services_used_after_contract_switching, --契約切り替え後利用するサービス
  da.properties.monthly_income_and_expenditure_report, --月次収支報告
  da.properties.discontinuation_of_consideration_reason_free, --検討中止の理由（フリーテキスト）
  da.properties.reason_for_consideration, --検討理由
  da.properties.monthly_cost_of_current_system, --現システム費用_月額費用
  da.properties.initial_cost_of_current_system, --現システム費用_初期費用
  da.properties.monthly_cost_customer_budget, --顧客予算感_月額費用
  da.properties.initial_cost_customer_budget, --顧客予算感_初期費用
  da.properties.important_points, --重要視するポイント
  da.properties.ikc_products_determined_by_other_companies, --他社決定製品
  da.properties.other_companyies_products_decision_reason_free, --他社製品決定の理由（フリー）
  da.properties.other_companyies_products_decision_reason_choice, --他社製品決定の理由（選択）
  da.properties.challenges_obstacles_to_proposals, --提案に対する課題・障害
  da.properties.introduction_bottleneck, --導入ネック
  da.properties.year_income_and_expenditure_report, --年次収支報告
  da.properties.maintenance_monthly_income_expenditure_report, --要設定メンテナンス_月次収支報告書（フリー）
  da.properties.maintenance_year_income_expenditure_report, --要設定メンテナンス_年次収支報告書（フリー）
  da.properties.ikc_up_option,--イタンジ管理クラウド_アップセルオプション
  da.properties.ikc_down_option,--イタンジ管理クラウド_ダウンセルオプション
  da.additional_properties.trial_ikc,--トライアル・導入ステータス
  da.additional_properties.ikc_toss,--IKCチームへトスアップか
  da.properties.add_managedrooms_business,--sales_居住用管理戸数+事業用管理戸数
  da.properties.ikc_kosuu_completed,--IKC_戸数ごと自走化完了日
  da.properties.kanrikosuu_business_use,--事業用管理戸数
  da.additional_properties.ikc_lead,--IKCリードである
  

--駆けつけ
  da.properties.rush AS name_of_kaketsuke,--現在利用中の駆けつけ企業名
  da.properties.kaketsuke_monthly_cost,--駆けつけ_想定月額費用
  da.properties.kaketsuke_initial_cost,--駆けつけ_初期費用
  da.properties.kaketsuke_mu,--駆けつけ_MU契約状態
  da.properties.kaketsuke_route,--駆けつけ_ルート
  da.properties.kaketsuke_irregular_cost_kizon,--駆けつけイレギュラー金額_既存
  da.properties.kaketsuke_irregular_contracts,--駆けつけイレギュラー金額_契約形態
  da.properties.kaketsuke_irregular_cost_new_month,--駆けつけイレギュラー金額_新規/月額
  da.properties.kaketsuke_irregular_cost_new_year,--駆けつけイレギュラー金額_新規/年払い
  da.properties.kaketsuke_new_or_existing,--駆けつけ新規or既存
  da.properties.kaketsuke_monthly_plan,--駆けつけ_月額プラン
  da.properties.kaketsuke_yearly_plan,--駆けつけ_年額プラン
--MUP
  da.properties.cost_of_monthly_mu_parking,--申込受付くん（駐車場）_想定月額費用
  da.properties.cost_of_initial_mu_parking,--申込受付くん（駐車場）_初期費用
--IKS
  da.properties.iks_monthly_cost,--一括出稿くん（賃貸）_月額費用
  da.properties.iks_initial_cost,--一括出稿くん（賃貸）_初期費用
  da.properties.iks_monthly_cost_sales,--一括出稿くん（売買）_月額費用
  da.properties.iks_initial_cost_sales,--一括出稿くん（売買）_初期費用
--売買
  da.additional_properties.needs_buy_option,--対象機能_売買（追客支援、接客支援、媒介契約管理）
  da.properties.n2_initial_cost,--2秒でブッカク！_初期費用
  da.properties.n2_monthly_cost,-- 2秒でブッカク！_月額費用
  da.properties.propo_initial_cost,--売買（追客支援）_初期費用・・・旧：プロポクラウド_初期費用  
  da.properties.propo_monthly_cost,--売買（追客支援）_月額費用・・・旧：プロポクラウド_月額費用
  da.additional_properties.initial_cost_buy_customer_service,--売買（接客支援）_初期費用
  da.additional_properties.monthly_cost_buy_customer_service,--売買（接客支援）_月額費用
  da.additional_properties.initial_cost_buy_mediation_agreement,--売買（媒介契約管理）_初期費用
  da.additional_properties.monthly_cost_buy_mediation_agreement,--売買（媒介契約管理）_月額費用
  da.properties.sale_appraisal_initial_cost,--売却査定_初期費用
  da.properties.sale_appraisal_monthly_cost,--売却査定_月額費用
  da.additional_properties.riyoukaishisouteibi,--利用開始想定日

--個別勉強会
  da.properties.new_d_individual_study_session_channel AS d_individual_study_session_channel,--個別勉強会_流入経路(2407 複数選択に置き換え)
  da.properties.individual_study_session_true_false,--個別勉強会をしたか？
--手紙施策
  da.properties.letter_type AS letter_type, -- 手紙の種類
  CASE
    WHEN da.properties.l_letter_read = "true" THEN 'はい'
    WHEN da.properties.l_letter_read = "false" THEN 'いいえ'
    ELSE null END AS letter_read, -- 手紙を読んだか？
  CASE
    WHEN da.properties.l_letter_information = "true" THEN 'はい'
    WHEN da.properties.l_letter_information = "false" THEN 'いいえ'
    ELSE null END AS letter_information, -- 手紙で情報取得できたか
  DATE(da.properties.l_letter_send_day) AS letter_send_day, -- 手紙送付希望日
  da.properties.letter_qr_lead AS letter_qr_lead, -- QC読み取り

/*ディメンション：IS*/
  CASE WHEN da.properties.needs_fs LIKE '%ノマドクラウド%' THEN 1 ELSE NULL END AS flag_needs_nc, --NC(アポ・商談)
  CASE WHEN da.properties.needs_fs LIKE '%申込%' THEN 1 ELSE NULL END AS flag_needs_mu, --MU(アポ・商談)
  CASE WHEN da.properties.needs_fs LIKE '%電子%' THEN 1 ELSE NULL END AS flag_needs_dk, --DK(アポ・商談)
  CASE WHEN da.properties.needs_fs LIKE '%更新%' THEN 1 ELSE NULL END AS flag_needs_kt, --KT(アポ・商談)
  CASE WHEN da.properties.needs_fs LIKE '%内装%' 
    AND da.properties.needs_fs LIKE '%マケプレ%' THEN 1 ELSE NULL END AS flag_needs_nskop, --NSKおまかせ(アポ・商談)
  CASE WHEN da.properties.needs_fs LIKE '%内装%' 
    AND (da.properties.needs_fs LIKE '%立会%' OR da.properties.needs_fs LIKE '%SaaS%') THEN 1 ELSE NULL END AS flag_needs_nsk, --NSK(アポ・商談)
  CASE WHEN da.properties.seiyakuservie_torihiki LIKE '%ノマドクラウド%' THEN 1 ELSE NULL END AS flag_seiyaku_nc, --NC(成約)
  CASE WHEN da.properties.seiyakuservie_torihiki LIKE '%申込%' THEN 1 ELSE NULL END AS flag_seiyaku_mu, --MU(成約)
  CASE WHEN da.properties.seiyakuservie_torihiki LIKE '%電子%' THEN 1 ELSE NULL END AS flag_seiyaku_dk, --DK(成約)
  CASE WHEN da.properties.seiyakuservie_torihiki LIKE '%更新%' THEN 1 ELSE NULL END AS flag_seiyaku_kt, --KT(成約)
  CASE WHEN da.properties.seiyakuservie_torihiki LIKE '%内装%'
    AND da.properties.seiyakuservie_torihiki LIKE '%マケプレ%' THEN 1 ELSE NULL END AS flag_seiyaku_nskop, --NSKop(成約)
  CASE WHEN da.properties.seiyakuservie_torihiki LIKE '%内装%' 
    AND (da.properties.seiyakuservie_torihiki LIKE '%立会%' OR da.properties.seiyakuservie_torihiki LIKE '%SaaS%') THEN 1 ELSE NULL END AS flag_seiyaku_nsk, --NSK(成約)
  CASE WHEN da.properties.lost_service LIKE '%ノマドクラウド%' THEN 1 ELSE NULL END AS flag_lost_nc, --NC(失注)
  CASE WHEN da.properties.lost_service LIKE '%申込%' THEN 1 ELSE NULL END AS flag_lost_mu, --MU(失注)
  CASE WHEN da.properties.lost_service LIKE '%電子%' THEN 1 ELSE NULL END AS flag_lost_dk, --DK(失注)
  CASE WHEN da.properties.lost_service LIKE '%更新%' THEN 1 ELSE NULL END AS flag_lost_kt, --KT(失注)
  CASE WHEN da.properties.lost_service LIKE '%内装%' 
   AND da.properties.lost_service LIKE '%マケプレ%' THEN 1 ELSE NULL END AS flag_lost_nskop, --NSKop(失注)
  CASE WHEN da.properties.lost_service LIKE '%内装%' 
   AND (da.properties.lost_service LIKE '%立会%' OR da.properties.lost_service LIKE '%SaaS%') THEN 1 ELSE NULL END AS flag_lost_nsk, --NSK(失注)
  da.properties.check_first_apointment AS is_point_first_apo,--初アポかどうか（202406 選択肢変更のためBOOLEAN → STRINGに変更）
  da.properties.yakushokulevel AS is_point_yakushokulevel,--ISポイント：役職レベル
  da.properties.web____________ AS is_point_web_riyou,--利用：web申込サービス
  da.properties.necessity_element_of_10,--必要性（10要素）

/*リードタイム*/
  --営業
  DATE_DIFF(da.properties.date_of_first_meet, da.properties.appoint_get_date, DAY) AS diff1_apo_to_meet, -- アポ〜商談
  DATE_DIFF(da.properties.date_of_close, da.properties.date_of_first_meet, DAY) AS diff2_meet_to_close, -- 商談〜成約
  DATE_DIFF(da.properties.date_of_close, da.properties.appoint_get_date, DAY) AS diff3_apo_to_close, -- アポ〜成約
  --MU
  DATE_DIFF(da.properties.mu_date, da.properties.date_of_close, DAY) AS diff_mu_close_to_start, -- 成約〜運用開始
  DATE_DIFF(da.properties.mu_churn, da.properties.mu_date, MONTH) AS diff_mu_start_to_churn, -- 運用開始〜チャーン（月）
  --DK
  DATE_DIFF(da.properties.dk_date,da.properties.date_of_close, DAY)AS diff_dk_close_to_start, -- 成約〜運用開始
  DATE_DIFF(da.properties.dk_churn,da.properties.dk_date, MONTH) AS diff_dk_start_to_churn, -- 運用開始〜チャーン（月）
  --KT（マイページ）
  DATE_DIFF(da.properties.kt_date,da.properties.date_of_close, DAY)AS diff_ktm_close_to_start, -- 成約〜運用開始
  DATE_DIFF(da.properties.kt_churn,da.properties.kt_date, MONTH) AS diff_ktm_start_to_churn, -- 運用開始〜チャーン（月）
  --NC
  DATE_DIFF(da.properties.nc_operation_start_date,da.properties.nc_seiyakubi, DAY)AS diff_nc_close_to_start, -- 成約〜運用開始
  DATE_DIFF(da.properties.nc_finish,da.properties.nc_operation_start_date, MONTH) AS diff_nc_start_to_churn, -- 運用開始〜チャーン（月） 

/*理由色々*/  
  /*sales*/
  da.properties.risuke_riyuu AS reason_reschedule,--リスケの理由
  da.properties.closed_won_reason AS reason_closing,--成約の理由
  da.properties.apo_cancel_riyu AS reason_apocancel,--アポキャンセル理由

  da.properties.closed_lost_reason AS reason_lost_free,--失注理由(フリーテキスト)
  da.properties.reason_lost,--失注理由(選択) ★複数選択
    CASE WHEN da.properties.reason_lost LIKE '%コスト%' THEN 1 ELSE NULL END AS lost_reason1_cost, --コスト
    CASE WHEN da.properties.reason_lost LIKE '%現場NG%' THEN 1 ELSE NULL END AS lost_reason2_genba_ng, --現場NG
    CASE WHEN da.properties.reason_lost LIKE '%上長NG%' THEN 1 ELSE NULL END AS lost_reason3_jyocho_ng, --上長NG
    CASE WHEN da.properties.reason_lost LIKE '%時期%' THEN 1 ELSE NULL END AS lost_reason4_jiki, --時期
    CASE WHEN da.properties.reason_lost LIKE '%競合採用%' THEN 1 ELSE NULL END AS lost_reason5_kyogosaiyou, --競合採用
    CASE WHEN da.properties.reason_lost LIKE '%システム連携%' THEN 1 ELSE NULL END AS lost_reason6_systemrenkei, --システム連携
    CASE WHEN da.properties.reason_lost LIKE '%担当者異動・退職%' THEN 1 ELSE NULL END AS lost_reason7_tantouidou_taishoku, --担当者異動・退職
    CASE WHEN da.properties.reason_lost LIKE '%業界団体・グループ会社などの外部圧力%' THEN 1 ELSE NULL END AS lost_reason8_industrygroup_groupcompany_gaibuatsuryoku, --業界団体・グループ会社などの外部圧力
    CASE WHEN da.properties.reason_lost LIKE '%利用頻度が低い' THEN 1 ELSE NULL END AS lost_reason9_riyouhindo_hikui, --利用頻度が低い
    CASE WHEN da.properties.reason_lost LIKE '%営業から聞いた話と違う%' THEN 1 ELSE NULL END AS lost_reason10_sales_kiitahanashi_chigau, --営業から聞いた話と違う
    CASE WHEN da.properties.reason_lost LIKE '%イタンジプロダクトアクティブ待ち%' THEN 1 ELSE NULL END AS lost_reason11_wait_itandi_product_active, --イタンジプロダクトアクティブ待ち
    CASE WHEN da.properties.reason_lost LIKE '%NG%' THEN 1 ELSE NULL END AS lost_reason12_ng, --NG
    CASE WHEN da.properties.reason_lost LIKE '%その他%' THEN 1 ELSE NULL END AS lost_reason13_sonota, --その他  

  /*MUCS*/
  da.properties.churn_reason,--チャーン理由
  da.properties.churn_reason_choices,--チャーン理由分類（複数選択）
    CASE WHEN da.properties.churn_reason_choices LIKE '%プロダクトが使いづらい%' THEN 1 ELSE NULL END AS mu_cnt_churn_reason1_products,
    CASE WHEN da.properties.churn_reason_choices LIKE '%営業時の話と違う%' THEN 1 ELSE NULL END AS mu_cnt_churn_reason2_sales,
    CASE WHEN da.properties.churn_reason_choices LIKE '%CSクレーム%' THEN 1 ELSE NULL END AS mu_cnt_churn_reason3_claim_for_cs,
    CASE WHEN da.properties.churn_reason_choices LIKE '%付帯クレーム%' THEN 1 ELSE NULL END AS mu_cnt_churn_reason4_claim_for_futai,
    CASE WHEN da.properties.churn_reason_choices LIKE '%仲介が使わない（BBが広まっていない）%' THEN 1 ELSE NULL END AS mu_cnt_churn_reason5_not_use,
    CASE WHEN da.properties.churn_reason_choices LIKE '%基幹との連携で他社に乗り換える%' THEN 1 ELSE NULL END AS mu_cnt_churn_reason6_change,
    CASE WHEN da.properties.churn_reason_choices LIKE '%運用フローを変えられない%' THEN 1 ELSE NULL END AS mu_cnt_churn_reason7_cannot_change_flow,
    CASE WHEN da.properties.churn_reason_choices LIKE '%社内統制が出来ない・反対派がいる%' THEN 1 ELSE NULL END AS mu_cnt_churn_reason8_cons,
    CASE WHEN da.properties.churn_reason_choices LIKE '%保証会社と連携していない%' THEN 1 ELSE NULL END AS mu_cnt_churn_reason9_not_alignment_to_insurance_company,
    CASE WHEN da.properties.churn_reason_choices LIKE '%閉業%' THEN 1 ELSE NULL END AS mu_cnt_churn_reason10_closed,
    CASE WHEN da.properties.churn_reason_choices LIKE '%不明%' THEN 1 ELSE NULL END AS mu_cnt_churn_reason11_elese,

  /*DKCS*/
  da.properties.reason_of_chrn_dk_free AS dkcs_reason_of_chrn_free,--DKチャーン理由（詳細）
  da.properties.reason_of_chrn_dk AS dkcs_reason_of_chrn,--DKチャーン理由（選択）
    CASE WHEN da.properties.reason_of_chrn_dk LIKE '%FSの説明と実際にできることに乖離があり、運用ができなかった%' THEN 1 ELSE NULL END AS dk_cnt_churn_reason1_sales,
    CASE WHEN da.properties.reason_of_chrn_dk LIKE '%先方担当者要因でオンボードが進まなかった%' THEN 1 ELSE NULL END AS dk_cnt_churn_reason2_person_in_charge,
    CASE WHEN da.properties.reason_of_chrn_dk LIKE '%MUの利用件数が少なく、DKの利用機会がないから%' THEN 1 ELSE NULL END AS dk_cnt_churn_reason3_not_work,
    CASE WHEN da.properties.reason_of_chrn_dk LIKE '%先方の社内状況が変わりやむを得ずチャーン%' THEN 1 ELSE NULL END AS dk_cnt_churn_reason4_change,
    CASE WHEN da.properties.reason_of_chrn_dk LIKE '%DKの機能的に先方の運用に対応ができず、利用が難しかったため%' THEN 1 ELSE NULL END AS dk_cnt_churn_reason5_function,
    CASE WHEN da.properties.reason_of_chrn_dk LIKE '%電子契約を使ってくれる仲介が少なく、利用件数が伸びないから%' THEN 1 ELSE NULL END AS dk_cnt_churn_reason6_not_use,
    CASE WHEN da.properties.reason_of_chrn_dk LIKE '%他社サービスへのリプレイス%' THEN 1 ELSE NULL END AS dk_cnt_churn_reason7_change_company,
    CASE WHEN da.properties.reason_of_chrn_dk LIKE '%オーナーからの理解を得ることができなかったため%' THEN 1 ELSE NULL END AS dk_cnt_churn_reason8_owner,
    CASE WHEN da.properties.reason_of_chrn_dk LIKE '%その他%' THEN 1 ELSE NULL END AS dk_cnt_churn_reason9_else,

  /*NCCS*/
  da.properties.nc_churn_detailed_reason,--チャーン詳細理由
  da.properties.nc_churn_reason,--ノマクラチャーン理由（複数選択）
    CASE WHEN da.properties.nc_churn_reason LIKE '%競合リプレイス(機能・総合力)%' THEN 1 ELSE NULL END AS cnt_churn_reason1_replace_all, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%競合リプレイス(金額)%' THEN 1 ELSE NULL END AS cnt_churn_reason2_replace_fee, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%自社開発%' THEN 1 ELSE NULL END AS cnt_churn_reason3_own_company, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%オンボーディング失敗%' THEN 1 ELSE NULL END AS cnt_churn_reason4_onbording, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%ターゲット外(反響が少ない)%' THEN 1 ELSE NULL END AS cnt_churn_reason5_not_target, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%業績悪化/経費削減%' THEN 1 ELSE NULL END AS cnt_churn_reason6_downturn, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%賃貸業務終了%' THEN 1 ELSE NULL END AS cnt_churn_reason7_rent_stop, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%倒産等%' THEN 1 ELSE NULL END AS cnt_churn_reason8_bankruptcy, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%費用対効果%' THEN 1 ELSE NULL END AS cnt_churn_reason9_cost_effectiveness, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%その他%' THEN 1 ELSE NULL END AS cnt_churn_reason10_else,
  -- MRR
    CASE WHEN da.properties.nc_churn_reason LIKE '%競合リプレイス(機能・総合力)%' THEN da.properties.mrr ELSE 0 END AS churn_reason1_replace_all, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%競合リプレイス(金額)%' THEN da.properties.mrr ELSE 0 END AS churn_reason2_replace_fee, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%自社開発%' THEN da.properties.mrr ELSE 0 END AS churn_reason3_own_company, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%オンボーディング失敗%' THEN da.properties.mrr ELSE 0 END AS churn_reason4_onbording, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%ターゲット外(反響が少ない)%' THEN da.properties.mrr ELSE 0 END AS churn_reason5_not_target, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%業績悪化/経費削減%' THEN da.properties.mrr ELSE 0 END AS churn_reason6_downturn, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%賃貸業務終了%' THEN da.properties.mrr ELSE 0 END AS churn_reason7_rent_stop, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%倒産等%' THEN da.properties.mrr ELSE 0 END AS churn_reason8_bankruptcy, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%費用対効果%' THEN da.properties.mrr ELSE 0 END AS churn_reason9_cost_effectiveness, 
    CASE WHEN da.properties.nc_churn_reason LIKE '%その他%' THEN da.properties.mrr ELSE 0 END AS churn_reason10_else,

  da.properties.reason_of_nc_downselling_free,--ノマドクラウド_ダウンセル理由（フリー）
  da.properties.reason_of_nc_downselling,	--ノマドクラウド_ダウンセル理由（複数選択）
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%オプション解約%' THEN 1 ELSE NULL END AS cnt_downsell_reason1_end_of_option,
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%競合比較%' THEN 1 ELSE NULL END AS cnt_downsell_reason2_conflict,
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%業績悪化/経費削減%' THEN 1 ELSE NULL END AS cnt_downsell_reason3_downturn,
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%費用対が合わず減額%' THEN 1 ELSE NULL END AS cnt_downsell_reason4_cost_effectiveness,
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%プランダウン（拠点縮小）%' THEN 1 ELSE NULL END AS cnt_downsell_reason5_down_base,
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%プランダウン（反響数減少）%' THEN 1 ELSE NULL END AS cnt_downsell_reason6_down_reaction,
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%その他%' THEN 1 ELSE NULL END AS cnt_downsell_reason7_else,
  --MRR
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%オプション解約%' THEN SAFE_CAST(da.properties.fee_of_nc_downselling AS INT64) ELSE 0 END AS downsell_reason1_end_of_option,
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%競合比較%' THEN SAFE_CAST(da.properties.fee_of_nc_downselling AS INT64) ELSE 0 END AS downsell_reason2_conflict,
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%業績悪化/経費削減%' THEN SAFE_CAST(da.properties.fee_of_nc_downselling AS INT64) ELSE 0 END AS downsell_reason3_downturn,
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%費用対が合わず減額%' THEN SAFE_CAST(da.properties.fee_of_nc_downselling AS INT64) ELSE 0 END AS downsell_reason4_cost_effectiveness,
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%プランダウン（拠点縮小）%' THEN SAFE_CAST(da.properties.fee_of_nc_downselling AS INT64) ELSE 0 END AS downsell_reason5_down_base,
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%プランダウン（反響数減少）%' THEN SAFE_CAST(da.properties.fee_of_nc_downselling AS INT64) ELSE 0 END AS downsell_reason6_down_reaction,
    CASE WHEN da.properties.reason_of_nc_downselling LIKE '%その他%' THEN SAFE_CAST(da.properties.fee_of_nc_downselling AS INT64) ELSE 0 END AS downsell_reason7_else,
  
  da.properties.reason_of_nc_not_downselling_free,--ノマドクラウド_ダウンセル回避理由（フリー）
  da.properties.reason_of_nc_not_downselling,--ノマドクラウド_ダウンセル回避理由（複数選択）
    CASE WHEN da.properties.reason_of_nc_not_downselling LIKE '%拠点拡大によるアップセルで調整%' THEN 1 ELSE NULL END AS cnt_not_downsell_reason1_upselling,
    CASE WHEN da.properties.reason_of_nc_not_downselling LIKE '%イタンジサービス向上の展望トークによる回避%' THEN 1 ELSE NULL END AS cnt_not_downsell_reason2_itandi_service,
    CASE WHEN da.properties.reason_of_nc_not_downselling LIKE '%スタンダードプランに集約していることによる回避%' THEN 1 ELSE NULL END AS cnt_not_downsell_reason3_standard_plan,
    CASE WHEN da.properties.reason_of_nc_not_downselling LIKE '%すでに安く提供しているため断りによる回避%' THEN 1 ELSE NULL END AS cnt_not_downsell_reason4_already_cheap,
    CASE WHEN da.properties.reason_of_nc_not_downselling LIKE '%その他%' THEN 1 ELSE NULL END AS cnt_not_downsell_reason5_else,
  --MRR
    CASE WHEN da.properties.reason_of_nc_not_downselling LIKE '%拠点拡大によるアップセルで調整%' THEN SAFE_CAST(da.properties.mrr AS INT64) ELSE 0 END AS not_downsell_reason1_upselling,
    CASE WHEN da.properties.reason_of_nc_not_downselling LIKE '%イタンジサービス向上の展望トークによる回避%' THEN SAFE_CAST(da.properties.mrr AS INT64) ELSE 0 END AS not_downsell_reason2_itandi_service,
    CASE WHEN da.properties.reason_of_nc_not_downselling LIKE '%スタンダードプランに集約していることによる回避%' THEN SAFE_CAST(da.properties.mrr AS INT64) ELSE 0 END AS not_downsell_reason3_standard_plan,
    CASE WHEN da.properties.reason_of_nc_not_downselling LIKE '%すでに安く提供しているため断りによる回避%' THEN SAFE_CAST(da.properties.mrr AS INT64) ELSE 0 END AS not_downsell_reason4_already_cheap,
    CASE WHEN da.properties.reason_of_nc_not_downselling LIKE '%その他%' THEN SAFE_CAST(da.properties.mrr AS INT64) ELSE 0 END AS not_downsell_reason5_else,

  da.properties.nc_upsell_details AS reason_of_nc_upsell_free,--ノマドクラウド_アップセル理由（フリー）
  da.properties.reason_of_nc_upselling AS reason_of_nc_upsell,--ノマドクラウド_アップセル理由（複数選択）
    CASE WHEN da.properties.reason_of_nc_upselling LIKE '%オプション追加%' THEN 1 ELSE NULL END AS upsell_reason1_add_option, 
    CASE WHEN da.properties.reason_of_nc_upselling LIKE '%プランUP%' THEN 1 ELSE NULL END AS upsell_reason2_plan_up, 
    CASE WHEN da.properties.reason_of_nc_upselling LIKE '%店舗追加（新店舗追加）%' THEN 1 ELSE NULL END AS upsell_reason3_new_store, 
    CASE WHEN da.properties.reason_of_nc_upselling LIKE '%拠点拡大（既存店舗追加）%' THEN 1 ELSE NULL END AS upsell_reason4_add_store,
    CASE WHEN da.properties.reason_of_nc_upselling LIKE '%その他%' THEN 1 ELSE NULL END AS upsell_reason5_else, 

  da.properties.nccs_deel_lost_reasons AS reason_of_nc_not_upsell,--ノマドクラウド_アップセル失注理由
    CASE WHEN da.properties.nccs_deel_lost_reasons LIKE '%具体化せずに失注（見積もり未送付）%' THEN 1 ELSE NULL END AS lost_reason1_not_quotation, 
    CASE WHEN da.properties.nccs_deel_lost_reasons LIKE '%見積もり送ったが失注%' THEN 1 ELSE NULL END AS lost_reason2_done_quotation, 
    CASE WHEN da.properties.nccs_deel_lost_reasons LIKE '%時期先で検討中（今後やるかも）%' THEN 1 ELSE NULL END AS lost_reason3_timing, 
    CASE WHEN da.properties.nccs_deel_lost_reasons LIKE '%費用対効果が合わず失注%' THEN 1 ELSE NULL END AS lost_reason4_cost_effectiveness, 
    CASE WHEN da.properties.nccs_deel_lost_reasons LIKE '%導入メリットを感じられず失注%' THEN 1 ELSE NULL END AS lost_reason5_merit, 
    CASE WHEN da.properties.nccs_deel_lost_reasons LIKE '%機能不足で失注%' THEN 1 ELSE NULL END AS lost_reason6_not_enough, 
  /*KT CS*/
  da.properties.kt_churn_reason_text AS reason_of_kt_churn_free, ---入居者管理くん_チャーン理由_詳細テキスト
  da.properties.kt_churn_reason AS reason_of_kt_churn,---入居者管理くん_チャーン理由（複数選択）
    CASE WHEN da.properties.kt_churn_reason LIKE '%更新退去くん機能を使いこなせない%' THEN 1 ELSE NULL END AS kt_reason1_churn_not_quotation_update,
    CASE WHEN da.properties.kt_churn_reason LIKE '%更新は使えているが退去が使いこなせない%' THEN 1 ELSE NULL END AS kt_reason2_churn_not_quotation_only_out,
    CASE WHEN da.properties.kt_churn_reason LIKE '%退去は使えているが更新が使いこなせない%' THEN 1 ELSE NULL END AS kt_reason3_churn_not_quotation_only_update,
    CASE WHEN da.properties.kt_churn_reason LIKE '%賃貸管理業を撤退する%' THEN 1 ELSE NULL END AS kt_reason4_churn_rent_stop,
    CASE WHEN da.properties.kt_churn_reason LIKE '%他社の同機能へ切り替え%' THEN 1 ELSE NULL END AS kt_reason5_churn_change,
    CASE WHEN da.properties.kt_churn_reason LIKE '%欲しい機能がなく運用ができない%' THEN 1 ELSE NULL END AS kt_reason6_not_needs,
    CASE WHEN da.properties.kt_churn_reason LIKE '%その他%' THEN 1 ELSE NULL END AS kt_reason7_churn_else,

  da.properties.kt_cancel_reason_text AS reason_of_kt_cancel_free,---入居者管理くん_キャンセル理由_詳細テキスト
  da.properties.kt_cancel_reason AS reason_of_kt_cancel, ---入居者管理くん_キャンセル理由（複数選択）
    CASE WHEN da.properties.kt_cancel_reason LIKE '%営業時に聞いていた機能がなかった%' THEN 1 ELSE NULL END AS kt_reason1_cancel_different,
    CASE WHEN da.properties.kt_cancel_reason LIKE '%やはり導入の必要性を感じなくなった%' THEN 1 ELSE NULL END AS kt_reason2_cancel_not_needs,
    CASE WHEN da.properties.kt_cancel_reason LIKE '%賃貸管理業撤退%' THEN 1 ELSE NULL END AS kt_reason3_stop_rent,
    CASE WHEN da.properties.kt_cancel_reason LIKE '%その他%' THEN 1 ELSE NULL END AS kt_reason4_cance_else,

  da.properties.reason_cancel_churn_kt_update AS reason_of_kt_cancel_update, ---入居者管理くん（更新機能）_チャーン・キャンセル理由（複数選択）
    CASE WHEN da.properties.reason_cancel_churn_kt_update LIKE '%営業時に聞いていた機能がなかった%' THEN 1 ELSE NULL END AS kt_kk_reason1_cancel_different,
    CASE WHEN da.properties.reason_cancel_churn_kt_update LIKE '%他社の同機能への切り替え%' THEN 1 ELSE NULL END AS kt_kk_reason2_cancel_change,
    CASE WHEN da.properties.reason_cancel_churn_kt_update LIKE '%電子契約のメリットを感じない%' THEN 1 ELSE NULL END AS kt_kk_reason3_cancel_not_needs_dk,
    CASE WHEN da.properties.reason_cancel_churn_kt_update LIKE '%欲しい機能がなかった／追加されなかった%' THEN 1 ELSE NULL END AS kt_kk_reason4_cancel_not_needs,
    CASE WHEN da.properties.reason_cancel_churn_kt_update LIKE '%その他%' THEN 1 ELSE NULL END AS kt_kk_reason5_cancel_else,

  da.properties.reason_cancel_churn_kt_taikyo AS reason_of_kt_cancel_out, ---入居者管理くん（退去機能）_チャーン・キャンセル理由（複数選択）
    CASE WHEN da.properties.reason_cancel_churn_kt_taikyo LIKE '%営業時に聞いていた機能がなかった%' THEN 1 ELSE NULL END AS kt_tk_reason1_cancel_different,
    CASE WHEN da.properties.reason_cancel_churn_kt_taikyo LIKE '%他社の同機能への切り替え%' THEN 1 ELSE NULL END AS kt_tk_reason2_cancel_change,
    CASE WHEN da.properties.reason_cancel_churn_kt_taikyo LIKE '%WEB受付をすでに実施している%' THEN 1 ELSE NULL END AS kt_tk_reason3_cancel_still_use_web,
    CASE WHEN da.properties.reason_cancel_churn_kt_taikyo LIKE '%欲しい機能がなかった／追加されなかった%' THEN 1 ELSE NULL END AS kt_tk_reason4_cancel_not_needs,
    CASE WHEN da.properties.reason_cancel_churn_kt_taikyo LIKE '%その他%' THEN 1 ELSE NULL END AS kt_tk_reason5_cancel_else,

  da.properties.kt_introduction_external_factor_reason_free,--導入外部要因理由（フリー）
  da.properties.kt_introduction_external_factor_reason_selection,--導入外部要因理由（選択）
    CASE WHEN da.properties.kt_introduction_external_factor_reason_selection LIKE '%無%' THEN 1 ELSE NULL END AS kt_reason1_dounyu_non,
    CASE WHEN da.properties.kt_introduction_external_factor_reason_selection LIKE '%有_相談前%' THEN 1 ELSE NULL END AS kt_reason2_dounyu_before,
    CASE WHEN da.properties.kt_introduction_external_factor_reason_selection LIKE '%有_MU先行導入%' THEN 1 ELSE NULL END AS kt_reason3_dounyu_mu,
    CASE WHEN da.properties.kt_introduction_external_factor_reason_selection LIKE '%有_基幹システムの入替%' THEN 1 ELSE NULL END AS kt_reason4_dounyu_change_kikan,
    CASE WHEN da.properties.kt_introduction_external_factor_reason_selection LIKE '%有_人事配置変更%' THEN 1 ELSE NULL END AS kt_reason5_dounyu_member,
    CASE WHEN da.properties.kt_introduction_external_factor_reason_selection LIKE '%有_経理手続上日付指定%' THEN 1 ELSE NULL END AS kt_reason6_dounyu_accounts_date,
    CASE WHEN da.properties.kt_introduction_external_factor_reason_selection LIKE '%有_定借のみでKT利用%' THEN 1 ELSE NULL END AS kt_reason7_dounyu_kt_only,
    CASE WHEN da.properties.kt_introduction_external_factor_reason_selection LIKE '%有_その他（詳細フリーへ記載）%' THEN 1 ELSE NULL END AS kt_reason8_dounyu_else,

  /*ステージに入った日*/ --タイムスタンプのため、使用する場合はタイムゾーン指定が必要
  da.properties.hs_v2_date_entered_139227519, -- Date entered "【無料掲載】見積書回収 (BB営業パイプライン)"
  da.properties.hs_v2_date_entered_139227518, -- Date entered "【無料掲載】見積書待ち (BB営業パイプライン)"
  da.properties.hs_v2_date_entered_139227512, -- Date entered "0) リスケ中 (BB営業パイプライン)"
  da.properties.hs_v2_date_entered_136464484, -- Date entered "1) アポ獲得/未商談 (BB営業パイプライン)"
  da.properties.hs_v2_date_entered_139227513, -- Date entered "2) 商談実施済/商談中 (BB営業パイプライン)"
  da.properties.hs_v2_date_entered_139227514, -- Date entered "3) 案件化 (BB営業パイプライン)"
  da.properties.hs_v2_date_entered_1013725872, --Date entered "4) 価値合意 (BB営業パイプライン)"
  da.properties.hs_v2_date_entered_1013632295, --Date entered "5) 導入合意 (BB営業パイプライン)"
  da.properties.hs_v2_date_entered_139227515, -- Date entered "6) 価格合意 (BB営業パイプライン)"
  da.properties.hs_v2_date_entered_139227516, -- Date entered "7) 稟議申請完了 (BB営業パイプライン)"
  da.properties.hs_v2_date_entered_136464485, -- Date entered "8) 成約 (BB営業パイプライン)"
  da.properties.hs_v2_date_entered_139227517, -- Date entered "アポキャンセル (BB営業パイプライン)"
  da.properties.hs_v2_date_entered_136464486, -- Date entered "失注 (BB営業パイプライン)"

  da.properties.hs_v2_date_entered_1408635, -- Date entered "0) リスケ中 (NC営業パイプライン)"
  da.properties.hs_v2_date_entered_1408636, -- Date entered "1) アポ獲得・未商談 (NC営業パイプライン)"
  da.properties.hs_v2_date_entered_1408637, -- Date entered "2) 打合せ実施済 (NC営業パイプライン)"
  da.properties.hs_v2_date_entered_1408638, -- Date entered "3) 課題/理想ヒアリング・価値合意した (NC営業パイプライン)"
  da.properties.hs_v2_date_entered_1408639, -- Date entered "4) 金額合意 (NC営業パイプライン)"
  da.properties.hs_v2_date_entered_1408640, -- Date entered "5) 最終意思決定者が合意した (NC営業パイプライン)"
  da.properties.hs_v2_date_entered_1489479, -- Date entered "6) 成約 (NC営業パイプライン)"
  da.properties.hs_v2_date_entered_24129026, -- Date entered "アポキャンセル (NC営業パイプライン)"
  da.properties.hs_v2_date_entered_1408641, -- Date entered "失注 (NC営業パイプライン)"

  da.properties.hs_v2_date_entered_53680681, -- Date entered "0) リスケ中 (NSKおまかせプラン営業パイプライン)"
  da.properties.hs_v2_date_entered_53680682, -- Date entered "1) アポ獲得・未商談 (NSKおまかせプラン営業パイプライン)"  
  da.properties.hs_v2_date_entered_173200686, -- Date entered "2) 打合せ実施済 (NSKおまかせプラン営業パイプライン)"  
  da.additional_properties.hs_v2_date_entered_1008671509, -- Date entered "3) 課題/理想ヒアリング・価値合意した (NSKおまかせプラン営業パイプライン)"  
  da.additional_properties.hs_v2_date_entered_1008671510, -- Date entered "4) キーマンが合意した (NSKおまかせプラン営業パイプライン)"  
  da.properties.hs_v2_date_entered_53680683, -- Date entered "5) ヒアリングフォーム待ち (NSKおまかせプラン営業パイプライン)"
  da.properties.hs_v2_date_entered_53680684, -- Date entered "6) 成約 (NSKおまかせプラン営業パイプライン)"
  da.properties.hs_v2_date_entered_53680685, -- Date entered "7) 自然流入獲得 (NSKおまかせプラン営業パイプライン)"
  da.additional_properties.hs_v2_date_entered_1027953740, -- Date entered "8) 営業再獲得 (NSKおまかせプラン営業パイプライン)"
  da.properties.hs_v2_date_entered_53680686, -- Date entered "アポキャンセル (NSKおまかせプラン営業パイプライン)"
  da.properties.hs_v2_date_entered_53680687, -- Date entered "失注 (NSKおまかせプラン営業パイプライン)"

  da.properties.hs_v2_date_entered_937123091,--Date entered ""H）初回利用確認完了 (BKCS)""
  da.properties.hs_v2_date_entered_937654887,--Date entered ""H）初回利用確認完了 (DKCS)""
  da.properties.hs_v2_date_entered_937654894,--Date entered ""H）初回利用確認完了 (KTCS)""
  da.properties.hs_v2_date_entered_937602474,--Date entered ""H）初回利用確認完了 (MUCS)""
  da.properties.hs_v2_date_entered_937602606,--Date entered ""H）初回利用確認完了 (NKCS)""

  da.additional_properties.hs_v2_date_entered_106385770, --description: Date entered "B）他プロダクトの導入待ち (MUCS)"
  da.additional_properties.hs_v2_date_entered_14976027, --description: Date entered "A）申込書獲得 (MUCS)"
  da.additional_properties.hs_v2_date_entered_14976028, --description: Date entered "D）初回連絡完了 (MUCS)"
  da.additional_properties.hs_v2_date_entered_14976030, --description: Date entered "F）レクチャー完了 (MUCS)"
  da.additional_properties.hs_v2_date_entered_14976388, --description: Date entered "G）導入完了 (MUCS)"
  da.additional_properties.hs_v2_date_entered_14980002, --description: Date entered "拠点管理用ステージ (MUCS)"
  da.additional_properties.hs_v2_date_entered_14982565, --description: Date entered "O）導入後チャーン (MUCS)"
  da.additional_properties.hs_v2_date_entered_937602473, --description: Date entered "C）導入前チャーン (MUCS)"
  da.additional_properties.hs_v2_date_entered_937602475, --description: Date entered "I）導入後スタック（Stage0） (MUCS)"
  da.additional_properties.hs_v2_date_entered_937602476, --description: Date entered "J）未アクティブ（Stage1） (MUCS)"
  da.additional_properties.hs_v2_date_entered_937602477, --description: Date entered "K）アクティブ中（Stage2） (MUCS)"
  da.additional_properties.hs_v2_date_entered_937602478, --description: Date entered "L）アクティブ済（Stage3） (MUCS)"
  da.additional_properties.hs_v2_date_entered_937602479, --description: Date entered "M）チャーン連絡あり (MUCS)"
  da.additional_properties.hs_v2_date_entered_14976029, --description: Date entered "E）キックオフ完了(レク日決定) (MUCS)"


  da.additional_properties.hs_v2_date_entered_100084860, --description: Date entered 案件作成 (ノマクラCS_ダウンセル)
da.additional_properties.hs_v2_date_entered_100084865, --description: Date entered ダウンセル (ノマクラCS_ダウンセル)
da.additional_properties.hs_v2_date_entered_100084866, --description: Date entered ダウンセル回避 (ノマクラCS_ダウンセル)
da.additional_properties.hs_v2_date_entered_10098789, --description: Date entered チャーン連絡あり (ノマクラCS)

da.additional_properties.hs_v2_date_entered_101327900, --description: Date entered チャーン_オプションのみ (KTCS)
da.additional_properties.hs_v2_date_entered_106327974, --description: Date entered B）他プロダクトの導入待ち (BKCS)
da.additional_properties.hs_v2_date_entered_106430494, --description: Date entered B）他プロダクトの導入待ち (KTCS)
da.additional_properties.hs_v2_date_entered_106441032, --description: Date entered B）他プロダクトの導入待ち (DKCS)
da.additional_properties.hs_v2_date_entered_106451871, --description: Date entered D）初回連絡完了 (NKCS)
da.additional_properties.hs_v2_date_entered_106451872, --description: Date entered 他プロダクトの導入待ち (NSK CS)
da.additional_properties.hs_v2_date_entered_1159215, --description: Date entered A）申込書獲得 (KTCS)
da.additional_properties.hs_v2_date_entered_1159217, --description: Date entered G）導入完了 (KTCS)
da.additional_properties.hs_v2_date_entered_11969197, --description: Date entered 獲得後失注 (ノマクラCS)
da.additional_properties.hs_v2_date_entered_13475643, --description: Date entered D）初回連絡完了 (KTCS)
da.additional_properties.hs_v2_date_entered_13677124, --description: Date entered S4：サクセス(1年位以上経過) (ノマクラCS)
da.additional_properties.hs_v2_date_entered_1388039, --description: Date entered S1：オンボ中 (ノマクラCS)
da.additional_properties.hs_v2_date_entered_1388041, --description: Date entered S2：アダプション中(サクセスしてない) (ノマクラCS)
da.additional_properties.hs_v2_date_entered_1388042, --description: Date entered S3：アダプション中(サクセスした) (ノマクラCS)
da.additional_properties.hs_v2_date_entered_1388043, --description: Date entered チャーン確定 (ノマクラCS)
da.additional_properties.hs_v2_date_entered_1388076, --description: Date entered 契約終了（チャーン） (ノマクラCS)
da.additional_properties.hs_v2_date_entered_13891128, --description: Date entered O）導入後チャーン (DKCS)
da.additional_properties.hs_v2_date_entered_13891129, --description: Date entered E）キックオフ完了(レク日決定) (DKCS)
da.additional_properties.hs_v2_date_entered_13891130, --description: Date entered F）レクチャー完了 (DKCS)
da.additional_properties.hs_v2_date_entered_13891131, --description: Date entered G）導入完了 (DKCS)
da.additional_properties.hs_v2_date_entered_14479410, --description: Date entered A）申込書獲得 (DKCS)
da.additional_properties.hs_v2_date_entered_147875980, --description: Date entered ダウンセルせずチャーン (ノマクラCS_ダウンセル)
da.additional_properties.hs_v2_date_entered_14955442, --description: Date entered G）導入完了 (BKCS)
da.additional_properties.hs_v2_date_entered_14960203, --description: Date entered O）導入後チャーン (BKCS)
da.additional_properties.hs_v2_date_entered_14972515, --description: Date entered A）申込書獲得 (BKCS)
da.additional_properties.hs_v2_date_entered_14976047, --description: Date entered O）導入後チャーン (NKCS)
da.additional_properties.hs_v2_date_entered_14982555, --description: Date entered A）申込書獲得 (NKCS)
da.additional_properties.hs_v2_date_entered_14982557, --description: Date entered E）キックオフ完了(レク日決定) (NKCS)
da.additional_properties.hs_v2_date_entered_14982558, --description: Date entered F）レクチャー完了 (NKCS)
da.additional_properties.hs_v2_date_entered_14982562, --description: Date entered G）導入完了 (NKCS)
da.additional_properties.hs_v2_date_entered_15040628, --description: Date entered 申込書獲得 (NSK CS)
da.additional_properties.hs_v2_date_entered_15051299, --description: Date entered 事前準備 (NSK CS)
da.additional_properties.hs_v2_date_entered_15051300, --description: Date entered キックオフ完了 (NSK CS)
da.additional_properties.hs_v2_date_entered_15051301, --description: Date entered レクチャー完了 (NSK CS)
da.additional_properties.hs_v2_date_entered_15051302, --description: Date entered C (NSK CS)
da.additional_properties.hs_v2_date_entered_15051303, --description: Date entered B (NSK CS)
da.additional_properties.hs_v2_date_entered_15051304, --description: Date entered A (NSK CS)
da.additional_properties.hs_v2_date_entered_15051305, --description: Date entered 導入完了 (NSK CS)
da.additional_properties.hs_v2_date_entered_15051307, --description: Date entered チャーン (NSK CS)
da.additional_properties.hs_v2_date_entered_15309105, --description: Date entered 成約 (ノマクラCS_案件管理)
da.additional_properties.hs_v2_date_entered_15309106, --description: Date entered 失注 (ノマクラCS_案件管理)
da.additional_properties.hs_v2_date_entered_167476030, --description: Date entered 運用開始 (NSKおまかせプランCS)
da.additional_properties.hs_v2_date_entered_167476031, --description: Date entered 営業再アプローチ対象 (NSKおまかせプランCS)
da.additional_properties.hs_v2_date_entered_167476032, --description: Date entered 営業再獲得・初回依頼 (NSKおまかせプランCS)
da.additional_properties.hs_v2_date_entered_167476036, --description: Date entered 対象外・チャーン予定 (NSKおまかせプランCS)
da.additional_properties.hs_v2_date_entered_17733721, --description: Date entered D）初回連絡完了 (DKCS)
da.additional_properties.hs_v2_date_entered_17733724, --description: Date entered NCスターターパック運用中 (ノマクラCS)
da.additional_properties.hs_v2_date_entered_182093087, --description: Date entered 申込書獲得 (IKS CS)
da.additional_properties.hs_v2_date_entered_182093088, --description: Date entered 導入完了 (IKS CS)
da.additional_properties.hs_v2_date_entered_182093089, --description: Date entered チャーン (IKS CS)
da.additional_properties.hs_v2_date_entered_1849328, --description: Date entered S0（導入対応中) (ノマクラCS)
da.additional_properties.hs_v2_date_entered_1849329, --description: Date entered S0（設定完了/運用開始まち) (ノマクラCS)
da.additional_properties.hs_v2_date_entered_192344324, --description: Date entered 導入中 (IKS CS)
da.additional_properties.hs_v2_date_entered_212638801, --description: Date entered トスアップ待ち (BBCSトスアップ)
da.additional_properties.hs_v2_date_entered_212638802, --description: Date entered トスアップ完了 (BBCSトスアップ)
da.additional_properties.hs_v2_date_entered_228984097, --description: Date entered アカウント作成待ち (NSKおまかせプランCS)
da.additional_properties.hs_v2_date_entered_247065444, --description: Date entered 1) 獲得済(キックオフ前) (IKCCS)
da.additional_properties.hs_v2_date_entered_247065445, --description: Date entered 2) トライアル中 (IKCCS)
da.additional_properties.hs_v2_date_entered_1025346625, --description: Date entered 2) トライアル完了クロージング待ち
da.additional_properties.hs_v2_date_entered_247065446, --description: Date entered 4) 導入中(初期費用請求済) (IKCCS)
da.additional_properties.hs_v2_date_entered_247065447, --description: Date entered 5) 請求開始(運用開始) (IKCCS)
da.additional_properties.hs_v2_date_entered_247065448, --description: Date entered 6) 定例終了自走化 (IKCCS)
da.additional_properties.hs_v2_date_entered_247065449, --description: Date entered 導入後チャーン (IKCCS)
da.additional_properties.hs_v2_date_entered_247065450, --description: Date entered 契約切り替え (IKCCS)
da.additional_properties.hs_v2_date_entered_977956699, --description: Date entered 0) 導入前チャーン (IKCCS)
da.additional_properties.hs_v2_date_entered_1000294454, --description: Date entered 3) 導入意思決定(初期費用請求待ち) (IKCCS)
da.additional_properties.hs_v2_date_entered_969249412, --description: Date entered チャーン連絡あり (IKCCS)
da.additional_properties.hs_v2_date_entered_247712691, --description: Date entered イタンジ管理クラウドへの切り替え (NSK CS)
da.additional_properties.hs_v2_date_entered_248721785, --description: Date entered イタンジ管理クラウドへの切り替え (KTCS)
da.additional_properties.hs_v2_date_entered_269497769, --description: Date entered 0) リスケ中 (BB_ダウンセル)
da.additional_properties.hs_v2_date_entered_269497770, --description: Date entered 1) 案件作成 (BB_ダウンセル)
da.additional_properties.hs_v2_date_entered_269497771, --description: Date entered 2) ダウンセル (BB_ダウンセル)
da.additional_properties.hs_v2_date_entered_269497772, --description: Date entered 3) ダウンセル回避 (BB_ダウンセル)
da.additional_properties.hs_v2_date_entered_269497773, --description: Date entered 4) ダウンセルせずチャーン (BB_ダウンセル)
da.additional_properties.hs_v2_date_entered_269553079, --description: Date entered 1) アポ獲得・未商談 (BB_アップセル)
da.additional_properties.hs_v2_date_entered_269553080, --description: Date entered 2) 打合せ実施済 (BB_アップセル)
da.additional_properties.hs_v2_date_entered_269553081, --description: Date entered 3) 課題/理想ヒアリング・価値合意した (BB_アップセル)
da.additional_properties.hs_v2_date_entered_269553152, --description: Date entered 4) キーマンが合意した (BB_アップセル)
da.additional_properties.hs_v2_date_entered_269553153, --description: Date entered 5) 最終意思決定者が合意した (BB_アップセル)
da.additional_properties.hs_v2_date_entered_269553154, --description: Date entered 6) 成約 (BB_アップセル)
da.additional_properties.hs_v2_date_entered_269559343, --description: Date entered 失注 (BB_アップセル)
da.additional_properties.hs_v2_date_entered_269559344, --description: Date entered アポキャンセル (BB_アップセル)
da.additional_properties.hs_v2_date_entered_67091248, --description: Date entered 連携申込（無料） (R_IKSパイプライン)
da.additional_properties.hs_v2_date_entered_67091249, --description: Date entered 連携申込（有料） (R_IKSパイプライン)
da.additional_properties.hs_v2_date_entered_67091250, --description: Date entered 設定完了（無料） (R_IKSパイプライン)
da.additional_properties.hs_v2_date_entered_67091251, --description: Date entered 設定完了（有料） (R_IKSパイプライン)
da.additional_properties.hs_v2_date_entered_67098450, --description: Date entered 利用停止 (R_IKSパイプライン)
da.additional_properties.hs_v2_date_entered_68303486, --description: Date entered メール配信待ち（無料） (R_IKSパイプライン)
da.additional_properties.hs_v2_date_entered_68303487, --description: Date entered メール配信待ち（有料） (R_IKSパイプライン)
da.additional_properties.hs_v2_date_entered_7323181, --description: Date entered 4）最終意志決定者合意 (ノマクラCS_案件管理)
da.additional_properties.hs_v2_date_entered_8984003, --description: Date entered 3）キーマンが合意した (ノマクラCS_案件管理)
da.additional_properties.hs_v2_date_entered_9326701, --description: Date entered 1）プランアップ・オプション提案 (ノマクラCS_案件管理)
da.additional_properties.hs_v2_date_entered_9336940, --description: Date entered 2）トライアル中 (ノマクラCS_案件管理)
da.additional_properties.hs_v2_date_entered_937123088, --description: Date entered D）初回連絡完了 (BKCS)
da.additional_properties.hs_v2_date_entered_937123089, --description: Date entered E）キックオフ完了(レク日決定) (BKCS)
da.additional_properties.hs_v2_date_entered_937123090, --description: Date entered F）レクチャー完了 (BKCS)
da.additional_properties.hs_v2_date_entered_937123092, --description: Date entered M）チャーン連絡あり (BKCS)
da.additional_properties.hs_v2_date_entered_937523489, --description: Date entered C）導入前チャーン (BKCS)
da.additional_properties.hs_v2_date_entered_937602604, --description: Date entered B）他プロダクトの導入待ち (NKCS)
da.additional_properties.hs_v2_date_entered_937602605, --description: Date entered C）導入前チャーン (NKCS)
da.additional_properties.hs_v2_date_entered_937602607, --description: Date entered M）チャーン連絡あり (NKCS)
da.additional_properties.hs_v2_date_entered_937654886, --description: Date entered C）導入前チャーン (DKCS)
da.additional_properties.hs_v2_date_entered_937654888, --description: Date entered I）導入後スタック（Stage0） (DKCS)
da.additional_properties.hs_v2_date_entered_937654889, --description: Date entered J）未アクティブ（Stage1） (DKCS)
da.additional_properties.hs_v2_date_entered_937654890, --description: Date entered K）アクティブ中（Stage2） (DKCS)
da.additional_properties.hs_v2_date_entered_937654891, --description: Date entered L）アクティブ済（Stage3） (DKCS)
da.additional_properties.hs_v2_date_entered_937654892, --description: Date entered M）チャーン連絡あり (DKCS)
da.additional_properties.hs_v2_date_entered_937654893, --description: Date entered C）導入前チャーン (KTCS)
da.additional_properties.hs_v2_date_entered_937654895, --description: Date entered I）導入後スタック（Stage0） (KTCS)
da.additional_properties.hs_v2_date_entered_937654896, --description: Date entered J）未アクティブ（Stage1） (KTCS)
da.additional_properties.hs_v2_date_entered_937654897, --description: Date entered K）アクティブ中（Stage2） (KTCS)
da.additional_properties.hs_v2_date_entered_937654898, --description: Date entered L）アクティブ済（Stage3） (KTCS)
da.additional_properties.hs_v2_date_entered_937654899, --description: Date entered M）チャーン連絡あり (KTCS)
da.additional_properties.hs_v2_date_entered_938501429, --description: Date entered 0) リスケ中 (売買営業パイプライン)
da.additional_properties.hs_v2_date_entered_938501430, --description: Date entered 1) アポ獲得・未商談 (売買営業パイプライン)
da.additional_properties.hs_v2_date_entered_938501431, --description: Date entered 2) 打合せ実施済 (売買営業パイプライン)
da.additional_properties.hs_v2_date_entered_938501432, --description: Date entered 3) 課題/理想ヒアリング・価値合意した (売買営業パイプライン)
da.additional_properties.hs_v2_date_entered_938501433, --description: Date entered 4) キーマンが合意した (売買営業パイプライン)
da.additional_properties.hs_v2_date_entered_938501434, --description: Date entered 5) 最終意思決定者が合意した (売買営業パイプライン)
da.additional_properties.hs_v2_date_entered_1022154933, --description: Date entered 6) トライアル成約 (売買営業パイプライン)
da.additional_properties.hs_v2_date_entered_938501435, --description: Date entered 7）成約 (売買営業パイプライン)
da.additional_properties.hs_v2_date_entered_940184954, --description: Date entered 失注 (売買営業パイプライン)
da.additional_properties.hs_v2_date_entered_940184955, --description: Date entered アポキャンセル (売買営業パイプライン)
da.additional_properties.hs_v2_date_entered_949754551, --description: Date entered 提案中 (IKCアップセル)
da.additional_properties.hs_v2_date_entered_949754552, --description: Date entered 見積書待ち (IKCアップセル)
da.additional_properties.hs_v2_date_entered_949754626, --description: Date entered 成約 (IKCアップセル)
da.additional_properties.hs_v2_date_entered_949754627, --description: Date entered 失注 (IKCアップセル)
da.additional_properties.hs_v2_date_entered_949798814, --description: Date entered 案件作成 (IKCダウンセル)
da.additional_properties.hs_v2_date_entered_949798815, --description: Date entered ダウンセル (IKCダウンセル)
da.additional_properties.hs_v2_date_entered_949798816, --description: Date entered ダウンセル回避 (IKCダウンセル)
da.additional_properties.hs_v2_date_entered_949798817, --description: Date entered ダウンセルせずチャーン (IKCダウンセル)
da.additional_properties.hs_v2_date_entered_9841835, --description: Date entered O）導入後チャーン (KTCS)
da.additional_properties.hs_v2_date_entered_99800128, --description: Date entered E）キックオフ完了(レク日決定) (KTCS)
da.additional_properties.hs_v2_date_entered_99810068, --description: Date entered F）レクチャー完了 (KTCS)
da.additional_properties.hs_v2_date_entered_1083608916, --description: Date entered ""アポキャンセル (IKC営業パイプライン)""
da.additional_properties.hs_v2_date_entered_963232388, --description: Date entered 直近見込なし（長期フォロー） (IKC営業パイプライン)
da.additional_properties.hs_v2_date_entered_952229985, --description: Date entered 0) リスケ中 (IKC営業パイプライン)
da.additional_properties.hs_v2_date_entered_247280454, --description: Date entered 1) アポ獲得・未商談 (IKC営業パイプライン)
da.properties.hs_v2_date_entered_247280455, --description: Date entered ""2) 商談実施済・商談中 (IKC営業パイプライン)""
da.properties.hs_v2_date_entered_255827847, --description: Date entered ""【使用不可】3) 検討本格化 (IKC営業パイプライン)""
da.properties.hs_v2_date_entered_247280456, --description: Date entered ""3) 課題解消提案中 (IKC営業パイプライン)""
da.properties.hs_v2_date_entered_247280457, --description: Date entered ""4) 案件化 (IKC営業パイプライン)""
da.properties.hs_v2_date_entered_247280458, --description: Date entered ""5) 価値合意 (IKC営業パイプライン)""
da.additional_properties.hs_v2_date_entered_247280459, --description: Date entered 【使用不可】7) 本提案済 (IKC営業パイプライン)
da.properties.hs_v2_date_entered_247174540, --description: Date entered ""6) 稟議申請完了 (IKC営業パイプライン)"""
da.properties.hs_v2_date_entered_247182132, --description: Date entered ""7) 成約 (IKC営業パイプライン)"""
da.additional_properties.hs_v2_date_entered_247280460, --description: Date entered 失注 (IKC営業パイプライン)
da.additional_properties.hs_v2_date_entered_247182133, --description: Date entered 【使用しない】検討中止 (IKC営業パイプライン)



  
/*hubspot company*/
  cm.properties.zip,
  cm.properties.city,
  cm.properties.area_bb_smb, --BBチーム（イレギュラーチーム考慮済み）
  cm.properties.bb_area_team_option,--エリア別担当チーム(BB内訳用)
  cm.properties.bbteam_cs,--FY25：BBCS担当チーム
  cm.properties.bbteam_fs,--FY25：BBFS担当チーム
  cm.properties.kyojuuyou_kanrikosu AS managed_rooms_company,
  CONCAT("https://app.hubspot.com/contacts/6532992/record/0-2/",cm.properties.hs_object_id) AS company_url,--会社url
  cm.properties.new_company_master_id AS company_master_id,
  cm.properties.is_acquisition_date_of_managed_units_select_date,--戸数取得日
  `itandi-data.udf_sales.reMember`(cm.properties.is_acquired_number_of_managed_units) AS member_of_get_managedrooms,--戸数取得者
  cm.properties.nc AS status_nc, ---ノマドクラウド
  cm.properties.mu AS status_mu, --申込受付くん
  cm.properties.ktm AS status_kt_mypage,---入居者管理くん（マイページ）
  cm.properties.ktk AS status_kt_update,---入居者管理くん（更新機能）
  cm.properties.ktt AS status_kt_out,---入居者管理くん（退去機能）
  cm.properties.dk AS status_dk,--電子契約くん
  cm.properties.option_rushed_stage AS status_kaketsuke,--駆けつけ


/*CS取引重複除外（拠点追加時など、同企業で複数取引作成時運用開始・チャーンを考慮するためのもの*/
/*運用開始*/
CASE
  WHEN `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'MUCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.mu_date DESC)
  ELSE NULL END AS num_mu_start,
CASE
  WHEN `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'DKCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.dk_date DESC)
  ELSE NULL END AS num_dk_start,
CASE
  WHEN `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'KTCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.kt_date DESC)
  ELSE NULL END AS num_kt_my_start,
CASE
  WHEN `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'KTCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.ktt_udate DESC)
  ELSE NULL END AS num_kt_up_start,
CASE
  WHEN `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'KTCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.ktk_c DESC)
  ELSE NULL END AS num_kt_taikyo_start,
CASE
  WHEN `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'NKCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.nk_date DESC)
  ELSE NULL END AS num_nk_start,
CASE
  WHEN `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'NKCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.bk_date DESC)
  ELSE NULL END AS num_bk_start,
CASE
  WHEN da.properties.zenkyo_cha = '全拠点でチャーン' AND `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'MUCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.mu_churn DESC) 
  ELSE NULL END AS num_mu_churn,
CASE
  WHEN da.properties.zenkyo_cha = '全拠点でチャーン' AND `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'DKCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.dk_churn DESC) 
  ELSE NULL END AS num_dk_churn,
CASE
  WHEN da.properties.zenkyo_cha = '全拠点でチャーン' AND `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'KTCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.kt_churn DESC) 
  ELSE NULL END AS num_kt_my_churn,
CASE
  WHEN da.properties.zenkyo_cha = '全拠点でチャーン' AND `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'KTCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.ktk_c DESC) 
  ELSE NULL END AS num_kt_up_churn,
CASE
  WHEN da.properties.zenkyo_cha = '全拠点でチャーン' AND `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'KTCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.ktt_c DESC) 
  ELSE NULL END AS num_kt_taikyo_churn,
CASE
  WHEN da.properties.zenkyo_cha = '全拠点でチャーン' AND `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'NKCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.nk_churn DESC) 
  ELSE NULL END AS num_nk_churn,
CASE
  WHEN da.properties.zenkyo_cha = '全拠点でチャーン' AND `itandi-data.udf_sales.rePipeline`(da.properties.pipeline) = 'BKCS'
  THEN ROW_NUMBER() OVER(PARTITION BY cm.properties.hs_object_id ORDER BY da.properties.bk_churn DESC) 
  ELSE NULL END AS num_bk_churn,


FROM `itandi-data.wh_hubspot.deals_full` da
LEFT JOIN `itandi-data.raw_hubspot.companies` cm ON da.associations.companies.results[SAFE_OFFSET(0)].id = cm.properties.hs_object_id
;
