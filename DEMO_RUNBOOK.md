# Tower Peaks Capital - Snowflake Walkthrough Guide

## Overview

This self-guided walkthrough demonstrates key Snowflake capabilities using a private equity fund scenario. You'll experience data ingestion, AI-powered document extraction, and auto-refreshing Dynamic Tables - all from a single Snowflake Notebook.

| Item | Details |
|------|---------|
| **Total Time** | 45-60 minutes |
| **Skill Level** | Beginner SQL |
| **Edition Required** | Standard or higher |
| **Infrastructure** | Internal Stages only (no AWS/Azure setup required) |

## What You'll Learn

| Part | Capability | Time |
|------|------------|------|
| **Setup** | Create warehouse, database, schemas, stages, and tables | 5-10 min |
| **Part 1** | **Data Ingestion** - Upload CSVs, load data, preserve audit history | 10-15 min |
| **Part 2** | **AI Document Extraction** - Extract structured data from PDFs | 15-20 min |
| **Part 3** | **Dynamic Tables** - Auto-refreshing transformations with data lineage | 10-15 min |
| **Cleanup** | Remove all demo objects | 2 min |

## Architecture

```
┌─────────────────┐     ┌───────────────┐     ┌─────────────────────┐
│  CSV Files      │────▶│ Internal      │────▶│ RAW_DEAL_SHEETS     │
│  (Deal Sheets)  │     │ Stage         │     │ (version history)   │
└─────────────────┘     └───────────────┘     └──────────┬──────────┘
                                                        │
┌─────────────────┐     ┌───────────────┐               │
│  PDF Documents  │────▶│ AI_EXTRACT    │───┐           │
│  (Reports/LPAs) │     │               │   │           │
└─────────────────┘     └───────────────┘   │           │
                                           ▼           ▼
                                   ┌─────────────────────────┐
                                   │    DYNAMIC TABLES       │
                                   │  • DT_DEAL_METRICS      │
                                   │  • DT_PORTFOLIO_KPIS    │
                                   │  • DT_SECTOR_BREAKDOWN  │
                                   │  • DT_FUND_OVERVIEW     │
                                   └─────────────────────────┘
```

---

## Getting Started

### Prerequisites

1. **Snowflake Account** - Standard edition or higher
2. **ACCOUNTADMIN Role** - Required for initial setup cells
3. **Snowflake Notebook** - Import the `.ipynb` file into Snowsight
4. **Sample Files** - Located in the `data/` folder:
   - `data/deal_sheets/deal_sheet_v1.csv`
   - `data/deal_sheets/deal_sheet_v2.csv`
   - `data/documents/fund_performance_report_q4_2025.pdf`
   - `data/documents/sample_lpa_excerpt.pdf`

### Setup Steps

1. **Import the notebook** into Snowflake:
   - Open Snowsight and navigate to **Projects → Notebooks**
   - Click **+ Notebook** → **Import .ipynb file**
   - Select `notebooks/Tower Peaks Notebook.ipynb`
   - Choose any database/schema for the notebook location (the notebook creates its own demo database)

2. **Run cells sequentially** - The notebook is organized into sections:
   - **Section A**: Setup (creates all infrastructure)
   - **Part 1**: Data Ingestion (pause to upload CSV files)
   - **Part 2**: AI Extraction (pause to upload PDF files)
   - **Part 3**: Dynamic Tables (explore data lineage)
   - **Section C**: Cleanup (removes all demo objects)

3. **Have sample files ready** - You'll upload them via Snowsight UI at marked pause points

---

## Walkthrough Details

### Section A: Initial Setup
**Cells 1-23**

Creates the complete demo environment:
- `TOWER_PEAKS_WH` - X-Small warehouse with auto-suspend
- `TOWER_PEAKS_DEMO` database with RAW, CURATED, ANALYTICS, DOCUMENTS schemas
- `TOWER_PEAKS_DEMO_ROLE` - Limited-privilege role for the walkthrough
- Internal stages for CSV and PDF uploads
- Target tables with change tracking enabled

**Key concepts explained:**
- Virtual warehouse cost optimization (AUTO_SUSPEND, AUTO_RESUME)
- Schema design patterns (RAW → CURATED → ANALYTICS)
- Cross-region inference for AI functions
- Security model and least-privilege access

