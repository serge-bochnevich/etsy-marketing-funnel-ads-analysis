/* Build analytics.fact_order_items from cleaned.cleaned_order_items
   Goal:
   - keep ALL original columns
   - add corrected, non-zero per-row values for revenue/discount based on order-level totals
   Method:
   - compute order-level totals per order_id
   - split them evenly across the number of sold listings in the order
   - store results in new columns (do NOT overwrite originals)
*/

DROP TABLE IF EXISTS analytics.fact_order_items;

CREATE TABLE analytics.fact_order_items AS
WITH order_totals AS (
    SELECT
        order_id,
        SUM(COALESCE(item_total, 0))  AS order_item_total,      -- order gross before discount
        SUM(COALESCE(final_price, 0)) AS order_discount_total,  -- order discount total (your "final_price")
        COUNT(DISTINCT listing_id)    AS items_in_order         -- number of listings in the order
    FROM oi
    GROUP BY order_id
)
SELECT
    oi.*,
    /* Corrected per-row values (even split across listings in the order) */
    (ot.order_item_total     / NULLIF(ot.items_in_order, 0)) AS item_total_corrected,
    (ot.order_discount_total / NULLIF(ot.items_in_order, 0)) AS discount_corrected,
    (ot.order_item_total - ot.order_discount_total) / NULLIF(ot.items_in_order, 0) AS net_revenue_corrected
FROM cleaned.cleaned_order_items oi
JOIN order_totals ot
  ON ot.order_id = oi.order_id;
