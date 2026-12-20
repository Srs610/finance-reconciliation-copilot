# Finance Reconciliation Copilot

**AI-assisted ERP settlement exception detection across orders, invoices, fees, refunds, settlements, and ERP postings.**

**By Srishti Shimpi — Technical Project Manager / Business Analyst (technical & functional)**

A portfolio prototype that simulates multi-channel order-to-cash settlement reconciliation across **orders, invoices, channel fees, refunds, settlements, and ERP GL/AP/AR postings**. It detects finance exceptions, explains evidence, prioritizes severity, and gives Finance a dashboard + Excel workbench for corrective action.

> **Honest scope:** This project uses synthetic data only. It is not a production ERP implementation, does not use confidential employer data, and does not claim real savings. The $31,673.23 below is **exposure needing review**, not confirmed loss or savings.

![Dashboard preview](assets/dashboard-preview.svg)

## Live dashboard

**[Open the live dashboard](https://srs610.github.io/finance-reconciliation-copilot/)** — no download needed, it opens in your browser.

## Demo results

| Metric | Result |
|---|---:|
| Orders analyzed | 2,000 |
| Channels | 4 |
| Company codes | 3 |
| ERP postings | 8,213 |
| Orders with issues | 240 |
| Exception rate | 12.0% |
| Exposure amount | $31,673.23 |
| Critical/High exceptions | 14 |
| Detection coverage vs injected ground truth | 100.0% |
| False positives | 0 |

## Business problem

When a company sells through marketplaces, direct web, and retail partners, Finance must reconcile:

```text
Order -> Invoice -> Channel fee -> Refund -> Settlement -> ERP postings
```

Manual Excel reconciliation finds errors late, often during month-end close. Typical issues include missing invoices, duplicate revenue postings, incorrect channel fees, refunds missing from ERP, late settlements, wrong company code, and unexplained settlement variances.

## Solution

The copilot connects records by `order_id`, calculates expected settlement, applies transparent finance controls, and creates a prioritized exception worklist with:

- root cause
- severity score
- exposure amount
- evidence
- recommended action
- plain-English explanation

### Core formula

```text
Expected settlement = Gross amount - Discount - Expected channel fee - Refund + Shipping fee
```

Channel fee assumptions used in the synthetic prototype:

| Channel | Expected fee rate |
|---|---:|
| Marketplace A | 15% |
| Marketplace B | 12% |
| Direct Web | 3% |
| Retail Partner | 8% |

## Exception controls

| Exception | Detection logic | Finance risk |
|---|---|---|
| Missing Invoice | Order has no invoice record | Incomplete billing/revenue evidence |
| Duplicate Posting | More than one Revenue posting for same order | Revenue overstated |
| Fee Mismatch | Actual channel fee differs from expected fee | Overpaid commission |
| Refund Not in ERP | Settlement refund exists but no ERP refund posting | Revenue/cash mismatch |
| Late Settlement | Settlement date - order date > 14 days | Cash-flow delay |
| Company Code Mismatch | Order company code != invoice company code | Wrong entity reporting |
| Amount Variance | Actual settlement differs after fee/refund explanation | Unexplained money difference |

## Where does the data come from?

The data is **synthetic**, created for this portfolio prototype. It simulates source systems that would exist in a real company:

| File | Simulates | Rows |
|---|---|---:|
| `data/raw/orders.csv` | Order management / marketplace orders | 2,000 |
| `data/raw/invoices.csv` | Billing / AR invoices | 1,960 |
| `data/raw/settlements.csv` | Marketplace/payment settlement files | 2,000 |
| `data/raw/erp_postings.csv` | ERP GL/AP/AR journal postings | 8,213 |
| `data/raw/ground_truth_exceptions.csv` | Intentionally injected test errors | 240 |
| `data/processed/exceptions.csv` | Copilot output worklist | 240 |
| `data/processed/kpi_summary.json` | Dashboard KPI summary | - |

In production, these would come from ERP APIs, order-management systems, marketplace settlement reports, payment gateways, and finance data warehouse tables.

## What happens to the data?

```text
Synthetic source data
  -> Join by order_id
  -> Calculate expected settlement
  -> Apply 7 finance controls
  -> Score severity and exposure
  -> Generate evidence + recommended action
  -> Dashboard / Excel workbench / SQL analysis
  -> Finance review and approval before correction
```

The frontend dashboard is a presentation layer. The real project value is the BA/TPM work behind it: problem definition, AS-IS/TO-BE process, requirements, control design, data dictionary, UAT, RAID, dashboard KPIs, and roadmap.

## Repository structure

```text
finance-reconciliation-copilot/
├── README.md
├── CASE_STUDY.md
├── DATA_FLOW.md
├── LINKEDIN_POST.md
├── assets/
│   └── dashboard-preview.png
├── data/
│   ├── raw/                 # synthetic source tables
│   └── processed/           # exception output + KPI JSON
├── docs/                    # charter, BRD/FRD, data dictionary, UAT/RAID/roadmap
├── excel/                   # Finance exception workbook
├── frontend/                # static HTML dashboard
├── sql/                     # SQL queries for controls and KPIs
└── src/                     # Python detection logic + Streamlit app
```

## How to run

### Option 1: View dashboard

Open:

```text
frontend/dashboard.html
```

### Option 2: Run detection logic

```bash
pip install -r src/requirements.txt
python src/detect_exceptions.py
```

This reads `data/raw/*.csv` and writes:

```text
data/processed/exceptions.csv
data/processed/kpi_summary.json
```

### Option 3: Run Streamlit app

```bash
pip install -r src/requirements.txt
streamlit run src/app_streamlit.py
```

### Option 4: Use SQL

CSV files are in `data/raw/` and `data/processed/`. SELECT queries run after CSVs are loaded into tables.

Easiest runnable SQLite flow from repo root:

```bash
sqlite3 erp_copilot.db < sql/load_sqlite.sql
sqlite3 erp_copilot.db < sql/queries_sqlite.sql
```

See `sql/HOW_SQL_GETS_DATA.md` for table mapping and DuckDB/PostgreSQL notes.

### Option 5: Excel workbench

Open:

```text
excel/Finance_Reconciliation_Copilot_Workbook.xlsx
```

## BA/TPM artifacts included

- Project charter with scope, stakeholders, AS-IS/TO-BE, success metrics
- BRD/FRD with business requirements, functional requirements, user stories, acceptance criteria
- Data dictionary and lineage
- UAT test cases
- RAID log
- Phased roadmap
- Case study and interview explanation guide

## Roadmap to production

1. **Phase 1:** Synthetic prototype and control validation.
2. **Phase 2:** Connect ERP, order management, marketplace settlement APIs/files.
3. **Phase 3:** Exception workflow with owner, SLA, approval, audit trail.
4. **Phase 4:** LLM explanation layer for summaries and next-action drafts, with human approval.
5. **Phase 5:** Monitoring for precision, recall, false positives, aging, and Finance feedback.

## Key design principle

Finance controls should be deterministic and auditable first. AI/LLM should explain and summarize exceptions, not directly post journal entries without human approval.

## Author

Srishti Shimpi — Technical Project Manager / Business Analyst focused on ERP finance systems, Salesforce, SQL/BI, process improvement, and AI automation.

## LinkedIn assets

- Friendly interactive dashboard: `frontend/dashboard.html`
- LinkedIn carousel PDF: `assets/linkedin-carousel/Finance_Reconciliation_Copilot_LinkedIn_Carousel.pdf`
- LinkedIn post copy: `LINKEDIN_POST.md`