### Part 1: Data Ingestion
**Cells 24-35**

You'll learn how to:
- Upload CSV files through Snowsight UI (no CLI needed)
- Load data using COPY INTO with metadata tracking
- Preserve full version history in raw tables
- See how `_loaded_at` and `_source_file` enable audit trails

**Key moment:** Upload two versions of the same deal sheet and see how the raw table preserves BOTH versions (16 rows total). Later, Dynamic Tables will deduplicate to show only the latest.

**Pause point:** Upload `deal_sheet_v1.csv` and `deal_sheet_v2.csv` when prompted.

### Part 2: AI Document Extraction
**Cells 36-48**

You'll learn how to:
- Use AI_EXTRACT to pull structured data from PDFs
- Ask questions in plain English and get tabular answers
- Handle AI output parsing with REGEXP_REPLACE and TRY_CAST
- Store extracted data for downstream analytics

**Key moment:** Extract management fees, carried interest, and ESG exclusions from a legal agreement in seconds - no manual data entry required.

**Pause point:** Upload `fund_performance_report_q4_2025.pdf` and `sample_lpa_excerpt.pdf` when prompted.

### Part 3: Dynamic Tables
**Cells 49-67**

You'll learn how to:
- Create declarative, auto-refreshing transformations
- Use QUALIFY ROW_NUMBER() for automatic deduplication
- Chain Dynamic Tables with automatic dependency management
- Visualize data lineage in Snowsight

**Key moment:** Navigate to the Data Lineage view and see the complete pipeline:
```
RAW_DEAL_SHEETS → DT_DEAL_METRICS → DT_PORTFOLIO_KPIS → DT_FUND_OVERVIEW
                                                     ↗
                    EXTRACTED_FUND_REPORTS ─────────┘
```

**Exploration step:** Click on DT_FUND_OVERVIEW in Snowsight and view the "Data Lineage" tab to see automatic dependency tracking.

### Section C: Cleanup
**Cells 68-73**

Removes all demo objects when you're finished:
- Suspends all Dynamic Tables
- Drops database, warehouse, and role
- Verifies complete cleanup

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| **Cells show as Python instead of SQL** | Re-import the notebook; the `.ipynb` file has correct metadata |
| **COPY INTO doesn't load file** | Check file pattern matches; verify file is in stage with `LIST @...` |
| **File won't re-load** | COPY tracks loaded files; truncate table and re-run, or use `FORCE = TRUE` |
| **Dynamic Tables show empty** | Run the manual refresh command, then re-query after 10 seconds |
| **AI_EXTRACT fails** | Verify cross-region inference is enabled (cell in Setup section) |
| **AI_EXTRACT returns NULL values** | The REGEXP_REPLACE pattern handles this; check raw AI output first |
| **Lineage not showing** | Allow a few minutes after creating Dynamic Tables for lineage to populate |
| **Can't upload files** | Verify your role has WRITE privilege on the stage |

---

## Files Reference

```
Tower Peaks Demo Internal Stage/
├── data/
│   ├── deal_sheets/
│   │   ├── deal_sheet_v1.csv              # Initial portfolio (8 companies)
│   │   └── deal_sheet_v2.csv              # Updated data (Nordic Wind IRR: 18.5% → 24.7%)
│   └── documents/
│       ├── fund_performance_report_q4_2025.pdf   # Q4 report with ESG metrics
│       └── sample_lpa_excerpt.pdf                # Legal agreement excerpt
├── notebooks/
│   └── Tower Peaks Notebook.ipynb         # Main walkthrough notebook
├── PREREQUISITES.md                       # Snowflake Notebook setup guide
└── DEMO_RUNBOOK.md                        # This file
```

---

## Next Steps After the Walkthrough

1. **Try with your own data** - Replace sample files with your actual CSVs and PDFs
2. **Connect BI tools** - Point Tableau/Power BI at the Dynamic Tables
3. **Expand AI extractions** - Add questions specific to your document types
4. **Customize transformations** - Add metrics relevant to your business
5. **Explore further** - Try Time Travel, data sharing, or Snowpark

---

## Questions?

If you have questions about connecting to your data sources, scaling to more documents, security and compliance, or pricing, reach out to Freddie and Jared
