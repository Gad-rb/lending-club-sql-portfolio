-- ETL: staging load and population of normalized tables
-- Source: Lending Club "accepted_2007_to_2018Q4.csv" (Kaggle: wordsforthewise/lending-club)

-- 1. staging_loans_raw is created dynamically from the CSV header row
--    (151 columns, all TEXT) — see repo README for the generation command.
--    \copy staging_loans_raw FROM 'accepted_full.csv' WITH (FORMAT csv, HEADER true);

-- 2. Populate dim_loan_grade
INSERT INTO dim_loan_grade (grade, sub_grade, int_rate)
SELECT DISTINCT grade, sub_grade, NULLIF(int_rate, '')::NUMERIC
FROM staging_loans_raw
WHERE grade IS NOT NULL AND grade <> ''
ON CONFLICT (grade, sub_grade, int_rate) DO NOTHING;

-- 3. Populate fact_loan
--    Note: the raw CSV contains a small number of non-data footer rows
--    (e.g. "Total amount funded in policy code 1: ..."). The regex filter
--    on id excludes these; 33 of 2,260,701 staged rows were dropped this way.
INSERT INTO fact_loan (
    loan_id, grade_id, state, home_ownership, annual_inc, dti,
    emp_length, verification_status, funded_amnt, term, issue_date,
    purpose, loan_status, total_pymnt, last_pymnt_date, last_pymnt_amnt
)
SELECT
    s.id::BIGINT,
    g.grade_id,
    s.addr_state,
    s.home_ownership,
    NULLIF(s.annual_inc, '')::NUMERIC,
    NULLIF(s.dti, '')::NUMERIC,
    s.emp_length,
    s.verification_status,
    NULLIF(s.funded_amnt, '')::NUMERIC,
    s.term,
    TO_DATE(NULLIF(s.issue_d, ''), 'Mon-YYYY'),
    s.purpose,
    s.loan_status,
    NULLIF(s.total_pymnt, '')::NUMERIC,
    TO_DATE(NULLIF(s.last_pymnt_d, ''), 'Mon-YYYY'),
    NULLIF(s.last_pymnt_amnt, '')::NUMERIC
FROM staging_loans_raw s
LEFT JOIN dim_loan_grade g
    ON s.grade = g.grade AND s.sub_grade = g.sub_grade
    AND NULLIF(s.int_rate,'')::NUMERIC = g.int_rate
WHERE s.id IS NOT NULL
  AND s.id ~ '^[0-9]+$';
