/*
=============================================================================
TOWER PEAKS DEMO - SNOWFLAKE SETUP SCRIPT
=============================================================================
This script sets up all objects for the 4-vignette demo:
  V1: Zero-Ops Ingestion (Snowpipe from S3)
  V2: AI Analyst (AI_EXTRACT for PDF extraction)
  V2.5: Dynamic Tables (BI-ready transformation layer)
  V3: Audit Defense (Horizon Governance - Lineage & Tagging)

Prerequisites:
  - ACCOUNTADMIN role access
  - AWS S3 bucket created (for V1)
  - Enterprise Edition (for full lineage features)

Run sections in order. AWS integration values will need to be updated
after creating the storage integration.
=============================================================================
*/

-- ============================================================================
-- SECTION 0: INITIAL SETUP (Run as ACCOUNTADMIN)
-- ============================================================================

USE ROLE ACCOUNTADMIN;

-- Create dedicated warehouse for demo
CREATE WAREHOUSE IF NOT EXISTS TOWER_PEAKS_WH
  WAREHOUSE_SIZE = 'X-SMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE
  COMMENT = 'Tower Peaks Demo Warehouse';

-- Create database and schemas
CREATE DATABASE IF NOT EXISTS TOWER_PEAKS_DEMO
  COMMENT = 'Tower Peaks Capital - Snowflake Demo Environment';

CREATE SCHEMA IF NOT EXISTS TOWER_PEAKS_DEMO.RAW
  COMMENT = 'Raw data landing zone - Snowpipe target';

CREATE SCHEMA IF NOT EXISTS TOWER_PEAKS_DEMO.CURATED
  COMMENT = 'Transformed and validated data';

CREATE SCHEMA IF NOT EXISTS TOWER_PEAKS_DEMO.ANALYTICS
  COMMENT = 'Dynamic Tables - BI-ready transformation layer';

CREATE SCHEMA IF NOT EXISTS TOWER_PEAKS_DEMO.DOCUMENTS
  COMMENT = 'PDF document processing via AI_EXTRACT';

CREATE SCHEMA IF NOT EXISTS TOWER_PEAKS_DEMO.REPORTING
  COMMENT = 'Final reporting tables with governance tags';

-- Enable cross-region inference for AI_EXTRACT (if not available in-region)
-- Uncomment if needed:
ALTER ACCOUNT SET CORTEX_ENABLED_CROSS_REGION = 'ANY_REGION';

-- Create demo role
CREATE ROLE IF NOT EXISTS TOWER_PEAKS_DEMO_ROLE
  COMMENT = 'Role for Tower Peaks demo execution';

-- Grant required privileges
GRANT USAGE ON WAREHOUSE TOWER_PEAKS_WH TO ROLE TOWER_PEAKS_DEMO_ROLE;
GRANT USAGE ON DATABASE TOWER_PEAKS_DEMO TO ROLE TOWER_PEAKS_DEMO_ROLE;
GRANT USAGE ON ALL SCHEMAS IN DATABASE TOWER_PEAKS_DEMO TO ROLE TOWER_PEAKS_DEMO_ROLE;
GRANT ALL PRIVILEGES ON ALL SCHEMAS IN DATABASE TOWER_PEAKS_DEMO TO ROLE TOWER_PEAKS_DEMO_ROLE;

-- Grant Cortex access for AI_EXTRACT
GRANT DATABASE ROLE SNOWFLAKE.CORTEX_USER TO ROLE TOWER_PEAKS_DEMO_ROLE;

-- Grant task execution
GRANT EXECUTE TASK ON ACCOUNT TO ROLE TOWER_PEAKS_DEMO_ROLE;

-- Grant role to current user (replace with actual username)
GRANT ROLE TOWER_PEAKS_DEMO_ROLE TO USER FDAY;

-- ============================================================================
-- SECTION 1: VIGNETTE 1 - ZERO-OPS INGESTION PIPELINE
-- ============================================================================
-- This section configures Snowpipe auto-ingest from AWS S3

USE ROLE TOWER_PEAKS_DEMO_ROLE;
USE WAREHOUSE TOWER_PEAKS_WH;
USE SCHEMA TOWER_PEAKS_DEMO.RAW;

-- 1.1 Create Storage Integration (requires ACCOUNTADMIN)
-- NOTE: Run this as ACCOUNTADMIN, then come back to TOWER_PEAKS_DEMO_ROLE

USE ROLE ACCOUNTADMIN;

