CREATE OR REPLACE VIEW `itandi-data.wh_master_data.normalized_mucs_有償契約従量課金` AS
--MU有料従量課金

SELECT
        y.month,
        y.company_master_id,
        i.room_entry_unit_price, --"部屋申込数単価",
        SUM(y.count_moushikomi) AS count_moushikomi,
        SAFE_MULTIPLY(SUM(y.count_moushikomi), i.room_entry_unit_price) AS fee --"従量課金額"
    FROM
    (
        SELECT 
            DATE_TRUNC(DATE(eh.created_at,'Asia/Tokyo'), MONTH) AS month,
            CASE
                WHEN so.mu_company_master_id IS NULL THEN eh.company_master_id
                ELSE so.company_master_id
                END AS company_master_id,
            COUNT(*) AS count_moushikomi,--申込数
        FROM `raw_mu_db.entry_heads` AS eh
        -- 特殊運用を考慮する https://docs.google.com/spreadsheets/d/1LuggmSdibFBtrzRciUaNE2LchkJTSoOau0lucf2IVhg/edit#gid=0
        LEFT JOIN
            (
                SELECT *
                FROM `itandi-data.raw_bbcs_sheets.mu_exceptional_operation_list`
                WHERE subject = 'BB'
            ) AS so ON so.mu_company_master_id = eh.company_master_id  
        WHERE non_billable = false --請求対象の申込かどうか（有償＝false）
        --AND paper = false --紙申込を画面で登録できる（false=web申込だけ） → 有償従量課金としては紙申込も対象のため、絞り込み外す
        GROUP BY 1,2
    ) AS y
    LEFT JOIN `raw_mu_db.invoice_settings` AS i ON y.company_master_id = i.company_master_id
    GROUP BY 1,2,3    
