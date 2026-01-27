/*
=============================================================================
TOWER PEAKS DEMO - PRE-DEMO SETUP
=============================================================================
Run this 5 minutes before the demo starts to verify everything is ready.

Prerequisites: 01_snowflake_setup.sql must be completed
=============================================================================
*/

USE ROLE TOWER_PEAKS_DEMO_ROLE;
USE WAREHOUSE TOWER_PEAKS_WH;
USE DATABASE TOWER_PEAKS_DEMO;

-- Verify warehouse is running and context is correct
SELECT 
  CURRENT_WAREHOUSE() AS warehouse,
  CURRENT_ROLE() AS role,
  CURRENT_DATABASE() AS database,
  CURRENT_USER() AS user;

-- Refresh stage directories
ALTER STAGE TOWER_PEAKS_DEMO.RAW.INTERNAL_LANDING REFRESH;
ALTER STAGE TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE REFRESH;

-- Verify S3 Snowpipe is running (if using auto-ingest)
SELECT SYSTEM$PIPE_STATUS('TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_PIPE');

-- Check Dynamic Tables are active
SELECT 
    name,
    scheduling_state,
    last_completed_refresh_state
FROM TABLE(INFORMATION_SCHEMA.DYNAMIC_TABLES())
WHERE database_name = 'TOWER_PEAKS_DEMO'
  AND schema_name = 'ANALYTICS';

-- Optional: Clear deal sheets table for fresh demo
-- TRUNCATE TABLE TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS;

-- Verify PDFs are staged
LIST @TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE;
