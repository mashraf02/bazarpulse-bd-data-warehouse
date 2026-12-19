-- Normalise Bangla text for matching: Unicode NFC, drop zero-width chars,
-- turn NBSP/whitespace runs into one space, trim.
CREATE OR REPLACE FUNCTION silver.norm_text(t text) RETURNS text
LANGUAGE sql IMMUTABLE AS $$
  SELECT btrim(
    regexp_replace(
      regexp_replace(normalize(t, NFC), '[\u200b-\u200d\u2060\ufeff]', '', 'g'),
      '[\s\u00a0]+', ' ', 'g'))
$$;

ALTER TABLE silver.commodity_map ADD COLUMN IF NOT EXISTS item_norm text;
UPDATE silver.commodity_map SET item_norm = silver.norm_text(item_raw);
CREATE UNIQUE INDEX IF NOT EXISTS ux_commodity_map_item_norm ON silver.commodity_map (item_norm);
