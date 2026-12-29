# Prescription Prior Authorization Analytics
**Exploratory analysis of public health plan PA data, plus a case-level KPI framework for ePA, automation and turnaround SLAs**

Author: Brian Grant

**Interactive Tableau dashboards:** [View on Tableau Public](https://public.tableau.com/views/PrescriptionPriorAuthorizationAnalytics/RealData) (two tabs: *Real Data* and *KPI Framework*)

## Overview
Prior authorization (PA) helps pharmacy benefit managers and health plans control drug cost and confirm clinical appropriateness, but it also delays care and creates administrative work. This project looks at PA from two angles:

1. **What public data shows.** Real prescription PA filings from Washington State health plans (2022–2024): which drugs drive volume, how often they are approved, and how quickly carriers respond.
2. **How I would measure operations.** The public data is aggregated, so I built a 50,000-row **simulated** case-level dataset seeded from the real drug mix, then designed KPIs in Python and SQL for electronic PA (ePA) adoption, touchless auto-approval and turnaround SLAs.

## Data
| File | Description |
|---|---|
| `data/export.csv` | [Health Plan Prior Authorization Data](https://catalog.data.gov/dataset/health-plan-prior-authorization-data), Washington State Office of the Insurance Commissioner via data.gov. De-identified carriers, aggregated by code. |
| `data/rx_pa_volume_clean.csv` | Cleaned prescription-drug volume table created by Notebook 1. |
| `data/pa_intake_logs.csv` | **Simulated** 50,000-case intake log created by Notebook 2. Not real patient or plan data. |

## Key findings from the real data (Notebook 1)
- **GLP-1s dominate.** GLP-1 drugs are about **48%** of reported prescription PA volume; semaglutide alone is about 28%.
- **Rapid growth.** Semaglutide requests rose from 810 (2022) to 14,930 (2024), though the number of carriers reporting it also rose from 4 to 14.
- **Approval rates split by drug type.** Specialty biologics are usually approved (adalimumab 85%, dupilumab 74%); GLP-1s much less often (semaglutide 47%, tirzepatide 38%), and weight-management GLP-1s least (18–23%).
- **Response times.** Volume-weighted averages are about 10 hours (expedited) and 59 hours (standard). 14 of 15 carriers average under 72 hours for standard requests; one carrier averages about 242 hours.
- **Overturns.** Several codes are almost always approved after an initial denial, signalling criteria that may create avoidable rework.

![GLP-1 volume and carrier response time](visuals/glp1_volume_and_carrier_tat.png)

## KPI framework on simulated data (Notebook 2)
Channel, automation and timing values are generated from documented assumptions (for example, ~72% ePA share, anchored to AHIP's December 2026 report on electronic PA submissions). The results illustrate what the metrics reveal, not measured facts.
- **Two touchless rates** (auto-approvals ÷ all cases vs. ÷ ePA cases) separate channel adoption from clinical-rule automation.
- **P90 turnaround** alongside the median shows tail risk the median hides.
- **Breach concentration** (SQL window function) shows which queues hold the most SLA misses, not just the highest rates. In the simulation, fax and phone are ~26% of volume but ~90% of breaches.
- **Validation:** simulated rates are checked against their assumptions, and SQL results are reconciled with pandas.

![Workflow mix and turnaround](visuals/epa_channel_mix_and_workflow_tat.png)

## Tableau dashboards
The key results are also published as two interactive dashboards on [Tableau Public](https://public.tableau.com/views/PrescriptionPriorAuthorizationAnalytics/RealData):
- **Real Data:** headline KPIs (total requests, GLP-1 share, weighted approval rate, average standard response), top 10 drugs by PA volume, GLP-1 vs. biologic volume trend, approval rate by drug category, and average response time by carrier against the 72-hour benchmark.
- **KPI Framework (simulated):** ePA share, touchless rate (all cases and ePA only), SLA compliance, workflow mix by drug class, median vs. 90th-percentile turnaround by workflow path, and share of volume vs. share of SLA breaches.

Rates and response times use volume-weighted calculated fields, and the dashboard figures match the notebook results.

## Repository structure
```
├── notebooks/
│   ├── 01_rx_prior_auth_eda.ipynb             # Real data: cleaning, analysis, charts
│   └── 02_simulated_pa_intake_analysis.ipynb  # Simulation, KPIs, SQL, SLA drill-down
├── sql/
│   └── pa_kpi_queries.sql                     # KPI queries (CTEs, window functions, NULLIF)
├── data/                                      # Source, cleaned and simulated data
├── visuals/                                   # Charts saved by the notebooks
└── requirements.txt
```

## How to run
```bash
pip install -r requirements.txt
```
Open the notebooks from the `notebooks/` folder and run Notebook 1, then Notebook 2.

**Tools:** Python (pandas, NumPy, matplotlib, seaborn), SQL (SQLite), Jupyter, Tableau.

## Limitations
- The public data lists only each carrier's top codes and covers Washington State plans only.
- Carrier participation changes by year, so trends partly reflect who reported.
- The 24h/72h lines are Medicare Part D drug-decision standards used as a reference; commercial plans may follow different state rules.
- Notebook 2 results come from simulated data and should be read as a demonstration of method.

## Next steps with real intake data
- Replace the simulated file with real case-level logs; the KPI code and SQL run unchanged.
- Target high-volume fax prescribers for ePA onboarding.
- Review high-overturn drugs with clinical pharmacists for criteria that could be auto-approved.
