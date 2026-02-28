
/* Listing ID matching pipeline for traffic data.
   Problem: Etsy traffic reports use listing names, order data uses listing IDs.
   Solution: Build master listing library, flag ambiguous names, join on unique matches only.
   Output: dim_listings, traffic_ads_enriched (353 unmatched), traffic_organic_enriched (607 unmatched) 
*/


-- creating a listing library PK - listing_id
CREATE TABLE analytics.dim_listings AS
SELECT
    listing_id,
    listing_name,
    'active' AS listing_status
FROM cleaned.cleaned_listings_active
UNION ALL
SELECT
    listing_id,
    listing_name,
    'expired'   AS listing_status
FROM cleaned.cleaned_listings_expired;

-- Enforce uniqueness: one row per listing across active + expired
ALTER TABLE analytics.dim_listings
ADD CONSTRAINT pk_dim_listing PRIMARY KEY (listing_id);


-- Flag listings where the same name maps to multiple IDs (design variations)
-- These cannot be reliably joined to traffic data by name alone
ALTER TABLE analytics.dim_listings
ADD COLUMN IF NOT EXISTS match_status VARCHAR;


UPDATE analytics.dim_listings d
SET match_status = x.match_status
FROM (
    SELECT
        listing_name,
        CASE
            WHEN COUNT(DISTINCT listing_id) = 1 THEN 'unique'
            WHEN COUNT(DISTINCT listing_id) > 1 THEN 'ambiguous'
        END AS match_status
    FROM analytics.dim_listings
    GROUP BY listing_name
) x
WHERE d.listing_name = x.listing_name;



--Join cleaned_traffic_ads + dim_listings 
CREATE TABLE analytics.traffic_ads_enriched AS
SELECT
    ta.*,
    CASE
        WHEN d.match_status = 'unique' THEN d.listing_id
        ELSE -1
    END AS listing_id,
    d.listing_status,
    COALESCE(d.match_status, 'unmatched') AS match_status
FROM cleaned.cleaned_traffic_ads ta
LEFT JOIN analytics.dim_listings d
    ON ta.listing_name = d.listing_name
   AND d.match_status = 'unique';


-- organic traffic join tables 
CREATE TABLE analytics.traffic_organic_enriched AS
SELECT
    to2.*,
    CASE
        WHEN d.match_status = 'unique' THEN d.listing_id
        ELSE -1
    END AS listing_id,
    d.listing_status,
    COALESCE(d.match_status, 'unmatched') AS match_status
FROM cleaned.cleaned_traffic_organic to2
LEFT JOIN analytics.dim_listings d
    ON to2.listing_name = d.listing_name
   AND d.match_status = 'unique';


