SELECT 'min_greater_than_max' AS check_name, count(*) AS failures
FROM silver.dam_prices WHERE price_min > price_max
UNION ALL
SELECT 'non_positive_price', count(*) FROM silver.dam_prices WHERE price_min <= 0 OR price_max <= 0
UNION ALL
SELECT 'wholesale_above_retail', count(*)
FROM silver.dam_prices w
JOIN silver.dam_prices r
  ON r.report_date = w.report_date AND r.commodity_key = w.commodity_key
 AND r.price_type = 'retail' AND w.price_type = 'wholesale'
WHERE w.price_mid > r.price_mid
UNION ALL
SELECT 'direction_sign_mismatch', count(*) FROM silver.dam_prices
WHERE (direction = 'up' AND change_pct < 0) OR (direction = 'down' AND change_pct > 0)
UNION ALL
SELECT 'bronze_items_not_in_silver', count(*) FROM (
    SELECT DISTINCT raw_record->>'report_date' AS rd, raw_record->>'price_type' AS pt,
                    silver.norm_text(raw_record->>'item_raw') AS n
    FROM bronze.dam_prices_raw) b
LEFT JOIN (SELECT report_date::text AS rd, price_type AS pt, item_norm AS n
           FROM silver.dam_prices s JOIN silver.commodity_map m USING (commodity_key)) s
  USING (rd, pt, n)
WHERE s.n IS NULL;
