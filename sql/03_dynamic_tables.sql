/*
=============================================================================
TOWER PEAKS DEMO - DYNAMIC TABLES ADDITION
=============================================================================
This script adds Dynamic Tables to create a BI-ready transformation layer.

Insert as "Vignette 2.5" between AI_EXTRACT (V2) and Governance (V3).

Key demo points:
- No orchestration needed (no Airflow, no dbt scheduler)
- Declarative SQL - just write SELECT
- Automatic refresh when upstream data changes
- Perfect lineage in Horizon governance view

Run AFTER: 01_snowflake_setup.sql
Run BEFORE: V3 Governance demo
=============================================================================
*/

-- ============================================================================
-- SETUP: Add to 01_snowflake_setup.sql
-- ============================================================================

USE ROLE TOWER_PEAKS_DEMO_ROLE;
USE WAREHOUSE TOWER_PEAKS_WH;
USE DATABASE TOWER_PEAKS_DEMO;

-- Create schema for Dynamic Tables (if not using CURATED)
CREATE SCHEMA IF NOT EXISTS TOWER_PEAKS_DEMO.ANALYTICS
  COMMENT = 'Dynamic Tables - BI-ready transformation layer';

GRANT USAGE ON SCHEMA TOWER_PEAKS_DEMO.ANALYTICS TO ROLE TOWER_PEAKS_DEMO_ROLE;

-- ============================================================================
-- DYNAMIC TABLE 1: DT_DEAL_METRICS
-- Purpose: Deduplicate raw deal sheets, get latest version of each deal
-- This is an INTERMEDIATE table (TARGET_LAG = DOWNSTREAM)
-- ============================================================================

/*
TALKING POINT: "The raw data from Snowpipe may have duplicates - 
Simon uploads v1, then v2. We need the LATEST version of each deal.
Instead of a scheduled job, we use a Dynamic Table."
*/

CREATE OR REPLACE DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS
  TARGET_LAG = DOWNSTREAM  -- Only refresh when downstream DTs need it
  WAREHOUSE = TOWER_PEAKS_WH
  REFRESH_MODE = INCREMENTAL
  COMMENT = 'Deduplicated deal metrics - latest version of each deal'
AS
SELECT
    deal_id,
    deal_name,
    portfolio_company,
    sector,
    vintage_year,
    committed_capital_usd,
    invested_capital_usd,
    realized_value_usd,
    unrealized_value_usd,
    total_value_usd,
    irr_pct,
    moic,
    status,
    investment_date,
    last_updated,
    -- Calculated fields for BI
    ROUND(total_value_usd / NULLIF(invested_capital_usd, 0), 2) AS calculated_tvpi,
    ROUND(realized_value_usd / NULLIF(invested_capital_usd, 0), 2) AS calculated_dpi,
    ROUND(unrealized_value_usd / NULLIF(invested_capital_usd, 0), 2) AS calculated_rvpi,
    CASE
        WHEN sector IN ('Renewable Energy', 'Clean Transportation', 'Bioenergy', 
                        'Sustainable Infrastructure', 'Forestry & Carbon', 'Circular Economy')
        THEN 'ESG_ALIGNED'
        ELSE 'OTHER'
    END AS esg_classification,
    _loaded_at,
    _source_file
FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY deal_id 
    ORDER BY last_updated DESC, _loaded_at DESC
) = 1;


-- ============================================================================
-- DYNAMIC TABLE 2: DT_PORTFOLIO_KPIS
-- Purpose: Aggregated fund-level KPIs ready for BI dashboards
-- This is the FINAL table (TARGET_LAG = time-based)
-- ============================================================================

/*
TALKING POINT: "Now we aggregate to fund-level KPIs. This is what your
Power BI or Tableau connects to. When deal data changes upstream,
this table refreshes automatically within 5 minutes."
*/

CREATE OR REPLACE DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS
  TARGET_LAG = '5 minutes'  -- Final table - refresh every 5 minutes
  WAREHOUSE = TOWER_PEAKS_WH
  REFRESH_MODE = INCREMENTAL
  COMMENT = 'Fund-level KPIs for BI dashboards - auto-refreshes on upstream changes'
AS
SELECT
    -- Time dimension
    CURRENT_DATE() AS report_date,
    
    -- Portfolio counts
    COUNT(*) AS total_investments,
    COUNT_IF(status = 'Active') AS active_investments,
    COUNT_IF(status = 'Realized') AS realized_investments,
    
    -- Capital metrics (in millions for readability)
    ROUND(SUM(committed_capital_usd) / 1000000, 2) AS total_committed_capital_mm,
    ROUND(SUM(invested_capital_usd) / 1000000, 2) AS total_invested_capital_mm,
    ROUND(SUM(realized_value_usd) / 1000000, 2) AS total_realized_value_mm,
    ROUND(SUM(unrealized_value_usd) / 1000000, 2) AS total_unrealized_value_mm,
    ROUND(SUM(total_value_usd) / 1000000, 2) AS total_value_mm,
    
    -- Performance metrics
    ROUND(AVG(irr_pct), 2) AS avg_irr_pct,
    ROUND(AVG(moic), 2) AS avg_moic,
    ROUND(SUM(total_value_usd) / NULLIF(SUM(invested_capital_usd), 0), 2) AS portfolio_tvpi,
    ROUND(SUM(realized_value_usd) / NULLIF(SUM(invested_capital_usd), 0), 2) AS portfolio_dpi,
    
    -- ESG metrics
    COUNT_IF(esg_classification = 'ESG_ALIGNED') AS esg_aligned_investments,
    ROUND(
        COUNT_IF(esg_classification = 'ESG_ALIGNED') * 100.0 / NULLIF(COUNT(*), 0), 
        1
    ) AS esg_alignment_pct,
    
    -- Best/worst performers
    MAX(irr_pct) AS best_irr,
    MIN(irr_pct) AS worst_irr,
    
    -- Refresh metadata (for demo)
    CURRENT_TIMESTAMP() AS last_refresh_ts
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS;


