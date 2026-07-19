-- Default rate by grade, restricted to resolved loans only (Fully Paid /
-- Charged Off / Default). "Current", "Late", and "In Grace Period" loans
-- are excluded here because they have not reached a final outcome —
-- including them would understate risk for still-active loans.
-- "Does not meet the credit policy. Status:X" values are folded into their
-- parent status (X), since they represent a compliance flag, not a
-- distinct outcome.

WITH resolved AS (
    SELECT f.*,
        CASE
            WHEN loan_status LIKE '%Fully Paid%' THEN 'Fully Paid'
            WHEN loan_status LIKE '%Charged Off%' THEN 'Charged Off'
            WHEN loan_status = 'Default' THEN 'Charged Off'
        END AS outcome
    FROM fact_loan f
    WHERE loan_status LIKE '%Fully Paid%'
       OR loan_status LIKE '%Charged Off%'
       OR loan_status = 'Default'
)
SELECT
    g.grade,
    count(*) AS resolved_loans,
    count(*) FILTER (WHERE outcome = 'Charged Off') AS defaults,
    ROUND(100.0 * count(*) FILTER (WHERE outcome = 'Charged Off') / count(*), 2) AS default_rate_pct
FROM resolved r
JOIN dim_loan_grade g ON r.grade_id = g.grade_id
GROUP BY g.grade
ORDER BY g.grade;

-- Full portfolio status mix by issue year, showing how much of each
-- vintage remains unresolved. Use this to judge how much to trust any
-- given year's default rate above.
SELECT
    EXTRACT(YEAR FROM issue_date) AS issue_year,
    count(*) FILTER (WHERE loan_status LIKE '%Fully Paid%') AS fully_paid,
    count(*) FILTER (WHERE loan_status LIKE '%Charged Off%' OR loan_status = 'Default') AS charged_off,
    count(*) FILTER (WHERE loan_status = 'Current') AS current_active,
    count(*) FILTER (WHERE loan_status IN ('Late (31-120 days)','Late (16-30 days)','In Grace Period')) AS delinquent,
    count(*) AS total
FROM fact_loan
GROUP BY EXTRACT(YEAR FROM issue_date)
ORDER BY issue_year;
