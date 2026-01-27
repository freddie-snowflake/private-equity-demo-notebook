/*
=============================================================================
VIGNETTE 3: AUDIT DEFENSE (HORIZON GOVERNANCE)
"The Black Box Recorder"
=============================================================================
Duration: 10-12 minutes
Target Audience: Simon / Compliance Team
Value Wedge: High - Addresses SFDR regulatory pressure
=============================================================================
*/

USE ROLE TOWER_PEAKS_DEMO_ROLE;
USE WAREHOUSE TOWER_PEAKS_WH;
USE SCHEMA TOWER_PEAKS_DEMO.REPORTING;

-- ============================================================================
-- TELL #1 - Set the Stage (2 min)
-- ============================================================================
/*
"The reputational risk is real. If an LP asks how you calculated an ESG metric, 
'Excel formula' is not an acceptable answer. They want provenance.

But now we have something powerful - the Dynamic Tables we just created are 
part of the lineage. Watch this."
*/

-- ============================================================================
-- SHOW - Live Demonstration (8-10 min)
-- ============================================================================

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

-- ============================================================================
-- LINEAGE DEMONSTRATION (KEY MOMENT)
-- ============================================================================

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

-- ============================================================================
-- ACCESS HISTORY (AUDIT TRAIL)
-- ============================================================================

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

-- ============================================================================
-- TELL #2 - Reinforce Value (2 min)
-- ============================================================================
/*
"Audit readiness. Horizon is built-in, not a bolted-on 3rd party tool you have 
to manage separately. Full lineage from Excel file to regulatory report.

When ESMA comes knocking, you don't scramble - you demonstrate."

AUDIENCE ENGAGEMENT:
"Simon, does this level of traceability give you the confidence to sign off 
on the regulatory reports?"
*/
