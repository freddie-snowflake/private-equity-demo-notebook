/*
=============================================================================
TOWER PEAKS DEMO - LIVE DEMO SCRIPT
=============================================================================
Use this script during the actual demo. Run each section when indicated
in the demo flow. Comments provide talking points.

Pre-requisites: Run 01_snowflake_setup.sql first
=============================================================================
*/

-- ============================================================================
-- PRE-DEMO SETUP (Run 5 minutes before demo)
-- ============================================================================

USE ROLE TOWER_PEAKS_DEMO_ROLE;
USE WAREHOUSE TOWER_PEAKS_WH;
USE DATABASE TOWER_PEAKS_DEMO;

-- Verify warehouse is running
SELECT CURRENT_WAREHOUSE(), CURRENT_ROLE(), CURRENT_DATABASE();

-- Refresh stage directories
ALTER STAGE TOWER_PEAKS_DEMO.RAW.INTERNAL_LANDING REFRESH;
ALTER STAGE TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE REFRESH;

-- ============================================================================
-- VIGNETTE 1: ZERO-OPS INGESTION
-- "The September Cliff Solution"
-- ============================================================================

/*
TALKING POINT: "Simon, you mentioned being 'the pipeline' - if you're sick,
data stops moving. Let's fix that."
*/

-- DEMO STEP 1: Show the empty table (before file upload)
SELECT COUNT(*) AS records_before FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS;

/*
DEMO STEP 2: [LIVE ACTION]
- Open your file browser
- Navigate to data/deal_sheets/deal_sheet_v1.csv
- Drag and drop into S3 bucket (or Snowsight stage)
- Say: "This is Simon's workflow - save a file, walk away"
*/

-- DEMO STEP 3: Show Snowpipe status (if using S3)
-- SELECT SYSTEM$PIPE_STATUS('TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_PIPE');

-- For internal stage demo, run this COPY command:
COPY INTO TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS (
  deal_id, deal_name, portfolio_company, sector, vintage_year,
  committed_capital_usd, invested_capital_usd, realized_value_usd,
  unrealized_value_usd, total_value_usd, irr_pct, moic, status,
  investment_date, last_updated, _source_file
)
FROM (
  SELECT
    $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15,
    METADATA$FILENAME
  FROM @TOWER_PEAKS_DEMO.RAW.INTERNAL_LANDING
)
FILE_FORMAT = TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_CSV
PATTERN = '.*deal_sheet_v1.*';

-- DEMO STEP 4: Show the data appeared
/*
TALKING POINT: "Look - 8 portfolio companies, already in Snowflake.
No Python script. No cron job. No 2am pages."
*/

SELECT 
  deal_name,
  portfolio_company,
  sector,
  irr_pct AS irr,
  moic,
  status
FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS
ORDER BY irr_pct DESC;

-- DEMO STEP 5: "Now watch what happens when Simon updates the spreadsheet"
/*
[LIVE ACTION]
- Open deal_sheet_v2.csv in Excel/Numbers
- Point out: "Nordic Wind IRR changed from 18.5% to 24.7%"
- Upload deal_sheet_v2.csv to stage
*/

-- Load the updated file
COPY INTO TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS (
  deal_id, deal_name, portfolio_company, sector, vintage_year,
  committed_capital_usd, invested_capital_usd, realized_value_usd,
  unrealized_value_usd, total_value_usd, irr_pct, moic, status,
  investment_date, last_updated, _source_file
)
FROM (
  SELECT
    $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15,
    METADATA$FILENAME
  FROM @TOWER_PEAKS_DEMO.RAW.INTERNAL_LANDING
)
FILE_FORMAT = TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_CSV
PATTERN = '.*deal_sheet_v2.*';

-- DEMO STEP 6: THE REVEAL - "Look, the new IRR is already here"
/*
TALKING POINT: "24.7%. That's a material change to your fund metrics.
In the old world, this would have broken 5 Excel links.
Now it's just... there."
*/

SELECT 
  deal_name,
  irr_pct AS current_irr,
  last_updated,
  _loaded_at,
  _source_file
FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS
WHERE deal_name = 'Nordic Wind Holdings'
ORDER BY _loaded_at DESC;

-- DEMO STEP 7: Show serverless billing
/*
TALKING POINT: "And here's the kicker - you only paid for the 3 seconds
it took to load. No always-on cluster burning money."
*/

-- Show warehouse credit usage (approximate)
SELECT 
  WAREHOUSE_NAME,
  SUM(CREDITS_USED) AS total_credits,
  SUM(CREDITS_USED) * 3 AS approximate_cost_usd
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
WHERE WAREHOUSE_NAME = 'TOWER_PEAKS_WH'
  AND START_TIME > DATEADD('hour', -1, CURRENT_TIMESTAMP())
GROUP BY WAREHOUSE_NAME;