-- Step 1: Create Storage Integration
CREATE STORAGE INTEGRATION TOWER_PEAKS_S3_INT
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = 'S3'
  ENABLED = TRUE
  STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::484577546576:role/tower-peaks-snowflake-role'
  STORAGE_ALLOWED_LOCATIONS = ('s3://tower-peaks-demo-fday/');

-- Step 2: Get Snowflake's IAM user and External ID
DESC STORAGE INTEGRATION TOWER_PEAKS_S3_INT;

-- Grant usage to demo role
GRANT USAGE ON INTEGRATION TOWER_PEAKS_S3_INT TO ROLE TOWER_PEAKS_DEMO_ROLE;


-- 1.2 Create File Format for Deal Sheets (CSV)
CREATE FILE FORMAT IF NOT EXISTS TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_CSV
  TYPE = 'CSV'
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  SKIP_HEADER = 1
  NULL_IF = ('', 'NULL', 'null')
  COMMENT = 'CSV format for Deal Sheet Excel exports';

-- 1.3 Create External Stage pointing to S3
USE ROLE TOWER_PEAKS_DEMO_ROLE;

CREATE STAGE IF NOT EXISTS TOWER_PEAKS_DEMO.RAW.S3_LANDING
  STORAGE_INTEGRATION = TOWER_PEAKS_S3_INT
  URL = 's3://tower-peaks-demo-fday/deal_sheets/'
  FILE_FORMAT = TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_CSV
  COMMENT = 'S3 landing zone for deal sheet uploads';

-- 1.4 Create target table for deal sheets
CREATE OR REPLACE TABLE TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS (
  deal_id VARCHAR(50),
  deal_name VARCHAR(255),
  portfolio_company VARCHAR(255),
  sector VARCHAR(100),
  vintage_year NUMBER(4,0),
  committed_capital_usd NUMBER(18,2),
  invested_capital_usd NUMBER(18,2),
  realized_value_usd NUMBER(18,2),
  unrealized_value_usd NUMBER(18,2),
  total_value_usd NUMBER(18,2),
  irr_pct NUMBER(10,2),
  moic NUMBER(10,2),
  status VARCHAR(50),
  investment_date DATE,
  last_updated DATE,
  -- Metadata columns
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
  _source_file VARCHAR(500)
);

-- 1.5 Create Snowpipe for auto-ingest
CREATE PIPE IF NOT EXISTS TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_PIPE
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
  );

-- Get the SQS queue ARN for S3 event notification
-- Use this value to configure S3 bucket event notifications
SHOW PIPES LIKE 'DEAL_SHEET_PIPE' IN SCHEMA TOWER_PEAKS_DEMO.RAW;
-- Note the notification_channel column - this is the SQS ARN

-- 1.6 For demo without S3: Create internal stage and manual load
CREATE STAGE IF NOT EXISTS TOWER_PEAKS_DEMO.RAW.INTERNAL_LANDING
  DIRECTORY = (ENABLE = TRUE)
  COMMENT = 'Internal stage for demo without S3 setup';

-- ============================================================================
-- SECTION 2: VIGNETTE 2 - AI ANALYST (AI_EXTRACT)
-- ============================================================================

USE SCHEMA TOWER_PEAKS_DEMO.DOCUMENTS;

-- 2.1 Create internal stage for PDFs
CREATE STAGE IF NOT EXISTS TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE
  DIRECTORY = (ENABLE = TRUE)
  ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE')
  COMMENT = 'Stage for fund documents and legal PDFs';

-- 2.2 Create prompt templates table
CREATE TABLE IF NOT EXISTS TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTION_TEMPLATES (
  template_id VARCHAR(100) PRIMARY KEY,
  template_name VARCHAR(255),
  response_format VARIANT,
  created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
  COMMENT VARCHAR(1000)
);

