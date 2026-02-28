# SQL — Etsy Marketing Funnel & Ads Performance Analysis

PostgreSQL scripts that build the analytics layer from cleaned data. Files 1–3 are shared with [Project 1][project-1-link] (same data pipeline). File 4 creates the views specific to this project. Run in order listed below.

## Files

### 1. `fact_order_items.sql`
Builds the central fact table from `cleaned_order_items`. Etsy's raw export stores revenue at order level, not item level — multi-item orders show full totals on every row. This script splits order totals evenly across listings to produce corrected per-item values.

**Source:** `cleaned.cleaned_order_items` (556 rows)
**Output:** `analytics.fact_order_items` — adds 3 columns: `item_total_corrected`, `discount_corrected`, `net_revenue_corrected`
**Key techniques:** CTE, NULLIF, COALESCE, aggregate + JOIN back to row level

### 2. `listings_id_matching.sql`
Builds the master listing library and matches traffic data to listing IDs. Etsy traffic reports contain listing names but no IDs. This script creates `dim_listings` from active + expired listings, flags ambiguous names (same name → multiple IDs), then joins both traffic tables using only unique matches.

**Source:** `cleaned.cleaned_listings_active`, `cleaned.cleaned_listings_expired`, `cleaned.cleaned_traffic_ads`, `cleaned.cleaned_traffic_organic`
**Output:** `analytics.dim_listings` (1,428 rows, PK: `listing_id`), `mapping.traffic_ads_enriched` (5,131 rows, 353 unmatched), `mapping.traffic_organic_enriched` (7,953 rows, 607 unmatched)
**Key techniques:** UNION ALL, CASE, self-aggregation for ambiguity detection, LEFT JOIN with match filtering

### 3. `listings_visuals_categories.sql`
Enriches `dim_listings` with two derived attributes not present in Etsy's raw data:

- **batch** — `new` (created after May 2025 redesign) vs `old`
- **visuals** — visual style category matched by creation date from a manual reference table

**Source:** `analytics.dim_listings`, `mapping.listings_visuals`
**Output:** Updated `analytics.dim_listings` with `batch` and `visuals` columns
**Key techniques:** ALTER/UPDATE, CASE, JOIN on date for category assignment

### 4. `project_2_views_creation.sql`
Creates 4 reporting views that feed the Power BI dashboard. All views use the enriched traffic tables and analytics layer built in files 1–3.

| View | Grain | What it answers |
|------|-------|-----------------|
| `v_funnel_monthly` | 1 row = 1 month | What is the sales funnel by channel? (Q1, Q2) |
| `v_ads_profitability_monthly` | 1 row = 1 month | What is the monthly ROAS and how does organic compare to paid? (Q3, Q5) |
| `v_ads_by_category` | 1 row = 1 sub-category | Which categories are profitable on ads? What is the CAC? (Q4, Q6) |
| `v_listing_ads_performance` | 1 row = 1 listing | What is each listing's TACoS? Which should be kept/paused/dropped? (Q7, Q8, Q9) |

**Sources:** `mapping.traffic_ads_enriched`, `mapping.traffic_organic_enriched`, `cleaned.cleaned_traffic_stats`, `analytics.fact_order_items`, `analytics.dim_listings`
**Key techniques:** CTEs, CASE, COALESCE, NULLIF, ROUND, DATE_TRUNC, multi-table JOINs, subquery aggregation, CREATE VIEW

---

[project-1-link]: https://github.com/YOUR_USERNAME/etsy-profitability-growth-strategy
