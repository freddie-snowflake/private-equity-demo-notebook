/*
=============================================================================
WRAP-UP & CLOSING
=============================================================================
Duration: 5 minutes
Purpose: Summarize value, set up next steps
=============================================================================
*/

USE ROLE TOWER_PEAKS_DEMO_ROLE;
USE WAREHOUSE TOWER_PEAKS_WH;
USE DATABASE TOWER_PEAKS_DEMO;

-- ============================================================================
-- SUMMARY QUERIES
-- ============================================================================

-- Show everything we built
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

-- ============================================================================
-- CLOSING TALKING POINTS
-- ============================================================================

/*
V1: ZERO-OPS INGESTION
"You've automated the role of a junior data engineer. Unlike Databricks, 
there was no cluster to spin up, no Spark job to configure. Just save a file, 
walk away."

V2: AI ANALYST
"Reduction from 2 weeks to minutes. This is the 'Force Multiplier' for your 
lean team. And critically - native, governed, secure. No data leaves your 
perimeter to go to OpenAI APIs."

V2.5: DYNAMIC TABLES
"Zero orchestration. Declare your transformation in SQL. Snowflake handles 
the refresh automatically. No Airflow, no dbt scheduler, no 2am pages."

V3: AUDIT DEFENSE
"Audit readiness built-in. Horizon isn't a bolted-on 3rd party tool - it's 
native. Full lineage from Excel file to regulatory report. When ESMA comes 
knocking, you demonstrate, not scramble."
*/

-- ============================================================================
-- NEXT STEPS
-- ============================================================================

/*
CALL TO ACTION:
"Let's talk about the Startup Program to get this live. You're looking at:

1. Snowflake credits to run this infrastructure
2. Professional Services for your SharePoint integration
3. A POC timeline of 4-6 weeks to production

Who else at Tower Peaks should see this?"
*/

-- ============================================================================
-- CLEANUP (Optional - only if resetting for next demo)
-- ============================================================================

-- TRUNCATE TABLE TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS;
-- ALTER STAGE TOWER_PEAKS_DEMO.RAW.INTERNAL_LANDING REFRESH;
-- ALTER STAGE TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE REFRESH;
