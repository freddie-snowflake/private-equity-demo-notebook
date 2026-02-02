# Prerequisites

Before running the Tower Peaks Capital walkthrough in Snowflake, ensure you have the following:

---

## 1. Snowflake Account Requirements

| Requirement | Details |
|-------------|---------|
| **Role** | ACCOUNTADMIN access (for initial setup cells) |
| **Edition** | Standard or higher |
| **AI Features** | AI_EXTRACT availability (Cortex AI) |

---

## 2. Data Files

Ensure these files are available to upload during the walkthrough:

```
data/
├── deal_sheets/
│   ├── deal_sheet_v1.csv      # Initial portfolio data (8 companies)
│   └── deal_sheet_v2.csv      # Updated data (Nordic Wind IRR change)
└── documents/
    ├── fund_performance_report_q4_2025.pdf   # Q4 performance with ESG metrics
    └── sample_lpa_excerpt.pdf                # Legal agreement excerpt
```

These files will be uploaded to Snowflake internal stages via the Snowsight UI at marked pause points in the notebook.

---

## 3. Notebook Import Requirements

When importing the notebook into Snowsight, you'll need to specify:

| Setting | Recommendation |
|---------|----------------|
| **Database** | Any existing database (e.g., `SNOWFLAKE_SAMPLE_DATA`) |
| **Schema** | Any existing schema (e.g., `PUBLIC`) |
| **Notebook Warehouse** | Any active warehouse (e.g., `COMPUTE_WH`) |

> **Note:** These are just for the notebook container itself. The walkthrough creates its own `TOWER_PEAKS_DEMO` database and `TOWER_PEAKS_WH` warehouse during setup.

---

## 4. Estimated Time

| Section | Duration |
|---------|----------|
| Section A: Setup | 5-10 minutes |
| Part 1: Data Ingestion | 10-15 minutes |
| Part 2: AI Document Extraction | 15-20 minutes |
| Part 3: Dynamic Tables | 10-15 minutes |
| Section C: Cleanup | 2 minutes |
| **Total** | **45-60 minutes** |

---

## Quick Verification Checklist

- [ ] ACCOUNTADMIN role access confirmed
- [ ] All 4 data files downloaded and ready to upload
- [ ] Database, schema, and warehouse identified for notebook import
- [ ] Logged into Snowsight

---

## Getting Started

1. Log into **Snowsight**
2. Navigate to **Projects → Notebooks**
3. Click **+ Notebook** → **Import .ipynb file**
4. Select `notebooks/Tower Peaks Notebook.ipynb`
5. Choose database, schema, and warehouse for notebook location
6. Run the cells sequentially, pausing to upload files when prompted

---

## Troubleshooting

### AI_EXTRACT Not Available
The notebook enables cross-region inference automatically:
```sql
ALTER ACCOUNT SET CORTEX_ENABLED_CROSS_REGION = 'ANY_REGION';
```
If AI_EXTRACT still fails, check that Cortex AI is enabled for your account.

### Cells Display as Python Instead of SQL
The notebook file contains correct SQL metadata. If cells appear as Python after import:
1. Delete the imported notebook
2. Re-import the `.ipynb` file
3. Verify cells show "SQL" in the cell type indicator

### Permission Errors
Ensure you have ACCOUNTADMIN role. Run this in a worksheet:
```sql
USE ROLE ACCOUNTADMIN;
SELECT CURRENT_ROLE();
```

### Dynamic Tables Show Empty Results
Dynamic Tables refresh automatically, but you can trigger immediate refresh:
```sql
ALTER DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_DEAL_METRICS REFRESH;
ALTER DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_PORTFOLIO_KPIS REFRESH;
ALTER DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_SECTOR_BREAKDOWN REFRESH;
ALTER DYNAMIC TABLE TOWER_PEAKS_DEMO.ANALYTICS.DT_FUND_OVERVIEW REFRESH;
```
Wait 10 seconds after refresh, then re-query.

### File Upload Issues
If files don't appear after upload:
1. Navigate to the stage in Snowsight
2. Click the refresh icon
3. Run `LIST @STAGE_NAME;` to verify

---

## Ready to Start

Once all prerequisites are met, import the notebook and run the cells sequentially. The notebook includes explanatory markdown cells and pause points for file uploads.
