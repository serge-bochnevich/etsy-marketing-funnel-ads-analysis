# Data Dictionary

Etsy Marketing Funnel & Ads Performance Analysis (2025)

This document describes the 4 SQL reporting views that feed the Power BI dashboard. All views are built in PostgreSQL from cleaned source data through an analytics pipeline documented in [`sql/`](../sql/).

**Source:** 10 CSV exports from Etsy Seller account (Jan–Dec 2025), cleaned in Python, loaded into PostgreSQL.
**Currency:** CAD unless noted otherwise. ROAS is dimensionless (same in any currency).

---

## dim_listings

Master listing catalog combining active and expired listings with enriched attributes.

**Grain:** 1 row = 1 listing
**Rows:** 1,428
**Built from:** `cleaned_listings_active` (1,026), `cleaned_listings_expired` (402), `listings_visuals` (visual style reference)
**Used in:** Power BI data model as dimension table (slicer source for sub_category, batch, listing_status)

| Column | Type | Description |
|--------|------|-------------|
| listing_name | str | Full Etsy listing title |
| total_views | float | All-time views (NULL for expired listings) |
| item_price | float | Listed price per item (CAD). NULL for expired |
| qty | float | Stock quantity. NULL for expired |
| creation_date | date | Listing creation date. NULL for pre-2025 expired listings |
| expiry_date | date | Listing expiration date |
| sku | str | SKU code (NULL for most listings) |
| sub_category | str | Product sub-category (e.g. "Gaming Posters"). NULL for expired |
| listing_id | int | Unique Etsy listing identifier (PK) |
| tags | str | Comma-separated SEO tags. NULL for expired |
| listing_status | str | "active" or "expired" |
| visuals | str | Visual style of thumbnail (e.g. "light with shadows #1"). Derived from creation date mapping |
| batch | str | "new" (created after May 2025) or "old". Derived from creation_date |

---

## traffic_ads

Monthly per-listing Etsy Ads performance with listing_id match. Enriched version of raw Etsy Ads export.

**Grain:** 1 row = 1 listing × 1 month
**Rows:** 5,131
**Built from:** `cleaned_traffic_ads` + `dim_listings` (joined by listing_name)
**Used in:** Power BI for drill-down and tooltip details

| Column | Type | Description |
|--------|------|-------------|
| month | date | Month of ad activity |
| listing_name | str | Full Etsy listing title |
| views | int | Ad impressions for this listing in this month |
| clicks | int | Ad clicks |
| click_rate | float | CTR = clicks / views |
| orders | int | Orders attributed to ads |
| usd_revenue | float | Ads-attributed revenue (USD, native Etsy currency) |
| usd_spend | float | Ad spend (USD, native Etsy currency) |
| roas | float | Listing-month ROAS = usd_revenue / usd_spend |
| cad_revenue | float | Ads-attributed revenue converted to CAD |
| cad_spend | float | Ad spend converted to CAD |
| listing_id | int | Matched listing ID from dim_listings. -1 if unmatched/ambiguous |
| listing_status | str | "active" or "expired". NULL if unmatched |
| match_status | str | "unique", "ambiguous", or "unmatched" |

---

## v_funnel_monthly

Monthly sales funnel with traffic channel breakdown. Supports the channel toggle (All / Organic / Ads) in Power BI.

**Grain:** 1 row = 1 calendar month
**Rows:** 12
**Source tables:** `cleaned_traffic_stats`, `fact_order_items`, `traffic_ads_enriched`
**Dashboard tab:** Tab 1 — Funnel & Traffic (Q1, Q2)

| Column | Type | Description |
|--------|------|-------------|
| month_date | date | First day of month (e.g. 2025-01-01) |
| total_views | int | Total listing views across all channels |
| total_visits | int | Total visits (clicks through to listing page) |
| etsy_app | int | Visits from Etsy mobile app |
| etsy_search | int | Visits from Etsy internal search |
| etsy_marketing_seo | int | Visits from Etsy's own marketing and SEO |
| direct_traffic | int | Visits from direct links / external sources |
| social_media | int | Visits from social media platforms |
| ads_visits | int | Visits from Etsy Ads (paid clicks) |
| organic_visits | int | Calculated: total_visits minus ads_visits |
| total_orders | int | Total units sold (all channels) |
| ads_orders | int | Orders attributed to Etsy Ads |
| organic_orders | int | Calculated: total_orders minus ads_orders |

