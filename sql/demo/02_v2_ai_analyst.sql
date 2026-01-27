/*
=============================================================================
VIGNETTE 2: AI ANALYST (AI_EXTRACT)
"The Two-Week Problem Solved"
=============================================================================
Duration: 12-15 minutes
Target Audience: Investment Team / Simon
Value Wedge: High - Addresses "two weeks to summarize documents"

KEY INTEGRATION: Extracted data is PERSISTED and flows into Dynamic Tables
=============================================================================
*/

USE ROLE TOWER_PEAKS_DEMO_ROLE;
USE WAREHOUSE TOWER_PEAKS_WH;
USE SCHEMA TOWER_PEAKS_DEMO.DOCUMENTS;

-- ============================================================================
-- TELL #1 - Set the Stage (2 min)
-- ============================================================================
/*
"You mentioned an analyst spends two weeks reading documents to summarize them. 
That's expensive and slow - 80 hours per deal on low-value reading.

What if you could 'hire' an AI agent to read every legal doc in SharePoint 
and give you a table of answers instantly - and have those answers flow 
directly into your analytics pipeline?"
*/

-- ============================================================================
-- SHOW - Live Demonstration (10-12 min)
-- ============================================================================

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

-- ============================================================================
-- FUND PERFORMANCE REPORT EXTRACTION
-- ============================================================================

-- DEMO STEP 2: Live extraction from Fund Performance Report
/*
TALKING POINT: "Watch this - I'm going to ask questions in plain English,
no model training, no configuration."
*/

SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 'fund_performance_report_q4_2025.pdf'),
  responseFormat => {
    'committed_capital': 'What is the total committed capital of the fund? Return just the number.',
    'net_irr': 'What is the Net Internal Rate of Return (IRR)? Return just the number.',
    'nav': 'What is the Net Asset Value? Return just the number.',
    'sfdr_article': 'What SFDR article is this fund classified under?',
    'carbon_footprint': 'What is the carbon footprint per EUR million invested? Return just the number.',
    'ghg_emissions': 'What are the total GHG emissions in tCO2e? Return just the number.',
    'taxonomy_aligned_pct': 'What percentage is EU Taxonomy aligned? Return just the number.'
  }
):response AS extracted_fund_data;

-- DEMO STEP 3: PERSIST the extracted data (THE KEY MOMENT)
/*
TALKING POINT: "But here's the real power - we're not just viewing this data,
we're storing it. This flows directly into our analytics pipeline."
*/

INSERT INTO TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTED_FUND_REPORTS (
    file_name,
    committed_capital_eur,
    net_irr_pct,
    nav_eur,
    sfdr_article,
    carbon_footprint_per_eur_m,
    total_ghg_emissions_tco2e,
    taxonomy_aligned_pct
)
SELECT
    'fund_performance_report_q4_2025.pdf',
    TRY_CAST(response:committed_capital::STRING AS NUMBER),
    TRY_CAST(response:net_irr::STRING AS NUMBER),
    TRY_CAST(response:nav::STRING AS NUMBER),
    response:sfdr_article::STRING,
    TRY_CAST(response:carbon_footprint::STRING AS NUMBER),
    TRY_CAST(response:ghg_emissions::STRING AS NUMBER),
    TRY_CAST(response:taxonomy_aligned_pct::STRING AS NUMBER)
FROM (
    SELECT AI_EXTRACT(
      file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 'fund_performance_report_q4_2025.pdf'),
      responseFormat => {
        'committed_capital': 'What is the total committed capital of the fund? Return just the number.',
        'net_irr': 'What is the Net Internal Rate of Return (IRR)? Return just the number.',
        'nav': 'What is the Net Asset Value? Return just the number.',
        'sfdr_article': 'What SFDR article is this fund classified under?',
        'carbon_footprint': 'What is the carbon footprint per EUR million invested? Return just the number.',
        'ghg_emissions': 'What are the total GHG emissions in tCO2e? Return just the number.',
        'taxonomy_aligned_pct': 'What percentage is EU Taxonomy aligned? Return just the number.'
      }
    ) AS response
);

