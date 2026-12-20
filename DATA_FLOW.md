# Data Flow and Architecture

## Simple answer

Yes, the dashboard is the frontend. But the project is not only frontend.

The full flow is:

```text
Synthetic source data
  -> Python/SQL control logic
  -> Exception output
  -> KPI summary
  -> Frontend dashboard + Excel workbench
  -> Finance review
```

## Source systems simulated

| Real-world source | Prototype file |
|---|---|
| Order management / marketplace orders | `data/raw/orders.csv` |
| Billing / AR system | `data/raw/invoices.csv` |
| Marketplace/payment settlement report | `data/raw/settlements.csv` |
| ERP GL/AP/AR postings | `data/raw/erp_postings.csv` |
| Test ground truth | `data/raw/ground_truth_exceptions.csv` |

## Processing steps

1. Load source CSVs.
2. Join records by `order_id`.
3. Calculate expected settlement.
4. Compare expected vs actual settlement.
5. Check invoice existence and company code.
6. Check ERP revenue/refund postings.
7. Check fee accuracy and settlement aging.
8. Assign root cause, severity, exposure, evidence, recommended action.
9. Export exception worklist and KPI JSON.
10. Present results in dashboard and Excel.

## Frontend

`frontend/dashboard.html` is a static dashboard showing KPI cards, root-cause chart, channel chart, and top priority exceptions.

`src/app_streamlit.py` is an optional interactive Python frontend.

## Backend / logic layer

`src/detect_exceptions.py` contains the control logic.

`sql/queries.sql` shows the same business logic in SQL for analysts who prefer warehouse queries.

## Production architecture

```text
ERP APIs + Order Management + Marketplace Settlement Files
  -> Data ingestion / warehouse staging
  -> Reconciliation control engine
  -> Exception queue with owner/SLA/approval
  -> Dashboard + alerts
  -> Finance-approved ERP correction workflow
  -> Monitoring and audit logs
```

## Human-in-the-loop principle

The system recommends actions. Finance approves corrections. AI should not directly post journal entries.