**Note:** Organic visits and organic orders are derived (not directly reported by Etsy). See [`docs/mapping_log.md`](mapping_log.md) for methodology.

---

## v_ads_profitability_monthly

Monthly ads spend, revenue, and ROAS with organic comparison.

**Grain:** 1 row = 1 calendar month
**Rows:** 12
**Source tables:** `traffic_ads_enriched`, `traffic_organic_enriched`
**Dashboard tab:** Tab 2 — Ads Profitability (Q3, Q5)

| Column | Type | Description |
|--------|------|-------------|
| month_date | date | First day of month |
| ads_spend_cad | float | Total Etsy Ads spend (CAD) |
| ads_revenue_cad | float | Revenue attributed to Etsy Ads (CAD) |
| ads_orders | int | Orders attributed to Etsy Ads |
| ads_roas | float | Ads ROAS = ads_revenue_cad / ads_spend_cad. Break-even = 1.0 |
| organic_revenue_cad | float | Revenue from organic (non-paid) traffic (CAD) |
| organic_orders | int | Orders from organic traffic |
| total_revenue_cad | float | ads_revenue_cad + organic_revenue_cad |

---

## v_ads_by_category

Ads ROAS and CAC aggregated by product sub-category (annual).

**Grain:** 1 row = 1 sub-category
**Rows:** 17
**Source tables:** `traffic_ads_enriched`, `dim_listings`
**Dashboard tab:** Tab 2 — Ads Profitability (Q4, Q6)

| Column | Type | Description |
|--------|------|-------------|
| sub_category | str | Product sub-category (e.g. "Gaming Posters"). "Unknown" if listing not matched |
| ads_spend_cad | float | Total ads spend for this category (CAD) |
| ads_revenue_cad | float | Total ads-attributed revenue for this category (CAD) |
| ads_orders | int | Total ads-attributed orders |
| ads_roas | float | Category ROAS = ads_revenue_cad / ads_spend_cad |
| cac_cad | float | Customer Acquisition Cost = ads_spend_cad / ads_orders (CAD). Target: C$4.34 |

---

## v_listing_ads_performance

Per-listing ads and organic metrics for keep/pause/drop decisions. Only listings with ad spend > 0 are included.

**Grain:** 1 row = 1 listing (all-time, no month dimension)
**Rows:** 820
**Source tables:** `dim_listings`, `traffic_ads_enriched`, `traffic_organic_enriched`
**Dashboard tab:** Tab 3 — Listing Decisions & Insights (Q7, Q8, Q9)

| Column | Type | Description |
|--------|------|-------------|
| listing_id | int | Unique Etsy listing identifier |
| listing_name | str | Full Etsy listing title |
| sub_category | str | Product sub-category |
| batch | str | "new" (created after May 2025) or "old" |
| item_price | float | Listed price per item (CAD) |
| creation_date | date | Listing creation date |
| listing_status | str | "active" or "expired" |
| ads_views | int | Total ad impressions (all-time) |
| ads_clicks | int | Total ad clicks (all-time) |
| ads_orders | int | Orders attributed to ads |
| ads_spend_cad | float | Total ads spend (CAD) |
| ads_revenue_cad | float | Revenue attributed to ads (CAD) |
| organic_orders | int | Orders from organic traffic |
| organic_revenue_cad | float | Revenue from organic traffic (CAD) |
| total_revenue_cad | float | ads_revenue_cad + organic_revenue_cad |
| total_orders | int | ads_orders + organic_orders |
| tacos_pct | float | TACoS = (ads_spend_cad / total_revenue_cad) × 100. NULL if total_revenue = 0 |
| zero_sales_flag | int | 1 = listing has ad spend but zero total orders (ads + organic). 0 = has sales |

**Note:** TACoS uses total revenue (ads + organic) in denominator, not just ads revenue. This measures how much of a listing's entire revenue is consumed by advertising.
