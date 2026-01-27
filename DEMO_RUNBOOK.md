# Tower Peaks Capital - Snowflake Demo Runbook

## Demo Overview

| Item | Details |
|------|---------|
| **Customer** | Tower Peaks Capital |
| **Attendees** | Simon Knowles (Architect), CFO, Investment Team |
| **Duration** | 50-65 minutes |
| **Edition Required** | Enterprise (for full lineage/tagging features) |

## Architecture Overview

```
┌─────────────┐     ┌───────────┐     ┌─────────────────────┐
│   S3 Bucket │────▶│ Snowpipe  │────▶│ RAW_DEAL_SHEETS     │
│  (CSV drop) │     │ (auto)    │     │ (all versions)      │
└─────────────┘     └───────────┘     └──────────┬──────────┘
                                                  │
                                                  ▼
                                      ┌─────────────────────┐
                                      │ DT_DEAL_METRICS     │
                                      │ (deduplicated)      │
                                      └──────────┬──────────┘
                                                  │
                         ┌────────────────────────┼────────────────────────┐
                         ▼                        ▼                        ▼
              ┌─────────────────┐     ┌─────────────────────┐   ┌─────────────────┐
              │ DT_PORTFOLIO_   │     │ DT_SECTOR_          │   │ SFDR_REPORT_    │
              │ KPIS            │     │ BREAKDOWN           │   │ SUMMARY (view)  │
              └─────────────────┘     └─────────────────────┘   └─────────────────┘
```

**Key Point:** Dynamic Tables handle deduplication automatically using `QUALIFY ROW_NUMBER()` - no Streams or Tasks needed.

---

## Pre-Demo Checklist (Day Before)

- [ ] Run `sql/01_snowflake_setup.sql` as ACCOUNTADMIN
- [ ] Verify `TOWER_PEAKS_DEMO` database exists
- [ ] Verify Dynamic Tables are ACTIVE: `SHOW DYNAMIC TABLES IN SCHEMA TOWER_PEAKS_DEMO.ANALYTICS;`
- [ ] Upload `data/documents/*.pdf` to `PDF_STAGE` via Snowsight
- [ ] Test AI_EXTRACT queries work (check cross-region inference if needed)
- [ ] Verify S3 bucket is accessible and event notifications are configured
- [ ] Bookmark Snowsight tabs: Data, Worksheets, Activity

## Pre-Demo Reset (10 Minutes Before)