-- 2.3 Insert extraction templates for demo documents
INSERT INTO TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTION_TEMPLATES (template_id, template_name, response_format, COMMENT)
SELECT 'FUND_PERFORMANCE_REPORT', 'Fund Performance Report Extraction',
  PARSE_JSON('{
    "schema": {
      "type": "object",
      "properties": {
        "fund_metrics": {
          "description": "Key fund performance metrics table",
          "type": "object",
          "column_ordering": ["metric", "value"],
          "properties": {
            "metric": {
              "description": "Name of the metric (e.g., NAV, TVPI, IRR)",
              "type": "array"
            },
            "value": {
              "description": "Value of the metric",
              "type": "array"
            }
          }
        },
        "committed_capital": {
          "description": "What is the total committed capital of the fund?",
          "type": "string"
        },
        "net_irr": {
          "description": "What is the Net Internal Rate of Return (IRR)?",
          "type": "string"
        },
        "nav": {
          "description": "What is the Net Asset Value (NAV)?",
          "type": "string"
        },
        "tvpi": {
          "description": "What is the Total Value to Paid-In (TVPI) multiple?",
          "type": "string"
        },
        "sfdr_classification": {
          "description": "What SFDR article classification does this fund have (Article 6, 8, or 9)?",
          "type": "string"
        },
        "carbon_footprint": {
          "description": "What is the carbon footprint in tCO2e per EUR million invested?",
          "type": "string"
        },
        "esg_exclusions": {
          "description": "List all ESG exclusion categories mentioned as compliant",
          "type": "array"
        }
      }
    }
  }'),
  'Extracts key metrics from quarterly fund performance reports'
WHERE NOT EXISTS (
  SELECT 1 FROM TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTION_TEMPLATES 
  WHERE template_id = 'FUND_PERFORMANCE_REPORT'
);

INSERT INTO TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTION_TEMPLATES (template_id, template_name, response_format, COMMENT)
SELECT 'LPA_CONTRACT', 'Limited Partnership Agreement Extraction',
  PARSE_JSON('{
    "schema": {
      "type": "object",
      "properties": {
        "management_fee_investment_period": {
          "description": "What is the management fee percentage during the investment period?",
          "type": "string"
        },
        "management_fee_post_investment": {
          "description": "What is the management fee percentage after the investment period?",
          "type": "string"
        },
        "carried_interest": {
          "description": "What is the carried interest percentage?",
          "type": "string"
        },
        "preferred_return": {
          "description": "What is the preferred return (hurdle rate) percentage?",
          "type": "string"
        },
        "key_persons": {
          "description": "Who are the Key Persons named in the agreement?",
          "type": "array"
        },
        "exclusion_list": {
          "description": "List all activities on the ESG exclusion list",
          "type": "array"
        },
        "investor_table": {
          "description": "Table of investors with their commitments",
          "type": "object",
          "column_ordering": ["investor_name", "investor_type", "commitment_eur"],
          "properties": {
            "investor_name": {
              "description": "Name of the investor",
              "type": "array"
            },
            "investor_type": {
              "description": "Type of investor (Pension Fund, Family Office, etc.)",
              "type": "array"
            },
            "commitment_eur": {
              "description": "Commitment amount in EUR",
              "type": "array"
            }
          }
        }
      }
    }
  }'),
  'Extracts key commercial terms from LPA documents'
WHERE NOT EXISTS (
  SELECT 1 FROM TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTION_TEMPLATES 
  WHERE template_id = 'LPA_CONTRACT'
);

-- 2.4 Create AI_EXTRACT wrapper function
CREATE OR REPLACE FUNCTION TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACT_DOCUMENT(
  p_stage_path STRING,
  p_file_name STRING,
  p_template_id STRING
)
RETURNS OBJECT
LANGUAGE SQL
AS $$
  SELECT AI_EXTRACT(
    file => TO_FILE(p_stage_path, p_file_name),
    responseFormat => (
      SELECT response_format
      FROM TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTION_TEMPLATES
      WHERE template_id = p_template_id
    )
  )
$$;

-- 2.5 Create table to store extracted document data
CREATE OR REPLACE TABLE TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTED_DOCUMENTS (
  extraction_id NUMBER AUTOINCREMENT PRIMARY KEY,
  file_name VARCHAR(500),
  file_size NUMBER,
  template_id VARCHAR(100),
  extracted_data VARIANT,
  extraction_status VARCHAR(50),
  extracted_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
  snowflake_file_url VARCHAR(1000)
);

-- 2.6 Create stream on PDF stage for automated processing
CREATE STREAM IF NOT EXISTS TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STREAM
  ON STAGE TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE;

-- 2.7 Simple extraction queries for live demo
-- These can be run directly without the wrapper function

-- Demo Query 1: Quick extraction with inline schema
/*
SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 'fund_performance_report_q4_2025.pdf'),
  responseFormat => {
    'committed_capital': 'What is the total committed capital?',
    'net_irr': 'What is the net IRR percentage?',
    'nav': 'What is the Net Asset Value?',
    'sfdr_article': 'What SFDR article is this fund classified under?'
  }
);
*/

