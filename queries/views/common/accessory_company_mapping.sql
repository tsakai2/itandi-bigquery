-- View: itandi-data.common.accessory_company_mapping
--
-- 【概要】
--   付帯会社 ID と名称のマッピングテーブル。
--   送客数集計などで使用。

CREATE OR REPLACE VIEW `itandi-data.common.accessory_company_mapping` AS
SELECT * FROM UNNEST([
  -- accessory_company (付帯連携)
  STRUCT(301 AS id, 'スマサポ' AS name, 'accessory' AS type),
  STRUCT(302, 'ラストワンマイル', 'accessory'),
  STRUCT(303, 'ライフアップ', 'accessory'),
  STRUCT(304, 'デュアルHD', 'accessory'),
  STRUCT(305, 'デュアルHD', 'accessory'),
  STRUCT(306, 'ソフトバンク', 'accessory'),
  STRUCT(307, 'ソフトバンク', 'accessory'),
  STRUCT(308, 'ソフトバンク', 'accessory'),
  STRUCT(310, 'デュアルHD', 'accessory'),
  STRUCT(311, 'デュアルHD', 'accessory'),
  STRUCT(312, 'ソニー損保', 'accessory'),

  -- partner_accessory_company (パートナー付帯)
  STRUCT(141, 'リベロ引越し', 'partner'),
  STRUCT(142, '東京ガス', 'partner'),
  STRUCT(143, 'JCOM', 'partner'),
  STRUCT(149, 'OSD', 'partner'),
  STRUCT(152, '東京ガス', 'partner'),
  STRUCT(28, 'JBR', 'partner'),
  STRUCT(131, 'ファイテック', 'partner')
]);
