# Clinical Operations & Readmission Analysis (SQL · PostgreSQL)

An end-to-end healthcare-data portfolio project: generate synthetic EHR data with
[Synthea](https://github.com/synthetichealth/synthea), load it into PostgreSQL 19, model a
typed clinical schema, and answer operational questions (readmissions, cost, length of stay,
polypharmacy, chronic-condition prevalence) with 25 analytical queries.

> All data is synthetic. No real patients are involved.

## Highlights

- **1,140 synthetic patients** (1,000 alive, 140 deceased) generated with a fixed seed for reproducibility.
- **865,368 observations**, **63,720 encounters**, **41,767 conditions**, **54,800 medications** loaded and typed.
- **30-day inpatient readmission rate: 17.6%** (184 readmissions after 1,043 discharges).
- Three-layer design: `raw` (CSV staging) → `clinical` (typed, keyed, indexed) → analytical queries.
- Techniques used: multi-table joins, CTEs, window functions (`LEAD`, `RANK`, `NTILE`, `ROW_NUMBER`, running totals),
  `FILTER`, `percentile_cont`, `LATERAL`/correlated `EXISTS`, conditional aggregation.

## Repository layout

```
medical-sql-portfolio/
├── synthea/                     # cloned Synthea generator (gitignored)
├── scripts/
│   └── load_raw.ps1             # loads every CSV into the raw schema
├── sql/
│   ├── 02_clinical_schema.sql   # typed schema, keys, indexes
│   ├── 03_queries.sql           # the 25 analytical queries
│   └── 03_queries_output.txt    # query results (generated)
├── dashboard_data.json          # aggregates used by the dashboard
├── dashboard.html               # self-contained dashboard (open in any browser)
└── README.md
```

## Dataset

Synthea (MITRE) simulates complete patient histories: demographics, encounters, diagnoses,
medications, observations, procedures, immunizations, providers and payers.

Generation command (seed fixes the population):

```powershell
.\run_synthea.bat -c portfolio.properties -p 1000 -s 12345
```

`portfolio.properties` enables CSV export and disables the FHIR/JSON exporters. The CSVs land in
`synthea/output/csv/` (18 files, ~850 MB).

## Schema

`raw` schema: one table per CSV, all columns `TEXT`, loaded with `COPY ... CSV HEADER` (empty strings → NULL).

`clinical` schema (typed):

| Table | Grain | Key relationships |
|---|---|---|
| `patients` | one row per patient | PK `id` (uuid) |
| `encounters` | one visit | FK → `patients`, `organizations`, `providers`, `payers` |
| `conditions` | one diagnosis | FK → `patients`, `encounters` |
| `medications` | one prescription | FK → `patients`, `encounters`, `payers` |
| `observations` | one lab/vital | FK → `patients`, `encounters`; `value_num` parsed numeric |
| `procedures` | one procedure | FK → `patients`, `encounters` |
| `immunizations` | one vaccine | FK → `patients`, `encounters` |
| `organizations`, `providers`, `payers` | reference data | PK `id` |

Indexes cover every foreign key plus `encounters.start_time`, `encounters.encounterclass`,
`observations.code` and `observations.observed_at`.

## Queries (25)

1. Patient panel by age band and gender
2. Encounter volume and cost by year/class
3. Top 10 encounter reasons
4. Overall 30-day readmission rate
5. Readmission rate by index-stay reason
6. Length of stay by class (avg/median)
7. ED visits admitted within 24 h
8. Cost profile and payer coverage by class
9. Top 10 most expensive patients (`RANK`)
10. Payer mix (window share)
11. Polypharmacy distribution
12. Readmission by medication burden
13. Latest HbA1c categories (`ROW_NUMBER`)
14. Latest BMI categories
15. Hypertension prevalence by age band
16. Immunization coverage by age band
17. Most common condition pairs (self-join)
18. Encounters per patient-year, running total
19. Median gap between encounters (`LAG` + `percentile_cont`)
20. Mortality by age band, days from last visit to death
21. Provider workload ranking
22. Procedures associated with readmitted patients
23. Observation volume by category/year
24. Cost outliers, top 5% (`NTILE`)
25. Top 10 medications by total cost

Run them all:

```powershell
psql -U postgres -h localhost -d medical_portfolio -f sql/03_queries.sql
```

## Key findings (synthetic data)

- **Readmissions concentrate in the inpatient setting**: 184 of 1,043 inpatient discharges
  (17.6%) were followed by another inpatient stay within 30 days.
- **Cost is dominated by inpatient and post-acute care**: average claim cost is $23,912 for
  inpatient, $15,242 for skilled nursing and $11,649 for hospice, versus $817 for wellness visits.
- **Polypharmacy is common**: 227 patients take 10+ distinct medications and 478 take 5–9.
- **Cardiometabolic risk is widespread**: among patients with a latest BMI, 594 are overweight
  and 237 are obese; among those with a latest HbA1c, 342 fall in the prediabetes range and
  25 in the diabetes range.
- **Care volume is ambulatory-heavy**: 34,206 of 63,720 encounters (~54%) are ambulatory, while
  emergency and inpatient together account for ~5%.

## Dashboard

`dashboard.html` is a single self-contained file (no CDN, no build step) showing KPIs and the
encounter, cost, BMI, HbA1c, medication and condition distributions. Open it in a browser or
publish it with GitHub Pages. The same aggregates are in `dashboard_data.json`, suitable for
Power BI / Tableau import.

## Reproduce

Prerequisites: PostgreSQL 19, Java 17, Git, PowerShell.

```powershell
# 1. Generate data (from synthea/)
.\run_synthea.bat -c portfolio.properties -p 1000 -s 12345

# 2. Create the database
createdb -U postgres medical_portfolio

# 3. Load CSVs into raw (requires PGPASSWORD)
$env:PGPASSWORD = '<your password>'
powershell -File scripts/load_raw.ps1

# 4. Build the clinical schema
psql -U postgres -d medical_portfolio -f sql/02_clinical_schema.sql

# 5. Run the analysis
psql -U postgres -d medical_portfolio -f sql/03_queries.sql
```

## Limitations

- **Synthetic data**: Synthea models realistic disease progressions, but the population is
  simulated; findings demonstrate analytical technique, not clinical evidence.
- **Small inpatient sample**: 1,043 discharges limit the stability of readmission rates per subgroup.
- **Readmission definition** is operational (next inpatient stay within 30 days of discharge),
  not a clinical judgment of preventability.
- **No statistical testing**: differences between groups are descriptive only.
- **Claims tables** (`claims`, `claims_transactions`, ~1.4M rows) were loaded but not modeled in
  `clinical`; cost analysis uses encounter-level claim costs.

## Credits

- Synthetic data: [Synthea](https://github.com/synthetichealth/synthea), Apache License 2.0.
- Stack: PostgreSQL 19, PowerShell, Java 17.
