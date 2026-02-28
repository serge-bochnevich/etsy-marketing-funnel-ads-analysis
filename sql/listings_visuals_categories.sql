
/* Enrich dim_listings with derived attributes: batch (old/new) and visuals (thumbnail style).
   Source: cleaned_listings_active, cleaned_listings_expired, mapping.listings_visuals
   Output: Updated analytics.dim_listings with batch and visuals columns 
*/


--creating dim_listings table active+expried 

CREATE TABLE analytics.dim_listings AS
SELECT   
    listing_name,
    total_views,
    item_price,
    qty,
    creation_date,
    expiry_date,
    sku,
    sub_category,
    listing_id,
    tags,
    'active' AS listing_status
FROM cleaned.cleaned_listings_active
UNION ALL
SELECT
    listing_name,
    NULL,
    NULL,
    NULL,
    NULL,
    date_expired AS expiry_date,
    NULL,
    NULL,
    listing_id,
    NULL,
    'expired'   AS listing_status
FROM cleaned.cleaned_listings_expired;

ALTER TABLE analytics.dim_listings
ADD CONSTRAINT pk_dim_listings PRIMARY KEY (listing_id);


-- Adding categories
ALTER TABLE analytics.dim_listings
ADD COLUMN IF NOT EXISTS batch VARCHAR;
ALTER TABLE analytics.dim_listings
ADD COLUMN IF NOT EXISTS visuals VARCHAR;



--batch category: after may 2025 - 'new', all previous 'old'
UPDATE analytics.dim_listings
SET batch = 
	CASE WHEN creation_date >= DATE '2025-05-01' THEN 'new'
    ELSE 'old'
	END;


--UPDATE visual styles category matching date of creation with listings_visuals
UPDATE analytics.dim_listings dl
SET visuals = v."visual style thumbnail"
FROM mapping.listings_visuals v
WHERE dl.creation_date = v."Date";


-- expired listings set category instead of NULL 
UPDATE analytics.dim_listings
SET visuals = 'old low quality'
WHERE visuals IS NULL;



