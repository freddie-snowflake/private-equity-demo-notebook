/*
=============================================================================
DEMO RESET SCRIPT
=============================================================================
Run this 10 minutes BEFORE the demo to reset everything to a clean state.
This ensures V1 shows the dramatic "empty -> data appears" effect.
=============================================================================
*/

USE ROLE TOWER_PEAKS_DEMO_ROLE;
USE WAREHOUSE TOWER_PEAKS_WH;
USE DATABASE TOWER_PEAKS_DEMO;

-- ============================================================================
-- STEP 1: Clear the deal sheets table (for V1 "before/after" effect)
-- ============================================================================
TRUNCATE TABLE TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS;

-- Verify it's empty
SELECT COUNT(*) AS should_be_zero FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS;

-- ============================================================================
-- STEP 2: Clear the AI-extracted data tables (for V2 fresh extraction)
-- ============================================================================
TRUNCATE TABLE TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTED_FUND_REPORTS;
TRUNCATE TABLE TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTED_LPA_TERMS;

-- Verify they're empty
SELECT 'EXTRACTED_FUND_REPORTS' AS table_name, COUNT(*) AS row_count 
FROM TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTED_FUND_REPORTS
UNION ALL
SELECT 'EXTRACTED_LPA_TERMS', COUNT(*) 
FROM TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTED_LPA_TERMS;

-- ============================================================================
-- STEP 3: Force refresh Dynamic Tables (they'll show empty/zero metrics)
-- ============================================================================
ALTER DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS REFRESH;
ALTER DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS REFRESH;
ALTER DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_SECTOR_BREAKDOWN REFRESH;
ALTER DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_FUND_OVERVIEW REFRESH;

-- ============================================================================
-- STEP 4: Clear the internal landing stage (optional - remove old files)
-- ============================================================================
REMOVE @TOWER_PEAKS_DEMO.RAW.INTERNAL_LANDING PATTERN='.*';

-- ============================================================================
-- STEP 5: Clear the PDF stage (for fresh upload during demo)
-- ============================================================================
REMOVE @TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE PATTERN='.*';

-- ============================================================================
-- STEP 6: Verify stages are empty
-- ============================================================================
LIST @TOWER_PEAKS_DEMO.RAW.INTERNAL_LANDING;
LIST @TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE;

-- ============================================================================
-- STEP 7: Recreate Snowpipe to clear load history (REQUIRED for S3 demo)
-- ============================================================================
-- Snowpipe tracks files it has loaded and won't re-ingest the same filename.
-- Recreating the pipe clears this history so the same files can be loaded again.

CREATE OR REPLACE PIPE TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_PIPE
  AUTO_INGEST = TRUE
  COMMENT = 'Auto-ingest pipe for deal sheets from S3'
AS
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
    FROM @TOWER_PEAKS_DEMO.RAW.S3_LANDING
  )
  FILE_FORMAT = TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_CSV;

-- Verify pipe is running
SELECT SYSTEM$PIPE_STATUS('TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_PIPE');

-- ============================================================================
-- FINAL VERIFICATION
-- ============================================================================
SELECT 'RAW_DEAL_SHEETS' AS object, COUNT(*) AS row_count FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS
UNION ALL
SELECT 'DT_DEAL_METRICS', COUNT(*) FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS
UNION ALL
SELECT 'DT_PORTFOLIO_KPIS', COUNT(*) FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS
UNION ALL
SELECT 'DT_FUND_OVERVIEW', COUNT(*) FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_FUND_OVERVIEW
UNION ALL
SELECT 'EXTRACTED_FUND_REPORTS', COUNT(*) FROM TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTED_FUND_REPORTS
UNION ALL
SELECT 'EXTRACTED_LPA_TERMS', COUNT(*) FROM TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTED_LPA_TERMS
UNION ALL
SELECT 'SFDR_FINAL_REPORT', COUNT(*) FROM TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT;

/*
EXPECTED OUTPUT:
- RAW_DEAL_SHEETS: 0 (empty, ready for V1)
- DT_DEAL_METRICS: 0 (empty until data loaded)
- DT_PORTFOLIO_KPIS: 0 or 1 (may show nulls)
- DT_FUND_OVERVIEW: 0 or 1 (may show nulls until PDF extracted)
- EXTRACTED_FUND_REPORTS: 0 (empty, ready for V2)
- EXTRACTED_LPA_TERMS: 0 (empty, ready for V2)
- SFDR_FINAL_REPORT: 1 (static report data)

NOW YOU'RE READY TO DEMO!
Start with: 00_pre_demo_setup.sql
*/