/*
AUDIENCE ENGAGEMENT:
"Simon, how much time do you currently spend validating that the
spreadsheet links updated correctly?"
*/


-- ============================================================================
-- VIGNETTE 2: AI ANALYST (AI_EXTRACT)
-- "The Two-Week Problem Solved"
-- ============================================================================

/*
TALKING POINT: "You mentioned an analyst spends two weeks reading documents
to summarize them. What if AI could read every legal doc instantly?"
*/

USE SCHEMA TOWER_PEAKS_DEMO.DOCUMENTS;

-- DEMO STEP 1: Show the PDF stage
LIST @TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE;

/*
[LIVE ACTION]
- Navigate to Snowsight Data > Databases > TOWER_PEAKS_DEMO > DOCUMENTS > PDF_STAGE
- Upload fund_performance_report_q4_2025.pdf
- Upload sample_lpa_excerpt.pdf
- Say: "These are the same PDFs your analysts spend hours reading"
*/

-- Refresh stage after upload
ALTER STAGE TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE REFRESH;

-- DEMO STEP 2: Live extraction from Fund Performance Report
/*
TALKING POINT: "Watch this - I'm going to ask questions in plain English,
no model training, no configuration."
*/

SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 'fund_performance_report_q4_2025.pdf'),
  responseFormat => {
    'committed_capital': 'What is the total committed capital of the fund?',
    'net_irr': 'What is the Net Internal Rate of Return (IRR)?',
    'nav': 'What is the Net Asset Value?',
    'sfdr_article': 'What SFDR article is this fund classified under?',
    'carbon_footprint': 'What is the carbon footprint per EUR million invested?'
  }
):response AS extracted_fund_data;

-- DEMO STEP 3: Show table extraction from Fund Report
/*
TALKING POINT: "It's not just single values - watch it extract
an entire performance metrics table."
*/

SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 'fund_performance_report_q4_2025.pdf'),
  responseFormat => PARSE_JSON('{
    "schema": {
      "type": "object",
      "properties": {
        "performance_metrics": {
          "description": "Portfolio Performance Summary table with metrics and values",
          "type": "object",
          "column_ordering": ["metric", "current_quarter"],
          "properties": {
            "metric": {
              "description": "Name of the metric",
              "type": "array"
            },
            "current_quarter": {
              "description": "Value for current quarter",
              "type": "array"
            }
          }
        }
      }
    }
  }')
):response AS extracted_table;

-- DEMO STEP 4: Extract from LPA (Legal Contract)
/*
TALKING POINT: "Now the legal docs - these are the ones that take
lawyers hours to review. Let's ask about the commercial terms."
*/

SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 'sample_lpa_excerpt.pdf'),
  responseFormat => {
    'management_fee': 'What is the management fee percentage during the investment period?',
    'carried_interest': 'What is the carried interest percentage?',
    'hurdle_rate': 'What is the preferred return or hurdle rate?',
    'key_persons': 'Who are the Key Persons named in the agreement?'
  }
):response AS lpa_terms;

-- DEMO STEP 5: Extract ESG exclusions from LPA
/*
TALKING POINT: "And here's what takes the most time - finding all the
ESG exclusions buried in dense legal text."
*/

SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 'sample_lpa_excerpt.pdf'),
  responseFormat => {
    'esg_exclusions': 'List all activities on the ESG exclusion list that the fund cannot invest in'
  }
):response:esg_exclusions AS esg_exclusion_list;

-- DEMO STEP 6: Show automated pipeline concept
/*
TALKING POINT: "Now imagine this running automatically every time
a new document lands in SharePoint. Stream + Task = continuous intelligence."
*/

SELECT 
  template_id,
  template_name,
  COMMENT
FROM TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTION_TEMPLATES;

/*
AUDIENCE ENGAGEMENT:
"Imagine pointing this at your entire SharePoint history.
What insights are you currently missing?"
*/


-- ============================================================================
-- VIGNETTE 2.5: DYNAMIC TABLES
-- "The Zero-Orchestration Data Pipeline"
-- ============================================================================

/*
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
that Snowflake keeps automatically up-to-date. No Airflow DAG. No cron job."
*/

SHOW DYNAMIC TABLES IN SCHEMA TOWER_PEAKS_DEMO.ANALYTICS;

-- DEMO STEP 2: Show the refresh configuration
/*
TALKING POINT: "See scheduling_state = ACTIVE? That means Snowflake is
automatically monitoring the upstream data and refreshing when needed."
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

-- DEMO STEP 5: THE CASCADE EFFECT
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

-- DEMO STEP 6: Force manual refresh (if needed for timing)
-- ALTER DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS REFRESH;

-- DEMO STEP 7: Show refresh history (audit trail)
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

/*
AUDIENCE ENGAGEMENT:
"Simon, you mentioned spending nights and weekends fixing broken pipelines.
With Dynamic Tables, the transformation just... works. How does that feel?"
*/

