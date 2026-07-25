# Lending Club Loan Analytics — SQL Portfolio Project

Analysis of ~2.26M loans issued by Lending Club (2007–2018), covering schema
design, joins, aggregations, window functions, and trend/variance analysis
in PostgreSQL.

> **Part two:** This SQL analysis has a companion predictive-modeling project — [lending-club-credit-risk-model](https://github.com/Gad-rb/lending-club-credit-risk-model) — which takes the same resolved-loan population into a scikit-learn model to predict default at origination.

## Dataset

[Lending Club Loan Data](https://www.kaggle.com/datasets/wordsforthewise/lending-club)
(Kaggle) — full accepted-loans file, 151 columns, ~2.26M rows after removing
non-data footer rows from the raw export.

## Setup

```bash
createdb lending_club
psql lending_club -f schema/create_tables.sql
# generate and load staging table — see queries/00_etl_load.sql for details
psql lending_club -f queries/00_etl_load.sql
```

## Schema

Single fact table (`fact_loan`) plus one dimension table (`dim_loan_grade`).

A separate borrower dimension was deliberately **not** built: this public
release strips `member_id`, so there is no reliable key to join borrower
attributes back to individual loans. Forcing a normalized `dim_borrower`
table without a real key would create false many-to-many matches wherever
two different borrowers share the same state/income/DTI combination —
which happens constantly at 2M+ rows. Borrower attributes are kept as
columns on `fact_loan` instead. This is a deliberate modeling choice made
in response to a real limitation in the source data, not an oversight.

`dim_loan_grade` is normalized because `(grade, sub_grade, int_rate)` is a
genuine repeating attribute set (915 distinct combinations across the
11-year dataset, since rates shift slightly by vintage even within the same
grade/sub_grade).

## Key findings

**1. Default rate rises monotonically with loan grade, with no reversals.**
From A (6.04%) to G (49.67%), each grade step up in risk corresponds to a
higher realized default rate, measured only on loans that have reached a
final outcome (Fully Paid or Charged Off/Default).

| Grade | Default rate |
|---|---|
| A | 6.04% |
| B | 13.40% |
| C | 22.44% |
| D | 30.38% |
| E | 38.43% |
| F | 45.15% |
| G | 49.67% |

**2. Default rate by issue year is only trustworthy through 2016.** Default
rate climbed from ~14% (2009–2010) to a peak of 23.29% (2016). 2017 and 2018
cannot be read as an improvement — only 38% and 11% of those loans,
respectively, have reached a final outcome. The apparent drop in default
rate for those years is a maturity artifact, not a real risk signal.

**3. Origination volume grew from under $100K/month (2007) to a peak near
$950M/month (2016), totaling ~$34B funded.** Month-over-month growth was
volatile early on (swings over 200% on a small base) and stabilized into
single-digit-to-20% monthly moves from 2012 onward — a proxy for the
platform's maturation.

**4. Mississippi and Arkansas are the highest-default-rate state within
their grade in 3 of 7 grades each** (states with >200 resolved loans in
that grade). This is an observed correlation, not a claimed causal driver —
no borrower-level economic data is available in this dataset to explain it.

## Assumptions and limitations

- **Maturity bias**: "Current" loans (39% of the dataset) have not reached
  a final outcome. All default-rate figures in this analysis are computed
  on resolved loans only (Fully Paid / Charged Off / Default); trend
  figures for 2017–2018 should be treated as incomplete, not as evidence of
  improving risk.
- **No borrower-level primary key**: `member_id` is blank in this public
  release, which is why no separate borrower dimension exists (see Schema
  section above).
- **Status normalization**: "Does not meet the credit policy. Status:X"
  values were folded into their parent status X, since they represent a
  compliance flag rather than a distinct loan outcome.
- **Payment-level detail**: The source data provides aggregate payment
  fields (`total_pymnt`, `last_pymnt_d`) rather than a per-payment ledger.
  No payment-level fact table was built; a true installment-level ledger is
  not derivable from this public export without assumptions this analysis
  chose not to make.
- **Sanity check**: total funded amount computed here (~$34B) is consistent
  with Lending Club's publicly reported cumulative originations through
  2018.

## Files

```
schema/create_tables.sql   -- table definitions
queries/00_etl_load.sql    -- staging load + population of normalized tables
queries/01_joins.sql       -- state/grade join, avg rate and funded amount
queries/02_aggregations.sql -- default rate by grade, status mix by year
queries/03_window_functions.sql -- running total, MoM growth, RANK() by state
queries/04_trend_variance.sql   -- YoY trend with LAG() and maturity caveat
```
