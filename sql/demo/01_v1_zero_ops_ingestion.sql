/*
=============================================================================
VIGNETTE 1: ZERO-OPS INGESTION
"The September Cliff Solution"
=============================================================================
Duration: 12-15 minutes
Target Audience: Simon Knowles
Value Wedge: High - Addresses "Team of One" constraint

WORKFLOW:
1. Upload CSV to S3 → Snowpipe auto-ingests → RAW_DEAL_SHEETS (append)
2. Dynamic Tables deduplicate and show latest values automatically
=============================================================================
*/

USE ROLE TOWER_PEAKS_DEMO_ROLE;
USE WAREHOUSE TOWER_PEAKS_WH;
USE SCHEMA TOWER_PEAKS_DEMO.RAW;

-- ============================================================================
-- TELL #1 - Set the Stage (2 min)
-- ============================================================================
/*
"Simon, you mentioned the 'September Cliff' - if you get sick, the data stops 
moving. You ARE the pipeline. One fat finger error in an Excel copy-paste can 
lead to reputational damage with LPs.

Let me show you how to treat your 30 Excel templates as a live application. 
You save a file, Snowflake handles the rest. No servers to manage."
*/

-- ============================================================================
-- SHOW - Live Demonstration (8-10 min)
-- ============================================================================

-- DEMO STEP 1: Show the empty table (before file upload)
SELECT COUNT(*) AS records_before FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS;

/*
DEMO STEP 2: [LIVE ACTION - UPLOAD TO S3]
- Open AWS Console or your S3 client
- Navigate to s3://tower-peaks-demo-fday/deal_sheets/
- Upload deal_sheet_v1.csv
- Say: "This is Simon's workflow - save a file to the shared drive, walk away"
*/

-- DEMO STEP 3: Show Snowpipe is working (wait ~30 seconds after upload)
SELECT SYSTEM$PIPE_STATUS('TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_PIPE');
/*
Look for:
- "executionState": "RUNNING"
- "pendingFileCount": should decrease to 0
- "lastIngestedFilePath": should show your file
*/

-- DEMO STEP 4: Show the data appeared automatically
/*
TALKING POINT: "Look - 8 portfolio companies, already in Snowflake.
No Python script. No cron job. No 2am pages. The file landed in S3,
Snowpipe detected it via event notification, and loaded it automatically."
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

-- ============================================================================
-- THE UPDATE SCENARIO
-- ============================================================================

-- DEMO STEP 5: "Now watch what happens when Simon updates the spreadsheet"
/*
[LIVE ACTION]
- Open deal_sheet_v2.csv in Excel/Numbers
- Point out: "Nordic Wind IRR changed from 18.5% to 24.7% - that's a material update"
- Upload deal_sheet_v2.csv to S3 (same bucket/folder)
- Wait ~30 seconds for Snowpipe
*/

-- DEMO STEP 6: Show BOTH versions are in the raw table
/*
TALKING POINT: "Snowpipe appended the new file. We now have both versions 
in our raw table - this is intentional. We keep the full history."
*/

SELECT 
  deal_name,
  irr_pct AS irr,
  last_updated,
  _source_file
FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS
WHERE deal_name = 'Nordic Wind Holdings'
ORDER BY _loaded_at DESC;

-- DEMO STEP 7: Show Dynamic Table has the LATEST value only
/*
TALKING POINT: "But here's the magic - the Dynamic Table automatically 
deduplicates and shows only the latest version. No manual intervention.
24.7% - the updated IRR is already reflected."
*/

SELECT 
  deal_name,
  irr_pct AS current_irr,
  last_updated
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS
WHERE deal_name = 'Nordic Wind Holdings';

-- DEMO STEP 8: Show the cascade to portfolio KPIs
/*
TALKING POINT: "And this cascaded automatically to the portfolio-level metrics.
The average IRR, the best performer - all updated without any orchestration."
*/

SELECT 
  avg_irr_pct AS portfolio_avg_irr,
  best_irr,
  last_refresh_ts AS data_as_of
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS;

-- ============================================================================
-- TELL #2 - Reinforce Value (2 min)
-- ============================================================================
/*
"You've just automated the role of a junior data engineer. Unlike Databricks, 
there was no cluster to spin up, no Spark job to configure. 

The workflow is:
1. Simon saves a file to the shared drive (S3)
2. Snowpipe detects and loads it automatically  
3. Dynamic Tables transform and deduplicate
4. BI dashboards show the latest values

All serverless. Pay only for what you use."

AUDIENCE ENGAGEMENT:
"Simon, how much time do you currently spend validating that the spreadsheet 
links updated correctly?"
*/
