-- View: itandi-data.wh_hubspot.deals_full

SELECT
  deals.*,
  additional.properties AS additional_properties
FROM `itandi-data.raw_hubspot.deals` AS deals
LEFT JOIN `itandi-data.raw_hubspot.deal_additional_properties` AS additional USING(id);
