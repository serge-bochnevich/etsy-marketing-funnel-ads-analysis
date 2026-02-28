# Etsy Digital Store: Marketing Funnel & Ads Performance Analysis (2025)

# Project Background

This is a continuation of [Project 1: Profitability & Growth Strategy][project-1-link], which identified Etsy Ads as the store's largest cost center (C$1,537 — 49% of total costs). Project 1 covered the full P&L, unit economics, and growth roadmap. This project goes deeper into the marketing funnel specifically: how traffic converts through organic vs paid channels, which individual listings justify ad spend, and what rules the business should use to manage ad budget at the listing level.

**Core question:** Under what conditions does paid advertising contribute to profit, and what conversion benchmarks does the store need before scaling ad spend?

**Stakeholder:** Store Owner / Head of Marketing
## Tools & Methodology

**Stack**
- PostgreSQL
- Python (Pandas)
- Power BI (DAX, Power Query)
- Excel
- Jupyter
- DBeaver

**Workflow**
1. Raw Etsy exports (10 CSVs) — shared dataset with [Project 1][project-1-link]
2. Python cleaning & validation: currency normalization (USD→CAD via monthly Etsy rates), deduplication, manual listing_id matching for ads and organic traffic
3. Star schema in PostgreSQL (dim_listings + fact_order_items, 4 supporting tables)
4. Analytical SQL layer: 4 reporting views — funnel metrics, ads profitability, category ROAS, listing-level TACoS
5. Power BI dashboards: 3 tabs (Funnel & Traffic, Ads Profitability, Listing Decisions) with DAX measures for ROAS, CAC, TACoS, and conditional formatting by break-even thresholds

**Unit Economics Reference:** Revenue per item = C$5.60, Etsy fees = C$1.08, HST on fees = C$0.16 → **Gross Profit per item = C$4.34 (US$3.08)** — the maximum allowable CAC before an ad sale becomes a loss.

# Executive Summary

**Ads P&L:** C$1,537 spent → C$748 returned. ROAS = 0.49 (break-even = 1.0). Net loss on ads: C$789.

**Conversion gap:** Organic converts at 0.93%, ads at 0.03% — a 31× difference. Ads generated 455K impressions but only 120 orders.

**Listing efficiency:** 617 of 820 advertised listings (75%) produced zero sales from any channel. Organic traffic delivered 78% of all orders at zero acquisition cost.


**Core finding:** The problem is not which categories to advertise — it's that most listings don't convert through ads at all. Until per-listing conversion improves through A/B testing of titles, thumbnails, and SEO, scaling budget now will only scale losses.

## Data Structure

The analysis is built on 10 CSV exports from the Etsy Seller account, cleaned in Python and loaded into PostgreSQL across 3 schemas (cleaned → mapping → analytics). Two base tables (`dim_listings`, `fact_order_items`) and 4 supporting tables feed **4 reporting views** that power the Power BI dashboard.


![ERD](assets/diagrams/erd.png)

Full views schema with column-level documentation: [`docs/data_dictionary_p2.md`](docs/data_dictionary_p2.md)

Data pipeline and cleaning steps: [`notebooks/eda_cleaning.ipynb`](notebooks/eda_cleaning.ipynb)

![pipeline](assets/diagrams/pipeline.png)

SQL view definitions: [`sql/sql_README.md`](sql/sql_README.md)

## Insights

The analysis is structured around 9 analytical questions grouped into 3 areas. Each maps to a dashboard tab.

---

## Funnel & Traffic (Q1–Q2)

**Q1. What is the store's sales funnel, and how does it differ between organic and paid channels?**

The overall funnel converts 455,419 views into 556 orders at a 0.12% conversion rate. But organic and paid funnels behave very differently:

| Stage | Organic | Paid Ads |
|-------|---------|----------|
| Views | 46,659 | 408,760 |
| Visits / Clicks | 19,993 (42.8%) | 6,504 (1.6%) |
| Orders | 436 (2.2%) | 120 (1.8%) |
| **Overall CR** | **0.93%** | **0.03%** |

Organic conversion is 31x higher than paid. Ads generate massive impressions but almost no sales.


![Funnel & Traffic](assets/dashboards/2.1.png)

**Q2. How does traffic break down by channel, and what trends emerged?**

Etsy App is the dominant organic source at 64% of organic visits. Etsy Search grew steadily in H2 as new SEO-optimized listings gained traction. Direct traffic spiked in May–July (external platform links). Social media stayed under 1% — an untapped channel.

---

## Ads Profitability (Q3–Q6)

**Q3. What is the monthly ROAS trend?**

ROAS stayed below break-even (1.0) in every single month of 2025. Best months: July (0.82) and February (0.75). Worst months: May (0.08) and March (0.11). No month was profitable on ads.

**Q4. Which categories are profitable on ads, and which are not?**

Only 2 of 17 categories achieved ROAS above 1.0:

| Category | ROAS | CAC (CAD) | Ad Spend (CAD) | Ad Orders |
|----------|------|-----------|----------------|-----------|
| Cowboy Western Style | 1.24 | C$5.85 | C$23 | 4 |
| Knightcore Medieval D&D | 1.21 | C$5.35 | C$64 | 12 |