-- ============================================================================
-- DYNAMIC TABLE 3: DT_SECTOR_BREAKDOWN
-- Purpose: Sector-level aggregation for dashboard drill-down
-- ============================================================================

CREATE OR REPLACE DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_SECTOR_BREAKDOWN
  TARGET_LAG = '5 minutes'
  WAREHOUSE = TOWER_PEAKS_WH
  REFRESH_MODE = INCREMENTAL
  COMMENT = 'Sector-level aggregation for BI drill-down'
AS
SELECT
    sector,
    COUNT(*) AS investment_count,
    ROUND(SUM(committed_capital_usd) / 1000000, 2) AS committed_capital_mm,
    ROUND(SUM(total_value_usd) / 1000000, 2) AS total_value_mm,
    ROUND(AVG(irr_pct), 2) AS avg_irr_pct,
    ROUND(AVG(moic), 2) AS avg_moic,
    ROUND(
        SUM(total_value_usd) / NULLIF(SUM(invested_capital_usd), 0), 
        2
    ) AS sector_tvpi,
    ROUND(
        SUM(committed_capital_usd) * 100.0 / NULLIF(
            SUM(SUM(committed_capital_usd)) OVER (), 0
        ),
        1
    ) AS pct_of_portfolio
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS
GROUP BY sector;


-- ============================================================================
-- VERIFICATION QUERIES (Run after creation)
-- ============================================================================

-- Check all Dynamic Tables created successfully
SHOW DYNAMIC TABLES IN SCHEMA TOWER_PEAKS_DEMO.ANALYTICS;

-- Check refresh status
SELECT 
    name,
    refresh_mode,
    target_lag_sec,
    scheduling_state,
    last_completed_refresh_state
FROM TABLE(INFORMATION_SCHEMA.DYNAMIC_TABLES())
WHERE database_name = 'TOWER_PEAKS_DEMO'
  AND schema_name = 'ANALYTICS';

-- Preview the portfolio KPIs
SELECT * FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS;

-- Preview sector breakdown
SELECT * FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_SECTOR_BREAKDOWN
ORDER BY committed_capital_mm DESC;


-- ============================================================================
-- LIVE DEMO SCRIPT - ADD TO 02_live_demo_script.sql
-- Insert this section between V2 (AI_EXTRACT) and V3 (Governance)
-- ============================================================================

/*
=============================================================================
VIGNETTE 2.5: DYNAMIC TABLES - "The Zero-Orchestration Data Pipeline"
=============================================================================

TALKING POINT (Transition from V2):
"We've ingested deal sheets and extracted insights from PDFs.
Now, how do we transform this into BI-ready data?

The old way: Write Python, schedule Airflow, manage dbt, fix failed jobs at 2am.
The Snowflake way: Declare your transformation. Walk away."
*/

USE SCHEMA TOWER_PEAKS_DEMO.ANALYTICS;

-- DEMO STEP 1: Show the Dynamic Tables exist
/*
TALKING POINT: "These are Dynamic Tables - declarative SQL transformations
that Snowflake keeps automatically up-to-date."
*/

SHOW DYNAMIC TABLES IN SCHEMA TOWER_PEAKS_DEMO.ANALYTICS;

-- DEMO STEP 2: Show the refresh status (zero orchestration)
/*
TALKING POINT: "See scheduling_state = ACTIVE? That means Snowflake is
automatically monitoring the upstream data. No Airflow DAG. No cron job."
*/

SELECT 
    name,
    refresh_mode,
    CONCAT(ROUND(target_lag_sec / 60, 0), ' minutes') AS target_freshness,
    scheduling_state,
    last_completed_refresh_state AS last_refresh_status
FROM TABLE(INFORMATION_SCHEMA.DYNAMIC_TABLES())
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

-- DEMO STEP 4: Show sector breakdown (drill-down capability)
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

-- DEMO STEP 5: THE CASCADE EFFECT - Show auto-refresh
/*
TALKING POINT: "Now watch this - remember when we updated Nordic Wind's IRR?
Let's see if the downstream tables picked it up."
*/

-- First, check the deal-level change
SELECT deal_name, irr_pct, _loaded_at 
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS
WHERE deal_name = 'Nordic Wind Holdings';

-- Then show the portfolio-level impact
SELECT 
    avg_irr_pct,
    best_irr,
    last_refresh_ts
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS;

-- DEMO STEP 6: Force a manual refresh (if needed for timing)
/*
Use this if the automatic refresh hasn't kicked in yet
*/
-- ALTER DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS REFRESH;

-- DEMO STEP 7: Show refresh history (audit trail)
/*
TALKING POINT: "And for governance, we have full refresh history.
When did the data update? How long did it take?"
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

/*
AUDIENCE ENGAGEMENT:
"Simon, you mentioned spending nights and weekends fixing broken pipelines.
How does it feel to see data transformation that just... works?"
*/

/*
TRANSITION TO V3 (Governance):
"Now here's the best part - these Dynamic Tables show up in the lineage graph.
Let's see the full data flow from raw Excel to BI-ready metrics."
*/
