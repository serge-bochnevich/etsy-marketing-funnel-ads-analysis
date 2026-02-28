# Mapping & Enrichment Log


## 1. Listing ID Matching

**Problem:** Etsy traffic reports (ads + organic) contain listing names but no listing IDs. Order and listing tables use listing IDs. To join traffic data with sales data, listings need to be matched by name.

**Solution:**
- Combined active (1,026) and expired (402) listings into `dim_listings` (1,428 rows, PK: `listing_id`)
- Flagged each listing name as `unique` (one name → one ID) or `ambiguous` (same name → multiple IDs)
- Joined traffic tables to `dim_listings` on listing name, keeping only unique matches
- Ambiguous and unmatched rows get `listing_id = -1` — data is preserved, not dropped

**Result:**
- `traffic_ads_enriched`: 353 rows unmatched (listing was deleted or name changed)
- `traffic_organic_enriched`: 607 rows unmatched

**SQL file:** [`sql/listings_visuals_categories.sql`](../sql/listings_visuals_categories.sql)

---

## 2. Batch Classification (Old vs New Design)

**Problem:** The store went through a full visual redesign in May 2025. Listings before and after this date have different quality, pricing, and sales patterns. Etsy does not provide a "batch" or "generation" field.

**Logic:**
- `creation_date >= 2025-05-01` → batch = **new**
- `creation_date < 2025-05-01` or NULL → batch = **old**

**Impact on analysis:** Allows tracking revenue contribution of new vs old designs over time. New designs generated 54% of annual revenue in 7 months.

---

## 3. Visual Style Classification

**Problem:** The store used different listing thumbnail styles over time (different mockup templates, backgrounds, framing). Etsy has no metadata for visual style. Comparing performance by style requires a manual mapping.

**Solution:** Created a reference table `listings_visuals` (29 rows) that maps creation date ranges to visual styles. Each listing inherits the style active on its creation date.

**Visual styles identified:**

| Style | Period | Batch |
|-------|--------|-------|
| Black frame and vase | Mar–Sep 2024 | old |
| Black frame, gray wall, gothic room | Oct 2024 – Apr 2025 | old |
| Random low quality | Dec 2024 | old |
| Coloring pages | Dec 2024 | old |
| Christian | Apr 2025 | old |
| Light with shadows #1 | May–Jun 2025 | new |
| Black no shadows #2 | Jun 2025 | new |
| Beige no shadows #3 | Oct 2025 | new |

Expired listings with no creation date → assigned "old low quality" as default.

**SQL file:** [`sql/listings_visuals_categories.sql`](../sql/listings_visuals_categories.sql)

---

## 4. Sub-Category Assignment

**Problem:** Active listings have a `sub_category` field from the Etsy export. Expired listings do not — their metadata is lost after expiration.

**Solution:**
- Active listings: `sub_category` taken directly from the Etsy export (17 categories)
- Expired listings: assigned "Uncategorized" (402 listings)
- Any listing without a match: COALESCE to "Uncategorized"

**Note:** This means category-level revenue analysis covers only active listings that made sales. Expired listings contribute to catalog size counts but not to category revenue breakdowns.

---

## 5. Revenue Correction (Per-Item Allocation)

**Problem:** Etsy's order items export stores order-level totals on every row. In a 3-item order, each row shows the full order total — not the individual item's share. Summing raw `item_total` would triple-count revenue.

**Solution:** Built `fact_order_items` with corrected columns:
- Calculated order-level totals per `order_id`
- Divided evenly by the number of distinct listings in the order
- Stored as `item_total_corrected`, `discount_corrected`, `net_revenue_corrected`

**SQL file:** [`sql/fact_order_items.sql`](../sql/fact_order_items.sql)
