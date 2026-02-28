
/* Marketing funnel and ads profitability views for Power BI dashboard.
   Source: traffic_stats, traffic_ads, traffic_organic, fact_order_items, dim_listings
   Output: 4 views (v_funnel_monthly, v_ads_profitability_monthly, v_ads_by_category, v_listing_ads_performance) 
*/

-- monthly funnel view
CREATE OR REPLACE VIEW v_funnel_monthly AS
SELECT
	ts.month::date 					AS month_date,
	ts.total_views,
	ts.total_visits,
	ts.etsy_app,
	ts.etsy_search,
	ts.etsy_marketing_seo,
	ts.direct_traffic,
	ts.social_media,
	ts.etsy_ads 					AS ads_visits,
	(ts.total_visits - ts.etsy_ads) AS organic_visits,
	COALESCE(o.total_orders, 0)   AS total_orders,
    COALESCE(ads.ads_orders, 0)     AS ads_orders,
    COALESCE(o.total_orders, 0)- COALESCE(ads.ads_orders, 0) AS organic_orders
FROM traffic_stats ts
LEFT JOIN (SELECT DATE_TRUNC('month', sale_date::date) AS month_date,
				  SUM(quantity)   AS total_orders
		   FROM fact_order_items
		   GROUP BY 1
) o
ON ts.month::date = o.month_date
LEFT JOIN (SELECT month::date AS month_date, SUM(orders) AS ads_orders
		   FROM traffic_ads
		   GROUP BY 1
) ads 
ON ts.month::date = ads.month_date;



-- ads ROAS and revenue comparison MoM
CREATE OR REPLACE VIEW v_ads_profitability_monthly AS
SELECT 
	ads.month_date,
    ads.ads_spend_cad,
    ads.ads_revenue_cad,
    ads.ads_orders,
    CASE WHEN ads.ads_spend_cad > 0
         THEN ROUND(ads.ads_revenue_cad / ads.ads_spend_cad, 2)
         ELSE 0 END                           AS ads_roas,
    COALESCE(org.organic_revenue_cad, 0)         AS organic_revenue_cad,
    COALESCE(org.organic_orders, 0)              AS organic_orders,
    COALESCE(org.organic_revenue_cad, 0) + ads.ads_revenue_cad AS total_revenue_cad
FROM (
	SELECT 
		month::date 		AS month_date,
		SUM(cad_spend) 		AS ads_spend_cad,
		SUM(cad_revenue) 	AS ads_revenue_cad,
		SUM(orders)     	AS ads_orders
	FROM traffic_ads
	GROUP BY 1
	ORDER BY 1
) ads
LEFT JOIN (
	SELECT 
		MONTH::date 		AS month_date,
		SUM(cad_revenue) 	AS organic_revenue_cad,
        SUM(orders)      	AS organic_orders
    FROM traffic_organic 
    GROUP BY 1
    ORDER BY 1 
) org 
ON ads.month_date = org.month_date;



-- ROAS and CAC by Sub_Category
-- Target CAC = C$4.34 (gross profit per item, break-even threshold)

CREATE OR REPLACE VIEW v_ads_by_category AS
SELECT
    COALESCE(NULLIF(TRIM(dl.sub_category), ''), 'Unknown')::varchar AS sub_category,
    SUM(ads.cad_spend)                    AS ads_spend_cad,
    SUM(ads.cad_revenue)                  AS ads_revenue_cad,
    SUM(ads.orders)                       AS ads_orders,
    CASE WHEN SUM(ads.cad_spend) > 0
         THEN ROUND(SUM(ads.cad_revenue) / SUM(ads.cad_spend), 2)
         ELSE 0 END                       AS ads_roas,
    CASE WHEN SUM(ads.orders) > 0
         THEN ROUND(SUM(ads.cad_spend) / SUM(ads.orders), 2)
         ELSE 0 END                    	  AS cac_cad
FROM traffic_ads ads
LEFT JOIN dim_listings dl 
ON ads.listing_id = dl.listing_id
GROUP BY 1
ORDER BY 2 DESC;


--listings level performance 
CREATE OR REPLACE VIEW v_listing_ads_performance AS
SELECT
    dl.listing_id,
    dl.listing_name,
    dl.sub_category,
    dl.batch,
    dl.item_price,
    dl.creation_date,
    dl.listing_status,
    COALESCE(a.ads_views, 0)              AS ads_views,
    COALESCE(a.ads_clicks, 0)             AS ads_clicks,
    COALESCE(a.ads_orders, 0)             AS ads_orders,
    COALESCE(a.ads_spend_cad, 0)          AS ads_spend_cad,
    COALESCE(a.ads_revenue_cad, 0)        AS ads_revenue_cad,
    COALESCE(o.organic_orders, 0)         AS organic_orders,
    COALESCE(o.organic_revenue_cad, 0)    AS organic_revenue_cad,
    COALESCE(a.ads_revenue_cad, 0) + COALESCE(o.organic_revenue_cad,0) AS total_revenue_cad,
    COALESCE(a.ads_orders, 0) + COALESCE(o.organic_orders, 0)    	   AS total_orders,
    CASE WHEN (COALESCE(a.ads_revenue_cad,0) + COALESCE(o.organic_revenue_cad,0)) > 0
      THEN ROUND( 
      			COALESCE(a.ads_spend_cad, 0) / (COALESCE(a.ads_revenue_cad, 0)
              + COALESCE(o.organic_revenue_cad, 0)) * 100, 1)
      ELSE NULL
    END  AS TACos_pct,
    CASE WHEN COALESCE(a.ads_spend_cad,0) > 0
         	  AND (COALESCE(a.ads_orders,0) + COALESCE(o.organic_orders,0)) = 0
         THEN 1 
         ELSE 0 END AS zero_sales_flag
FROM dim_listings dl
LEFT JOIN (
    SELECT listing_id,
           SUM(views)       AS ads_views,
           SUM(clicks)      AS ads_clicks,
           SUM(orders)      AS ads_orders,
           SUM(cad_spend)   AS ads_spend_cad,
           SUM(cad_revenue) AS ads_revenue_cad
    FROM traffic_ads WHERE listing_id != -1
    GROUP BY 1
) a 
ON dl.listing_id = a.listing_id
LEFT JOIN (
    SELECT listing_id,
           SUM(orders)      AS organic_orders,
           SUM(cad_revenue) AS organic_revenue_cad
    FROM traffic_organic WHERE listing_id != -1
    GROUP BY 1
) o 
ON dl.listing_id = o.listing_id
WHERE COALESCE(a.ads_spend_cad, 0) > 0;