/*
TRANSITION TO V3 (Governance):
"Now here's the best part - these Dynamic Tables show up in the lineage graph.
Let's trace the full data flow from raw Excel to BI-ready metrics."
*/


-- ============================================================================
-- VIGNETTE 3: AUDIT DEFENSE (HORIZON GOVERNANCE)
-- "The Black Box Recorder"
-- ============================================================================

/*
TALKING POINT: "The reputational risk is real. If an LP asks how you
calculated an ESG metric, 'Excel formula' is not an acceptable answer.

But now we have something powerful - the Dynamic Tables we just created
are part of the lineage. Watch this."
*/

USE SCHEMA TOWER_PEAKS_DEMO.REPORTING;

-- DEMO STEP 1: Show the SFDR report table with tags
/*
TALKING POINT: "This is your final SFDR report. But regulators don't
just want the number - they want to know where it came from."
*/

SELECT * FROM TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT;

-- DEMO STEP 2: Show object tags
/*
TALKING POINT: "Every piece of data is tagged - classification, retention,
ESG category. This is your audit evidence."
*/

SELECT
  TAG_NAME,
  TAG_VALUE,
  COLUMN_NAME
FROM TABLE(
  INFORMATION_SCHEMA.TAG_REFERENCES(
    'TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT',
    'TABLE'
  )
)
ORDER BY COLUMN_NAME;

-- DEMO STEP 3: Navigate to Lineage in Snowsight
/*
[LIVE ACTION - IN SNOWSIGHT]
1. Go to Data > Databases > TOWER_PEAKS_DEMO > REPORTING
2. Click on SFDR_REPORT_SUMMARY (the view)
3. Click on "Lineage" tab
4. Show the FULL data flow:
   RAW_DEAL_SHEETS -> DT_DEAL_METRICS -> DT_PORTFOLIO_KPIS -> SFDR_REPORT_SUMMARY
5. Point out: "See? From Simon's Excel file, through the Dynamic Tables,
   all the way to the regulatory report. Complete traceability."
*/

/*
TALKING POINT: "See this? Total traceability. This carbon footprint number
in the SFDR report? We can trace it back to the exact PDF page it came from."
*/

-- DEMO STEP 4: Show data lineage query
SELECT 
  DIRECTSOURCES_COLUMN_LINEAGE,
  DOWNSTREAM_COLUMNS
FROM SNOWFLAKE.ACCOUNT_USAGE.OBJECT_DEPENDENCIES
WHERE REFERENCED_DATABASE = 'TOWER_PEAKS_DEMO'
  AND REFERENCED_OBJECT_NAME = 'SFDR_FINAL_REPORT'
LIMIT 5;

-- DEMO STEP 5: Access history - who touched what, when
/*
TALKING POINT: "And here's the audit trail - every query, every user,
timestamped and immutable."
*/

SELECT
  QUERY_START_TIME,
  USER_NAME,
  QUERY_TEXT,
  DIRECT_OBJECTS_ACCESSED
FROM SNOWFLAKE.ACCOUNT_USAGE.ACCESS_HISTORY
WHERE ARRAY_SIZE(
  FILTER(
    DIRECT_OBJECTS_ACCESSED, 
    obj -> obj:objectDomain::STRING = 'Table' 
    AND obj:objectName::STRING LIKE '%SFDR%'
  )
) > 0
ORDER BY QUERY_START_TIME DESC
LIMIT 10;

/*
AUDIENCE ENGAGEMENT:
"Simon, does this level of traceability give you the confidence
to sign off on the regulatory reports?"
*/

-- ============================================================================
-- WRAP-UP QUERIES
-- ============================================================================

-- Summary of what we built
SELECT 'Objects Created' AS category, COUNT(*) AS count
FROM INFORMATION_SCHEMA.TABLES 
WHERE TABLE_CATALOG = 'TOWER_PEAKS_DEMO'
UNION ALL
SELECT 'Tags Applied', COUNT(*)
FROM TABLE(
  INFORMATION_SCHEMA.TAG_REFERENCES_ALL_COLUMNS(
    'TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT',
    'TABLE'
  )
);

/*
FINAL TALKING POINTS:

V1: "You've automated the role of a junior data engineer.
Unlike Databricks, no cluster to spin up, no Spark job to configure."

V2: "Reduction from 2 weeks to minutes. Native, governed, secure.
No data leaves your perimeter to OpenAI APIs."

V2.5: "Zero orchestration. Declare your transformation in SQL.
Snowflake handles the refresh. No Airflow, no dbt scheduler, no 2am pages."

V3: "Audit readiness. Horizon is built-in, not a bolted-on
3rd party tool you have to manage separately. Full lineage from
Excel file to regulatory report."

NEXT STEPS:
"Let's talk about the Startup Program to get this live."
*/