-- Demo Query 2: LPA extraction
/*
SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 'sample_lpa_excerpt.pdf'),
  responseFormat => {
    'management_fee': 'What is the management fee during investment period?',
    'carried_interest': 'What is the carried interest percentage?',
    'hurdle_rate': 'What is the preferred return or hurdle rate?',
    'esg_exclusions': 'List the ESG exclusion categories'
  }
);
*/

-- 2.8 Create automated processing task (optional - for full pipeline demo)
/*
CREATE OR REPLACE TASK TOWER_PEAKS_DEMO.DOCUMENTS.PROCESS_NEW_PDFS
  WAREHOUSE = TOWER_PEAKS_WH
  SCHEDULE = '1 MINUTE'
  COMMENT = 'Process new PDFs uploaded to stage'
WHEN SYSTEM$STREAM_HAS_DATA('PDF_STREAM')
AS
  INSERT INTO TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTED_DOCUMENTS (
    file_name, file_size, template_id, extracted_data, extraction_status, snowflake_file_url
  )
  SELECT
    RELATIVE_PATH,
    SIZE,
    'FUND_PERFORMANCE_REPORT',  -- Default template
    EXTRACT_DOCUMENT('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', RELATIVE_PATH, 'FUND_PERFORMANCE_REPORT'),
    'SUCCESS',
    FILE_URL
  FROM TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STREAM
  WHERE METADATA$ACTION = 'INSERT';

-- Resume task when ready
ALTER TASK TOWER_PEAKS_DEMO.DOCUMENTS.PROCESS_NEW_PDFS RESUME;
*/

-- ============================================================================
-- SECTION 2.5: VIGNETTE 2.5 - DYNAMIC TABLES (BI-READY TRANSFORMATION)
-- ============================================================================
-- Dynamic Tables provide declarative, auto-refreshing transformations
-- No orchestration needed - Snowflake handles refresh automatically

USE SCHEMA TOWER_PEAKS_DEMO.ANALYTICS;

-- 2.5.1 Enable change tracking on source table (required for incremental refresh)
ALTER TABLE TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS SET CHANGE_TRACKING = TRUE;

-- 2.5.2 Dynamic Table: Deduplicated Deal Metrics (intermediate layer)
-- TARGET_LAG = DOWNSTREAM means it only refreshes when downstream DTs need it
CREATE OR REPLACE DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS
  TARGET_LAG = DOWNSTREAM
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

-- 2.5.3 Dynamic Table: Portfolio KPIs (final layer - BI dashboards connect here)
-- TARGET_LAG = '5 minutes' means data is at most 5 minutes stale
CREATE OR REPLACE DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS
  TARGET_LAG = '5 minutes'
  WAREHOUSE = TOWER_PEAKS_WH
  REFRESH_MODE = FULL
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

-- 2.5.4 Dynamic Table: Sector Breakdown (for dashboard drill-down)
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
-- SECTION 3: VIGNETTE 3 - AUDIT DEFENSE (HORIZON GOVERNANCE)
-- ============================================================================

USE SCHEMA TOWER_PEAKS_DEMO.REPORTING;

-- 3.1 Create governance tags
USE ROLE ACCOUNTADMIN;

CREATE TAG IF NOT EXISTS TOWER_PEAKS_DEMO.REPORTING.DATA_CLASSIFICATION
  ALLOWED_VALUES 'PUBLIC', 'INTERNAL', 'CONFIDENTIAL', 'RESTRICTED'
  COMMENT = 'Data sensitivity classification';

CREATE TAG IF NOT EXISTS TOWER_PEAKS_DEMO.REPORTING.PII
  ALLOWED_VALUES 'TRUE', 'FALSE'
  COMMENT = 'Contains Personally Identifiable Information';

CREATE TAG IF NOT EXISTS TOWER_PEAKS_DEMO.REPORTING.ESG_METRIC
  ALLOWED_VALUES 'ENVIRONMENTAL', 'SOCIAL', 'GOVERNANCE', 'NONE'
  COMMENT = 'ESG classification for SFDR reporting';

CREATE TAG IF NOT EXISTS TOWER_PEAKS_DEMO.REPORTING.DATA_OWNER
  COMMENT = 'Business owner of the data';

CREATE TAG IF NOT EXISTS TOWER_PEAKS_DEMO.REPORTING.RETENTION_PERIOD
  ALLOWED_VALUES '1_YEAR', '3_YEARS', '7_YEARS', '10_YEARS', 'INDEFINITE'
  COMMENT = 'Data retention requirement';

