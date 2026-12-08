# Automated Cash & Bank Reconciliation Pipeline

An end-to-end **Capital Markets & Financial Operations Control** project that automates daily bank-to-ledger reconciliation, classifies settlement breaks, quantifies financial exposure, and prioritizes exceptions for operations analysts.

Built using **Python (Pandas)** for defensive ETL data standardization, **MS SQL Server (T-SQL)** for full-outer-join matching and break categorization, and **Microsoft Power BI** & **Google Looker Studio** for executive reporting and exception triage.

---

## Executive Summary & Key Metrics (Q1 2024)

Across **562 reconciled transaction records** spanning January–March 2024:

| Operational KPI | Value | Business & Control Insight |
| :--- | :--- | :--- |
| **Total Reconciled Records** | **562** | Combined universe across external bank statements and internal GL entries |
| **Straight-Through Match Rate** | **44.66%** (251) | Transactions matching cleanly on reference ID, settlement date, and exact amount |
| **Total Unresolved Breaks** | **311** (55.34%) | Exceptions isolated and routed to the operations investigation queue |
| **Total Break Exposure** | **$192,714.05** | Gross dollar value at risk across all open reconciliation breaks |
| **Unmatched Single-Sided Items** | **141** | Missing entries across bank (`60`) and internal ledger (`81`) systems |
| **Avg. Settlement Lag (Timing Breaks)** | **1.89 Days** | Mean clearing delay across `106` date-mismatched transactions |

---

## Dashboard Previews

### 1. Executive Control Overview (Power BI)
Monitors overall straight-through processing (STP) health, break exposure concentration by exception category, monthly break trends, and exposure across transaction flows (`Credit`, `Debit`, `Journal_Entry`, `Transfer`).

![Executive Reconciliation Summary](5.%20Images/page_1_executive_summary.png)

### 2. Prioritized Exception Queue & Triage (Power BI)
Provides operations analysts with severity KPIs (`Average Break Exposure`, `Max Single Break`, `Unmatched Transactions`, `Avg Settlement Lag`) and a transaction-level worklist excluding matched items (`recon_status <> 'Matched'`), sorted by dollar exposure descending.

![Exception Queue & Break Investigation](5.%20Images/page_2_exception_queue.png)

---

## Exception Taxonomy & Financial Exposure Breakdown

The SQL reconciliation engine (`vw_bank_ledger_reconciliation`) classifies every record into six deterministic states:

| Reconciliation Status               | Record Count | Share of Volume | Exposure ($) | Operational Root Cause & Triage Action |
| :---                                | :---:        | :---: | :---: | :--- |
| **Matched**                         | 251          | 44.66% | $0.00 | Clean match on `reconciliation_ref`, date, and amount |
| **Break -Timing / Date Mismatch**   | 106          | 18.86% | ~$73,422 | Amounts match, but bank clearing lags ledger posting by 1–3 days |
| **Break -Unmatched in Ledger**      | 81           | 14.41% | ~$68,610 | Cleared on bank statement but unrecorded in internal GL; requires journal posting |
| **Break -Unmatched in Bank**        | 60           | 10.68% | ~$50,672 | Recorded in internal GL (predominantly `Journal_Entry`) but pending bank settlement |
| **Break -Minor Rounding (<= 0.01)** | 48           | 8.54% | ~$0.48 | Sub-cent FX/fee variance; eligible for automated write-off rules | 
| **Break - Amount Discrepancy**      | 16           | 2.85% | ~$10 | Reference and date align, but posted dollar amounts differ; requires counterparty review |

---

## Technical Architecture & Pipeline Workflow

```text
Raw Bank & Ledger CSVs
        │
        ▼
┌───────────────────────────────────────┐
│  1. Python ETL (Pandas)               │  • Standardizes mixed date formats & trims reference prefixes
│  Python/bank_ledger_etl_cleaning.ipynb│  • Enforces numeric precision & flags duplicate references
└───────────────┬───────────────────────┘
                │
                ▼
┌────────────────────────────────────────┐
│  2. MS SQL Server (T-SQL)              │  • FULL OUTER JOIN preserves unmatched breaks on both sides
│  SQL/01_create_reconciliation_view.sql │  • COALESCE bridges missing dates/refs; DATEDIFF tracks lag
│     02_reconciliation_summary_check.sql│  
└───────────────┬────────────────────────┘
                │
                ▼
┌───────────────────────────────┐
│  3. BI & Exception Reporting  │  • Power BI (.pbix) & Looker Studio interactive dashboards
│  dashboard/                   │  • DAX measures for Match Rate %, Exposure, & Settlement Lag
└───────────────────────────────┘

## Repository Structure

```text
Automated Cash & Bank Reconciliation Pipeline/
├── 1. data/                        # Raw inputs, cleaned CSVs, and final reconciled output
│   ├── Cleaned/
│   │   ├── clean_bank.csv
│   │   └── clean_ledger.csv
│   ├── Raw/
│   │   ├── bank_statement.csv
│   │   └── ledger_transactions.csv
│   └── vw_bank_ledger_reconciliation.csv
├── 2. Python/                      # Python (Pandas) data standardization & cleaning notebook
│   └── bank_ledger_etl_cleaning.ipynb
├── 3. SQL/                         # MS SQL Server (T-SQL) reconciliation view & KPI audit scripts
│   ├── 01_create_reconciliation_view.sql
│   └── 02_reconciliation_summary_check.sql
├── 4. Power BI/                    # Interactive Power BI Desktop (.pbix) dashboard
│   └── bank_ledger_reconciliation.pbix
├── 5. Images/                      # Dashboard screenshots for GitHub README & Upwork portfolio
│   ├── page_1_executive_summary.png
│   └── page_2_exception_queue.png
└── 6. README.md                    # Project overview, metrics, architecture & run guide
