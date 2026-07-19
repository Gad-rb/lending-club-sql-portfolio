-- Lending Club Loan Analytics — Schema
-- Design note: a separate dim_borrower table was considered and rejected.
-- The public Lending Club export strips member_id, leaving no reliable key
-- to join borrower attributes back to loans without risking false many-to-many
-- matches on shared demographic values. Borrower attributes are kept as
-- columns on fact_loan instead. dim_loan_grade is retained because
-- (grade, sub_grade, int_rate) is a genuine repeating attribute set across
-- millions of loan rows and normalizing it is both correct and demonstrates
-- intentional schema design.

DROP TABLE IF EXISTS fact_loan;
DROP TABLE IF EXISTS dim_loan_grade;

CREATE TABLE dim_loan_grade (
    grade_id    SERIAL PRIMARY KEY,
    grade       TEXT,
    sub_grade   TEXT,
    int_rate    NUMERIC,
    UNIQUE (grade, sub_grade, int_rate)
);

CREATE TABLE fact_loan (
    loan_id                 BIGINT PRIMARY KEY,
    grade_id                INT REFERENCES dim_loan_grade(grade_id),
    state                   TEXT,
    home_ownership          TEXT,
    annual_inc              NUMERIC,
    dti                     NUMERIC,
    emp_length              TEXT,
    verification_status     TEXT,
    funded_amnt             NUMERIC,
    term                    TEXT,
    issue_date              DATE,
    purpose                 TEXT,
    loan_status              TEXT,
    total_pymnt             NUMERIC,
    last_pymnt_date         DATE,
    last_pymnt_amnt         NUMERIC
);

-- Staging table used only during ETL, generated dynamically from the raw
-- CSV header (151 columns, all loaded as TEXT and cast during the
-- fact_loan/dim_loan_grade population step). See queries/00_etl_load.sql.