-- Grant tag apply to demo role
GRANT APPLY ON TAG TOWER_PEAKS_DEMO.REPORTING.DATA_CLASSIFICATION TO ROLE TOWER_PEAKS_DEMO_ROLE;
GRANT APPLY ON TAG TOWER_PEAKS_DEMO.REPORTING.PII TO ROLE TOWER_PEAKS_DEMO_ROLE;
GRANT APPLY ON TAG TOWER_PEAKS_DEMO.REPORTING.ESG_METRIC TO ROLE TOWER_PEAKS_DEMO_ROLE;
GRANT APPLY ON TAG TOWER_PEAKS_DEMO.REPORTING.DATA_OWNER TO ROLE TOWER_PEAKS_DEMO_ROLE;
GRANT APPLY ON TAG TOWER_PEAKS_DEMO.REPORTING.RETENTION_PERIOD TO ROLE TOWER_PEAKS_DEMO_ROLE;

USE ROLE TOWER_PEAKS_DEMO_ROLE;

-- 3.2 Create curated deal metrics table (transformation layer)
CREATE OR REPLACE TABLE TOWER_PEAKS_DEMO.CURATED.DEAL_METRICS AS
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
  -- Derived metrics
  CASE 
    WHEN invested_capital_usd > 0 
    THEN ROUND(total_value_usd / invested_capital_usd, 2)
    ELSE NULL 
  END AS calculated_moic,
  CASE
    WHEN sector IN ('Renewable Energy', 'Clean Transportation', 'Bioenergy') THEN 'ENVIRONMENTAL'
    WHEN sector IN ('Circular Economy', 'Sustainable Infrastructure') THEN 'ENVIRONMENTAL'
    WHEN sector = 'Forestry & Carbon' THEN 'ENVIRONMENTAL'
    ELSE 'NONE'
  END AS esg_category,
  _loaded_at,
  _source_file
FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS;

-- 3.3 Create SFDR reporting table (final output)
CREATE OR REPLACE TABLE TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT (
  report_id NUMBER AUTOINCREMENT PRIMARY KEY,
  report_date DATE DEFAULT CURRENT_DATE(),
  report_period VARCHAR(20),
  -- Fund-level metrics
  total_committed_capital_eur NUMBER(18,2),
  total_nav_eur NUMBER(18,2),
  net_irr_pct NUMBER(10,2),
  tvpi NUMBER(10,2),
  -- ESG metrics (PAI indicators)
  total_ghg_emissions_tco2e NUMBER(18,2),
  carbon_footprint_per_eur_m NUMBER(10,2),
  renewable_energy_production_twh NUMBER(10,2),
  board_gender_diversity_pct NUMBER(5,2),
  -- Compliance flags
  sfdr_article VARCHAR(20),
  taxonomy_aligned_pct NUMBER(5,2),
  dnsh_compliant BOOLEAN,
  -- Audit trail
  created_by VARCHAR(100) DEFAULT CURRENT_USER(),
  created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
  data_source VARCHAR(500)
)
WITH TAG (
  TOWER_PEAKS_DEMO.REPORTING.DATA_CLASSIFICATION = 'CONFIDENTIAL',
  TOWER_PEAKS_DEMO.REPORTING.RETENTION_PERIOD = '10_YEARS'
);

-- 3.4 Apply column-level tags
ALTER TABLE TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT
  MODIFY COLUMN total_ghg_emissions_tco2e 
  SET TAG TOWER_PEAKS_DEMO.REPORTING.ESG_METRIC = 'ENVIRONMENTAL';

ALTER TABLE TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT
  MODIFY COLUMN carbon_footprint_per_eur_m 
  SET TAG TOWER_PEAKS_DEMO.REPORTING.ESG_METRIC = 'ENVIRONMENTAL';

ALTER TABLE TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT
  MODIFY COLUMN board_gender_diversity_pct 
  SET TAG TOWER_PEAKS_DEMO.REPORTING.ESG_METRIC = 'SOCIAL';

ALTER TABLE TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT
  MODIFY COLUMN created_by 
  SET TAG TOWER_PEAKS_DEMO.REPORTING.PII = 'TRUE';