Run `sql/demo/RESET_FOR_DEMO.sql` which:
1. Truncates RAW_DEAL_SHEETS table
2. Refreshes Dynamic Tables (they'll show empty)
3. Clears internal landing stage
4. **Recreates Snowpipe** (clears load history so same files can be re-used)
5. Verifies everything is ready

```sql
-- Quick verification after reset
SELECT COUNT(*) FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS;  -- Should be 0
SELECT SYSTEM$PIPE_STATUS('TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_PIPE');  -- Should show RUNNING
```

---

## Vignette 1: Zero-Ops Ingestion Pipeline
**Duration:** 12-15 minutes  
**Script:** `sql/demo/01_v1_zero_ops_ingestion.sql`  
**Value Wedge:** High - Addresses "Team of One" constraint

### TELL #1 - Set the Stage (2 min)

> "Simon, you mentioned the 'September Cliff' - if you get sick, the data stops moving. You are the pipeline. One fat finger error in an Excel copy-paste can lead to reputational damage with LPs.
>
> Let me show you how to treat your 30 Excel templates as a live application. You save a file, Snowflake handles the rest. No servers to manage."

### SHOW - Live Demonstration (8-10 min)

#### Step 1: Show Empty State
```sql
SELECT COUNT(*) AS records_before 
FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS;
-- Should show 0
```

#### Step 2: Upload to S3
**[LIVE ACTION]**
1. Open AWS Console (or S3 client)
2. Navigate to `s3://tower-peaks-demo-fday/deal_sheets/`
3. Upload `deal_sheet_v1.csv`
4. Say: *"This is the new workflow - save a file, walk away"*

#### Step 3: Show Snowpipe Status (wait ~30 seconds)
```sql
SELECT SYSTEM$PIPE_STATUS('TOWER_PEAKS_DEMO.RAW.DEAL_SHEET_PIPE');
-- Look for "lastIngestedFilePath": "deal_sheet_v1.csv"
```

#### Step 4: The Reveal
```sql
SELECT deal_name, portfolio_company, sector, irr_pct AS irr, moic, status
FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS
ORDER BY irr_pct DESC;
```

> *"Look - 8 portfolio companies, already in Snowflake. No Python script. No cron job. No 2am pages."*

#### Step 5: The Update Scenario
**[LIVE ACTION]**
1. Show `deal_sheet_v2.csv` - point out Nordic Wind IRR: 18.5% → 24.7%
2. Upload to S3
3. Wait ~30 seconds

#### Step 6: Show Both Versions in Raw Table
```sql
SELECT deal_name, irr_pct, last_updated, _source_file
FROM TOWER_PEAKS_DEMO.RAW.RAW_DEAL_SHEETS
WHERE deal_name = 'Nordic Wind Holdings'
ORDER BY _loaded_at DESC;
```

> *"Both versions are here - we keep the full history."*

#### Step 7: Show Dynamic Table Has Latest Only
```sql
SELECT deal_name, irr_pct AS current_irr, last_updated
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS
WHERE deal_name = 'Nordic Wind Holdings';
```

> *"But the Dynamic Table automatically deduplicates - only the latest value. 24.7%."*

### TELL #2 - Reinforce Value (2 min)

> "You've automated the role of a junior data engineer. Unlike Databricks, no cluster to spin up. The workflow is: Simon saves a file → Snowpipe loads it → Dynamic Tables transform it → Dashboards update. All serverless."

**Audience Engagement:**
> "Simon, how much time do you currently spend validating that spreadsheet links updated correctly?"

---

## Vignette 2: AI Analyst (AI_EXTRACT)
**Duration:** 12-15 minutes  
**Script:** `sql/demo/02_v2_ai_analyst.sql`  
**Value Wedge:** High - Addresses "two weeks to summarize documents"

### TELL #1 - Set the Stage (2 min)

> "You mentioned an analyst spends two weeks reading documents to summarize them. That's expensive and slow - 80 hours per deal on low-value reading.
>
> What if you could 'hire' an AI agent to read every legal doc in SharePoint and give you a table of answers instantly?"

### SHOW - Live Demonstration (10-12 min)

#### Step 1: Show PDF Stage
```sql
LIST @TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE;
```

*Navigate to Snowsight → Data → PDF_STAGE to show the files visually*

#### Step 2: Fund Report Extraction
```sql
SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 
                  'fund_performance_report_q4_2025.pdf'),
  responseFormat => {
    'committed_capital': 'What is the total committed capital?',
    'net_irr': 'What is the net IRR?',
    'sfdr_article': 'What SFDR article is this fund classified under?',
    'carbon_footprint': 'What is the carbon footprint per EUR million?'
  }
):response AS fund_data;
```

> *"Watch this - I'm asking questions in plain English. No model training. No configuration."*

#### Step 3: LPA Contract Extraction (THE KEY MOMENT)
```sql
SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 
                  'sample_lpa_excerpt.pdf'),
  responseFormat => {
    'management_fee': 'What is the management fee during investment period?',
    'carried_interest': 'What is the carried interest percentage?',
    'hurdle_rate': 'What is the preferred return?',
    'key_persons': 'Who are the Key Persons?'
  }
):response AS lpa_terms;
```

> *"Look at this - it found '1.75%' buried in dense legal text. This would take a junior analyst 30 minutes just for one document."*

#### Step 4: ESG Exclusions (Compliance Demo)
```sql
SELECT AI_EXTRACT(
  file => TO_FILE('@TOWER_PEAKS_DEMO.DOCUMENTS.PDF_STAGE', 
                  'sample_lpa_excerpt.pdf'),
  responseFormat => {
    'exclusions': 'List all activities on the ESG exclusion list'
  }
):response:exclusions AS esg_exclusions;
```

> *"Nine exclusion categories, automatically extracted. For SFDR compliance, this is gold."*

### TELL #2 - Reinforce Value (2 min)

> "Reduction of research time from 2 weeks to minutes. This is the 'Force Multiplier' for your lean team. And critically - this is native, governed, and secure. No data leaves your perimeter to go to OpenAI APIs."

**Audience Engagement:**
> "Imagine pointing this at your entire SharePoint history. What insights are you currently missing?"

---

## Vignette 2.5: Dynamic Tables
**Duration:** 8-10 minutes  
**Script:** `sql/demo/03_v2_5_dynamic_tables.sql`  
**Value Wedge:** High - Zero orchestration, auto-refresh transformations

### TELL #1 - Transition from V2 (1 min)

> "We've ingested deal sheets and extracted insights from PDFs. Now, how do we transform this into BI-ready data?
>
> The old way: Write Python, schedule Airflow, manage dbt, fix failed jobs at 2am.
> The Snowflake way: Declare your transformation in SQL. Walk away."

### SHOW - Live Demonstration (6-8 min)

#### Step 1: Show Dynamic Tables Exist
```sql
SHOW DYNAMIC TABLES IN SCHEMA TOWER_PEAKS_DEMO.ANALYTICS;
```

> *"These are Dynamic Tables - declarative SQL transformations that Snowflake keeps automatically up-to-date. No Airflow DAG. No cron job."*

#### Step 2: Show Refresh Configuration
```sql
SELECT 
    name,
    refresh_mode,
    CONCAT(ROUND(target_lag_sec / 60, 0), ' minutes') AS target_freshness,
    scheduling_state,
    last_completed_refresh_state AS last_refresh_status
FROM TABLE(INFORMATION_SCHEMA.DYNAMIC_TABLES())
WHERE database_name = 'TOWER_PEAKS_DEMO'
  AND schema_name = 'ANALYTICS';
```

> *"See scheduling_state = ACTIVE? Snowflake is automatically monitoring upstream data and refreshing when needed."*

#### Step 3: Portfolio KPIs (BI-Ready Output)
```sql
SELECT 
    total_investments,
    active_investments,
    total_committed_capital_mm AS committed_mm,
    total_value_mm AS value_mm,
    portfolio_tvpi,
    avg_irr_pct,
    esg_alignment_pct
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS;
```

> *"This is what your Power BI or Tableau connects to. Clean, aggregated, ready for visualization."*

#### Step 4: Sector Breakdown (Drill-down)
```sql
SELECT 
    sector,
    investment_count,
    committed_capital_mm,
    avg_irr_pct,
    pct_of_portfolio || '%' AS allocation
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_SECTOR_BREAKDOWN
ORDER BY committed_capital_mm DESC;
```

> *"Investment committee drill-down ready. Which sectors are performing? Where's the concentration risk?"*

#### Step 5: THE CASCADE EFFECT (Key Moment)
```sql
-- Remember Nordic Wind's IRR update? It cascaded automatically.
SELECT deal_name, irr_pct, last_updated 
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS
WHERE deal_name = 'Nordic Wind Holdings';

-- Portfolio level automatically updated
SELECT avg_irr_pct, best_irr, last_refresh_ts
FROM TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS;
```

> *"The IRR change cascaded automatically. No intervention needed."*

### TELL #2 - Reinforce Value (1 min)

> "Zero orchestration. Declare your transformation in SQL, Snowflake handles the rest. No Airflow, no dbt scheduler, no 2am pages. And these Dynamic Tables show up in lineage - let's see that next."

**Audience Engagement:**
> "Simon, you mentioned spending nights and weekends fixing broken pipelines. How does it feel to see transformation that just... works?"

---

## Vignette 3: Audit Defense (Horizon Governance)
**Duration:** 10-12 minutes  
**Script:** `sql/demo/04_v3_audit_defense.sql`  
**Value Wedge:** Medium/High - Critical for Fund Launch

### TELL #1 - Set the Stage (2 min)

> "The reputational risk you mentioned is real. If an LP asks how you calculated an ESG metric, 'Excel formula' is not an acceptable answer. Risk of audit failure or greenwashing accusations could derail the fund raise.
>
> Let me show you a 'Black Box Recorder' for your data platform."

### SHOW - Live Demonstration (7-9 min)

#### Step 1: Show Tagged SFDR Report
```sql
SELECT * FROM TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT;
```

#### Step 2: Show Data Classification Tags
```sql
SELECT
  TAG_NAME,
  TAG_VALUE,
  COLUMN_NAME
FROM TABLE(
  INFORMATION_SCHEMA.TAG_REFERENCES(
    'TOWER_PEAKS_DEMO.REPORTING.SFDR_FINAL_REPORT',
    'TABLE'
  )
);
```

> *"Every piece of data is tagged - classification, retention period, ESG category. This IS your audit evidence."*

#### Step 3: Visual Lineage (THE KEY MOMENT)
**[LIVE ACTION IN SNOWSIGHT]**
1. Navigate to **Data → Databases → TOWER_PEAKS_DEMO → REPORTING**
2. Click on **SFDR_REPORT_SUMMARY** (the view)
3. Click **Lineage** tab
4. Show the FULL data flow:
   ```
   RAW_DEAL_SHEETS → DT_DEAL_METRICS → DT_PORTFOLIO_KPIS → SFDR_REPORT_SUMMARY
   ```

> *"See this? From Simon's Excel file, through the Dynamic Tables, all the way to the regulatory report. Complete traceability. This is what you show the auditor."*

#### Step 4: Access History
```sql
SELECT
  QUERY_START_TIME,
  USER_NAME,
  QUERY_TEXT
FROM SNOWFLAKE.ACCOUNT_USAGE.ACCESS_HISTORY
WHERE ARRAY_SIZE(FILTER(DIRECT_OBJECTS_ACCESSED, 
  obj -> obj:objectName::STRING LIKE '%SFDR%')) > 0
ORDER BY QUERY_START_TIME DESC
LIMIT 5;
```

> *"Every query, every user, timestamped and immutable. This is what you show the regulator."*

### TELL #2 - Reinforce Value (2 min)

> "Audit readiness. You're protecting the firm's reputation and ensuring the fund launches on schedule. And Horizon is built-in, not a bolted-on 3rd party tool you have to manage and pay for separately."

**Audience Engagement:**
> "Simon, does this level of traceability give you the confidence to sign off on the regulatory reports?"

---

## Closing & Next Steps (5 min)

### Summary

| Vignette | Pain Point | Solution | Business Impact |
|----------|------------|----------|-----------------|
| V1 | "September Cliff" - Simon is the pipeline | Snowpipe + Dynamic Tables | Automated ingestion & deduplication |
| V2 | 2 weeks to read documents | AI_EXTRACT | 80 hours → 5 minutes |
| V2.5 | Pipeline orchestration overhead | Dynamic Tables | Zero orchestration, auto-refresh |
| V3 | "Excel formula" audit answer | Horizon Governance | Audit-ready from day 1 |

### Differentiation Points

- **vs. Databricks:** No cluster management, no Spark expertise needed
- **vs. Custom Python:** No code to maintain, no servers to patch
- **vs. OpenAI API:** Data never leaves your security perimeter
- **vs. 3rd Party Governance:** Horizon is built-in, not bolted-on

### Call to Action

> "Let's discuss the Startup Program to get this live. Tower Peaks fits the profile perfectly - lean team, high-value use cases, clear ROI."

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Snowpipe not loading files | Check S3 event notifications; run `SELECT SYSTEM$PIPE_STATUS(...)` |
| Same file won't re-load | Snowpipe tracks history - recreate pipe or rename file |
| Dynamic Tables not refreshing | Check `scheduling_state` is ACTIVE; verify change tracking on source |
| AI_EXTRACT fails | Check cross-region inference: `ALTER ACCOUNT SET CORTEX_ENABLED_CROSS_REGION = 'ANY_REGION';` |
| Tags not visible | Ensure Enterprise edition; check `TAG_REFERENCES` view |
| Lineage not showing | Allow 30+ min for lineage to populate after first query |

---

## Files Reference

```
Tower Peaks Demo/
├── data/
│   ├── deal_sheets/
│   │   ├── deal_sheet_v1.csv        # Initial load (Nordic Wind IRR 18.5%)
│   │   └── deal_sheet_v2.csv        # Updated (Nordic Wind IRR 24.7%)
│   └── documents/
│       ├── fund_performance_report_q4_2025.pdf
│       └── sample_lpa_excerpt.pdf
├── sql/
│   ├── 01_snowflake_setup.sql       # Run once as ACCOUNTADMIN
│   └── demo/
│       ├── RESET_FOR_DEMO.sql       # Run before each demo
│       ├── 00_pre_demo_setup.sql    # Quick verification
│       ├── 01_v1_zero_ops_ingestion.sql
│       ├── 02_v2_ai_analyst.sql
│       ├── 03_v2_5_dynamic_tables.sql
│       ├── 04_v3_audit_defense.sql
│       └── 05_wrap_up.sql
└── aws/
    ├── trust-policy-snowflake.json  # IAM trust policy
    └── s3-event-notification.json   # S3 → SQS config
```
