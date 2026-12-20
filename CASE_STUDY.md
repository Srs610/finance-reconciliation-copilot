# Case Study: Finance Reconciliation Copilot

## Executive summary

Finance teams selling through multiple channels often reconcile orders, invoices, channel fees, refunds, settlements, and ERP postings manually. Errors are found late, usually during month-end close, creating revenue, cash, and audit risk.

I designed a portfolio prototype — **Finance Reconciliation Copilot** — to simulate this environment with synthetic data and demonstrate how a Technical PM / Business Analyst can define controls, requirements, data definitions, UAT, dashboard KPIs, and a Finance exception workbench.

## Problem

For every online sale, five records should agree:

1. Order: what customer bought
2. Invoice: what company billed
3. Channel fee: commission deducted by marketplace/partner
4. Settlement: final money received
5. ERP posting: finance entry recorded in GL/AP/AR

When these do not match, Finance spends time investigating spreadsheets instead of closing books confidently.

## Users and stakeholders

- Finance / Accounting: owns reconciliation, journal corrections, month-end close
- Order Management: owns order accuracy and channel operations
- Channel Operations: owns marketplace fees, refunds, settlement files
- ERP IT: owns integrations, posting logic, data quality
- Internal Controls / Audit: owns evidence, approval, traceability

## AS-IS process

```text
Channel settlement files + ERP reports
  -> Manual Excel matching
  -> Email follow-ups
  -> Late exception discovery
  -> Month-end adjustments
```

Pain points: manual effort, inconsistent definitions, weak prioritization, late detection, limited audit evidence.

## TO-BE process

```text
Orders + Invoices + Settlements + ERP postings
  -> Automated controls by order_id
  -> Severity/exposure scoring
  -> Dashboard + exception workbench
  -> Finance approval and correction
  -> KPI monitoring
```

## Data design

Synthetic data simulates 2,000 orders across 4 channels and 3 company codes.

| Dataset | Purpose |
|---|---|
| Orders | Gross amount, discount, tax, shipping, refund, expected fee, expected settlement |
| Invoices | Billing evidence and company code |
| Settlements | Actual fee, refund, actual settlement, settlement date |
| ERP postings | AR, Revenue, Channel Fee Expense, Cash/Settlement Clearing |
| Ground truth | Intentionally injected exceptions for validation |

## Control design

Expected settlement formula:

```text
Gross - Discount - Expected channel fee - Refund + Shipping
```

Seven controls detect missing invoice, duplicate posting, fee mismatch, refund not in ERP, late settlement, company-code mismatch, and amount variance.

Each exception includes root cause, severity, exposure, evidence, recommended action, and plain-English explanation.

## Results

- 2,000 orders analyzed
- 240 exceptions detected
- 12.0% exception rate
- $31,673.23 exposure needing review
- 14 Critical/High exceptions
- 100% detection against injected ground truth
- 0 false positives in controlled synthetic test

Important: exposure is not savings. Detection coverage is high because ground truth was known in synthetic data. Production performance would require monitoring precision, recall, false positives, and Finance feedback.

## Example exception

**ORD-101014 — Missing Invoice**

- Order amount: $1,711.51
- Settlement received: $1,667.15
- Invoice found: none
- Expected invoice amount: $1,855.42
- Severity: High
- Recommended action: Create/attach invoice and hold revenue recognition review until billing evidence is complete.

## My role

As Technical PM / Business Analyst, I focused on:

- problem definition and scope
- stakeholder and AS-IS/TO-BE analysis
- requirements, user stories, acceptance criteria
- finance control rules
- data dictionary and lineage
- dashboard KPI design
- UAT scenarios
- RAID and roadmap
- honest prototype limitations

## Business value if productionized

- Earlier exception detection before month-end close
- Reduced manual reconciliation effort
- Better revenue and cash accuracy
- Prioritized Finance worklist by severity/exposure
- Stronger audit evidence and approval trail
- Channel-level insight into fee/refund/data-quality issues

## Limitations

- Synthetic data only
- No live ERP/channel API integration
- Static fee-rate assumptions
- LLM explanation is templated in prototype
- No workflow/approval system yet

## Roadmap

1. Connect ERP and channel settlement sources.
2. Add exception ownership, SLA, comments, approval workflow.
3. Add LLM summaries with human-in-the-loop approval.
4. Monitor precision/recall, false positives, aging, repeat root causes.
5. Integrate correction proposals with ERP journal workflow after Finance approval.