-- 3.5 Insert sample SFDR report data
INSERT INTO TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT (
  report_period,
  total_committed_capital_eur,
  total_nav_eur,
  net_irr_pct,
  tvpi,
  total_ghg_emissions_tco2e,
  carbon_footprint_per_eur_m,
  renewable_energy_production_twh,
  board_gender_diversity_pct,
  sfdr_article,
  taxonomy_aligned_pct,
  dnsh_compliant,
  data_source
)
VALUES (
  'Q4 2025',
  335000000,
  412500000,
  19.4,
  1.31,
  12450,
  89.2,
  2.4,
  38.0,
  'Article 9',
  92.5,
  TRUE,
  'TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS, TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS'
);

-- 3.6 Create view for lineage demonstration (references Dynamic Tables)
CREATE OR REPLACE VIEW TOWER_PEAKS_DEMO.REPORTING.SFDR_REPORT_SUMMARY AS
SELECT
  r.report_period,
  r.report_date,
  r.total_committed_capital_eur,
  r.total_nav_eur,
  r.net_irr_pct,
  r.sfdr_article,
  r.total_ghg_emissions_tco2e,
  r.carbon_footprint_per_eur_m,
  r.taxonomy_aligned_pct,
  r.dnsh_compliant,
  -- Pull live data from Dynamic Tables for lineage demo
  kpi.active_investments,
  kpi.total_value_mm AS portfolio_total_value_mm,
  kpi.avg_irr_pct AS portfolio_avg_irr,
  kpi.esg_alignment_pct
FROM TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT r
CROSS JOIN TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS kpi;

-- ============================================================================
-- SECTION 4: DEMO HELPER QUERIES
-- ============================================================================

-- 4.1 Check Snowpipe status (for V1 demo)
-- SHOW PIPES IN SCHEMA TOWER_PEAKS_DEMO.RAW;
-- SELECT SYSTEM$PIPE_STATUS('TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_PIPE');

-- 4.2 Query to show "new IRR already here" (V1 demo climax)
/*
SELECT 
  deal_name,
  portfolio_company,
  irr_pct AS current_irr,
  last_updated,
  _loaded_at AS loaded_to_snowflake
FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS
WHERE deal_name = 'Nordic Wind Holdings'
ORDER BY _loaded_at DESC
LIMIT 1;
*/

-- 4.3 AI_EXTRACT quick demo queries (V2)
/*
-- Fund Report extraction
SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 'fund_performance_report_q4_2025.pdf'),
  responseFormat => {
    'committed_capital': 'What is the committed capital?',
    'net_irr': 'What is the net IRR?',
    'sfdr_article': 'What SFDR article classification?'
  }
):response;

-- LPA extraction
SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 'sample_lpa_excerpt.pdf'),
  responseFormat => {
    'management_fee': 'What is the management fee?',
    'carried_interest': 'What is carried interest?',
    'esg_exclusions': 'List ESG exclusions'
  }
):response;
*/

-- 4.4 Tag query for governance demo (V3)
/*
SELECT
  TAG_NAME,
  TAG_VALUE,
  OBJECT_DATABASE,
  OBJECT_SCHEMA,
  OBJECT_NAME,
  COLUMN_NAME
FROM SNOWFLAKE.ACCOUNT_USAGE.TAG_REFERENCES
WHERE OBJECT_DATABASE = 'TOWER_PEAKS_DEMO'
ORDER BY OBJECT_NAME, COLUMN_NAME;
*/

-- 4.5 Dynamic Table status queries (V2.5)
/*
-- Check all Dynamic Tables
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

-- Check refresh history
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
*/

-- 4.6 Access history query (V3)
/*
SELECT
  query_start_time,
  user_name,
  direct_objects_accessed,
  base_objects_accessed
FROM SNOWFLAKE.ACCOUNT_USAGE.ACCESS_HISTORY
WHERE ARRAY_CONTAINS('TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT'::VARIANT, base_objects_accessed)
ORDER BY query_start_time DESC
LIMIT 10;
*/

-- ============================================================================
-- CLEANUP (Run only when demo is complete)
-- ============================================================================
/*
USE ROLE ACCOUNTADMIN;
DROP DATABASE IF EXISTS TOWER_PEAKS_DEMO;
DROP WAREHOUSE IF EXISTS TOWER_PEAKS_WH;
DROP ROLE IF EXISTS TOWER_PEAKS_DEMO_ROLE;
DROP STORAGE INTEGRATION IF EXISTS TOWER_PEAKS_S3_INT;
*/

-- ============================================================================
-- END OF SETUP SCRIPT
-- ============================================================================