-- Verify data was stored
SELECT * FROM TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTED_FUND_REPORTS;

-- ============================================================================
-- LPA CONTRACT EXTRACTION
-- ============================================================================

-- DEMO STEP 4: Extract from LPA (Legal Contract)
/*
TALKING POINT: "Now the legal docs - these are the ones that take
lawyers hours to review. Let's ask about the commercial terms."
*/

SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 'sample_lpa_excerpt.pdf'),
  responseFormat => {
    'management_fee': 'What is the management fee percentage during the investment period? Return just the number.',
    'carried_interest': 'What is the carried interest percentage? Return just the number.',
    'hurdle_rate': 'What is the preferred return or hurdle rate percentage? Return just the number.',
    'key_persons': 'Who are the Key Persons named in the agreement? Return as a list.'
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
    'esg_exclusions': 'List all activities on the ESG exclusion list that the fund cannot invest in. Return as a JSON array.'
  }
):response:esg_exclusions AS esg_exclusion_list;

-- DEMO STEP 6: PERSIST the LPA terms
/*
TALKING POINT: "Same thing here - we store the LPA terms for compliance tracking."
*/

INSERT INTO TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTED_LPA_TERMS (
    file_name,
    management_fee_pct,
    carried_interest_pct,
    hurdle_rate_pct,
    key_persons,
    esg_exclusions
)
SELECT
    'sample_lpa_excerpt.pdf',
    TRY_CAST(response:management_fee::STRING AS NUMBER),
    TRY_CAST(response:carried_interest::STRING AS NUMBER),
    TRY_CAST(response:hurdle_rate::STRING AS NUMBER),
    TRY_PARSE_JSON(response:key_persons::STRING),
    TRY_PARSE_JSON(response:esg_exclusions::STRING)
FROM (
    SELECT AI_EXTRACT(
      file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 'sample_lpa_excerpt.pdf'),
      responseFormat => {
        'management_fee': 'What is the management fee percentage during the investment period? Return just the number.',
        'carried_interest': 'What is the carried interest percentage? Return just the number.',
        'hurdle_rate': 'What is the preferred return or hurdle rate percentage? Return just the number.',
        'key_persons': 'Who are the Key Persons named in the agreement? Return as a JSON array of names.',
        'esg_exclusions': 'List all activities on the ESG exclusion list. Return as a JSON array.'
      }
    ) AS response
);

-- Verify LPA data was stored
SELECT * FROM TOWER_PEAKS_DEMO.DOCUMENTS.EXTRACTED_LPA_TERMS;

-- ============================================================================
-- SHOW THE INTEGRATION (TRANSITION TO V2.5)
-- ============================================================================

-- DEMO STEP 7: Preview how this flows into Dynamic Tables
/*
TALKING POINT: "Now here's where it gets powerful - this extracted data 
automatically flows into our Dynamic Tables. Structured deal data PLUS 
unstructured document insights, unified in one analytics layer."
*/

SELECT 
    deal_committed_mm,
    deal_avg_irr,
    sfdr_article,
    carbon_footprint_per_eur_m,
    taxonomy_aligned_pct,
    source_document
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_FUND_OVERVIEW;

-- ============================================================================
-- TELL #2 - Reinforce Value (2 min)
-- ============================================================================
/*
"Reduction of research time from 2 weeks to minutes. But more importantly - 
this isn't just a one-time extraction. The data is PERSISTED and flows into 
your analytics pipeline automatically.

Structured data from Excel + Unstructured insights from PDFs = Complete picture.

And critically - this is native, governed, and secure. No data leaves your 
perimeter to go to OpenAI APIs."

AUDIENCE ENGAGEMENT:
"Imagine pointing this at your entire SharePoint history. What insights 
are you currently missing?"
*/
