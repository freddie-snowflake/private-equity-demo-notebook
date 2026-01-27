/*
=============================================================================
VIGNETTE 2.5: DYNAMIC TABLES
"The Zero-Orchestration Data Pipeline"
=============================================================================
Duration: 8-10 minutes
Target Audience: Simon (Operations)
Value Wedge: Medium-High - Addresses pipeline maintenance burden

KEY POINT: Dynamic Tables unify STRUCTURED (CSVs) + UNSTRUCTURED (PDFs) data
=============================================================================
*/

USE ROLE TOWER_PEAKS_DEMO_ROLE;
USE WAREHOUSE TOWER_PEAKS_WH;
USE SCHEMA TOWER_PEAKS_DEMO.ANALYTICS;

-- ============================================================================
-- TELL #1 - Transition from V2 (1 min)
-- ============================================================================
/*
"We've ingested deal sheets AND extracted insights from PDFs. Now, how do we 
unify these two data sources into BI-ready analytics?

The old way: Write Python ETL, schedule Airflow, manage joins manually, 
fix failed jobs at 2am.

The Snowflake way: Declare your transformation. Walk away."
*/

-- ============================================================================
-- SHOW - Live Demonstration (6-8 min)
-- ============================================================================

-- DEMO STEP 1: Show the Dynamic Tables exist
/*
TALKING POINT: "These are Dynamic Tables - declarative SQL transformations
that Snowflake keeps automatically up-to-date. No Airflow DAG. No cron job.

Notice we have FOUR Dynamic Tables now - including DT_FUND_OVERVIEW which 
combines the deal sheet data with the AI-extracted PDF data."
*/

SHOW DYNAMIC TABLES IN SCHEMA TOWER_PEAKS_DEMO.ANALYTICS;

-- DEMO STEP 2: Show the refresh configuration
/*
TALKING POINT: "See scheduling_state = ACTIVE? That means Snowflake is
automatically monitoring the upstream data and refreshing when needed."
*/

SELECT 
    name,
    target_lag_type,
    ROUND(target_lag_sec / 60, 0) || ' minutes' AS target_freshness,
    scheduling_state,
    last_completed_refresh_state AS last_refresh_status
FROM TABLE(TOWER_PEAKS_DEMO.INFORMATION_SCHEMA.DYNAMIC_TABLES())
WHERE database_name = 'TOWER_PEAKS_DEMO'
  AND schema_name = 'ANALYTICS';

-- DEMO STEP 3: Show the portfolio KPIs (BI-ready output)
/*
TALKING POINT: "This is what your Power BI or Tableau connects to.
Clean, aggregated, ready for visualization."
*/

SELECT 
    total_investments,
    active_investments,
    total_committed_capital_mm AS committed_mm,
    total_value_mm AS value_mm,
    portfolio_tvpi,
    portfolio_dpi,
    avg_irr_pct,
    esg_alignment_pct,
    last_refresh_ts
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS;

-- ============================================================================
-- THE UNIFIED VIEW (KEY MOMENT - Structured + Unstructured)
-- ============================================================================

-- DEMO STEP 4: Show the Fund Overview - COMBINING both data sources
/*
TALKING POINT: "Here's where it gets powerful. This Dynamic Table JOINS 
the structured deal data from your CSVs with the AI-extracted data from PDFs.

One unified view: deal metrics, SFDR classification, carbon footprint - 
all automatically kept in sync."
*/

SELECT 
    total_investments,
    active_investments,
    deal_committed_mm AS committed_capital_mm,
    deal_avg_irr AS avg_irr_from_deals,
    reported_irr AS irr_from_fund_report,
    irr_variance,
    sfdr_article,
    carbon_footprint_per_eur_m,
    taxonomy_aligned_pct,
    source_document
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_FUND_OVERVIEW;

/*
TALKING POINT: "See that IRR variance? We're comparing what's in the deal 
sheets against what's reported in the fund document. Instant reconciliation.
No manual cross-checking."
*/

-- DEMO STEP 5: Show sector breakdown (drill-down capability)
/*
TALKING POINT: "And here's the sector breakdown for your investment committee.
Which sectors are performing? Where's the concentration risk?"
*/

SELECT 
    sector,
    investment_count,
    committed_capital_mm,
    avg_irr_pct,
    sector_tvpi,
    pct_of_portfolio || '%' AS portfolio_allocation
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_SECTOR_BREAKDOWN
ORDER BY committed_capital_mm DESC;

-- ============================================================================
-- THE CASCADE EFFECT
-- ============================================================================

-- DEMO STEP 6: THE CASCADE EFFECT
/*
TALKING POINT: "Remember when we updated Nordic Wind's IRR from 18.5% to 24.7%?
Let's see if the downstream tables picked it up automatically."
*/

-- Check deal-level (deduplicated)
SELECT deal_name, irr_pct, last_updated, _loaded_at 
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS
WHERE deal_name = 'Nordic Wind Holdings';

-- Check portfolio-level impact
SELECT 
    avg_irr_pct AS portfolio_avg_irr,
    best_irr,
    last_refresh_ts AS data_as_of
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS;

-- Force manual refresh if needed for demo timing
-- ALTER DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_FUND_OVERVIEW REFRESH;

-- ============================================================================
-- REFRESH HISTORY (AUDIT TRAIL)
-- ============================================================================

-- DEMO STEP 7: Show refresh history
/*
TALKING POINT: "And for governance, we have full refresh history.
When did the data update? How long did it take? All tracked."
*/

SELECT 
    name,
    state,
    refresh_action,
    DATEDIFF('second', refresh_start_time, refresh_end_time) AS duration_seconds,
    refresh_start_time
FROM TABLE(INFORMATION_SCHEMA.DYNAMIC_TABLE_REFRESH_HISTORY(
    NAME_PREFIX => 'TOWER_PEAKS_DEMO.ANALYTICS'
))
ORDER BY refresh_start_time DESC
LIMIT 10;

-- ============================================================================
-- TELL #2 - Reinforce Value (1 min)
-- ============================================================================
/*
"Zero orchestration. Structured CSVs + Unstructured PDFs, unified in one 
analytics layer. Declare your transformation in SQL, Snowflake handles 
the refresh. No Airflow, no dbt scheduler, no 2am pages."

AUDIENCE ENGAGEMENT:
"Simon, you mentioned spending nights and weekends fixing broken pipelines.
With Dynamic Tables, the transformation just... works. How does that feel?"
*/

-- ============================================================================
-- TRANSITION TO V3 (Governance)
-- ============================================================================
/*
"Now here's the best part - these Dynamic Tables show up in the lineage graph.
Let's trace the full data flow from raw Excel AND PDFs to BI-ready metrics."
*/