The remaining 15 categories are unprofitable. Worst offenders by wasted budget: Christian Art (C$213 spend, ROAS 0.26), Retro & Vintage (C$122, ROAS 0.34), Ocean & Coastal (C$122, ROAS 0.64), Gaming Posters (C$117, ROAS 0.49).

![Ads Profitability](assets/dashboards/2.2.png)

**Q5. How does organic revenue compare to paid?**

Organic revenue: C$2,455 (78%). Ads revenue: C$748 (22%). Ads cost more than they return — removing them would improve net profit immediately.

**Q6. What is the current CAC versus target?**

Current CAC = C$12.81 (US$9.09). Target CAC = C$4.34 (US$3.08). The store pays 3x more per ad-acquired customer than the maximum allowable cost. Only Cowboy Western (C$5.85) and Knightcore Medieval (C$5.35) are close to the target.

---

## Listing Decisions (Q7–Q9)

**Q7. Which listings have healthy TACoS, and which are burning budget?**

Of 820 listings that received ad budget, 617 (75%) had zero total sales (ads + organic combined) — wasting C$470. Among the 203 listings with at least one sale, 161 had TACoS below 50% (healthy) and 42 had TACoS above 50% (ad spend eating more than half their total revenue).

**Q8. What are the benchmarks for testing a new listing on ads?**

Based on 2025 data, the average cost to generate one ad-attributed sale is C$12.81. However, since break-even is C$4.34 per sale, the store cannot afford the average test cost. The most efficient categories (Knightcore, Cowboy Western) convert at roughly C$5.35–5.85 per sale — those are the only ones worth testing.

**Q9. What rules should determine keep/pause/drop for ad listings?**

Based on the data, proposed rules:

- **Drop from ads:** Any listing that spent ≥ C$4.34 (one break-even CAC) with zero ad orders. Additionally, listings with zero organic sales should not be on ads — no proven demand.
- **Pause and review:** Listings where TACoS exceeds 50% (ad spend eating more than half of total revenue). Currently 42 listings in this bucket.
- **Keep on ads:** Listings with at least 1 ad sale and TACoS below 50% (161 listings). Prioritize those that also sell organically — confirmed demand from both channels.

![Listing Decisions](assets/dashboards/2.3.png)

## Recommendations

**1. Cut ads at the listing level, not category level.** 75% of advertised listings had zero sales. Stop budget on non-converting listings across all categories — don't blacklist entire categories based on aggregate ROAS.

**2. Use organic sales as the entry gate.** Only test ads on listings that already sell organically (proven demand). Kill the test after C$3–4 spend (≈ 1× break-even CAC) with no ad sale.

**3. Don't over-concentrate on 2 categories.** Cowboy Western and Knightcore Medieval are above break-even but account for only 16 ad orders (13% of total). Their ROAS is partly an artifact of low spend (C$87 combined). Look for converting listings in any category.

**4. Fix conversion, not budget.** $1/day cap doesn't fix ROAS 0.49. If ROAS were 2.0, $200/day would be profitable. A/B test thumbnails, titles, and tags to close the 31× conversion gap between ads and organic.

**5. Treat every ad listing as an experiment.** Test → measure → keep/cut at the C$4.34 CAC threshold. The goal is to make ads profitable, not to eliminate them.

**6. Ads decomposition for the C$3,000/month target.** Organic path (Project 1): ~692 sales/month × C$4.34 margin. With ads, each sale costs extra — at CAC C$2.00, net margin drops to ~C$2.34/sale → need ~1,280 sales + ~C$2,560/month ad budget for ads alone to hit C$3K. Realistic plan: 
**(a)** make ads break-even via conversion fixes, 
**(b)** grow organic as the primary profit engine, 
**(c)** at C$1K+/month net profit — diversify into Shopify, Pinterest, Instagram.

## Limitations

- Etsy does not provide a single export for all listing and ad metrics — part of the data was collected manually (web scraping from seller dashboard), resulting in monthly aggregation rather than daily granularity. With an Etsy API key, this pipeline could be automated for real-time reporting
- USD to CAD conversion used monthly average rates from Etsy fee reporting, not daily spot rates
- Etsy data exports may contain platform-level inaccuracies in view counts and attribution
- Manual listing-to-category mapping based on creation date; expired listings classified as "Uncategorized"
- Minor data discrepancies are possible due to manual collection — some listings may have been missed. During cleaning and mapping, several listings were found to share identical titles but different IDs (design variations). These were flagged and handled, but represent a small statistical margin of error (documented in [`docs/mapping_log.md`](docs/mapping_log.md))
- No 2024 data available, which prevents YoY and MoM comparisons with the prior year
- Repeat customer analysis and customer segmentation were intentionally excluded — per stakeholder input, repeat purchases represent a negligible share of total orders (B2C digital downloads). B2B segment and commercial licensing are noted as a growth opportunity in Recommendations


## Dashboard
Static version (PDF): [`assets/dashboards/dashboard_marketing.pdf`](assets/dashboards/dashboard_marketing.pdf)

Source file (Power BI Desktop): [`assets/dashboards/dashboard_marketing.pbix`](assets/dashboards/dashboard_marketing.pbix)


## Related Project

The full P&L, unit economics, category performance, and growth roadmap are covered in:
**[Project 1: Etsy Profitability & Growth Strategy][project-1-link]**

---

[project-1-link]: https://github.com/serge-bochnevich/etsy-profitability-growth-strategy
