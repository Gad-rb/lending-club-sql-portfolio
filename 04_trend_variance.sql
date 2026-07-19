-- Year-over-year default rate trend, restricted to resolved loans, with
-- pct_resolved shown alongside so the reader can judge how mature (and
-- therefore trustworthy) each year's default rate is. Years with low
-- pct_resolved (2017-2018) should not be read as "improving" — they simply
-- haven't had time to fail yet.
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
),
yearly AS (
    SELECT
        EXTRACT(YEAR FROM r.issue_date) AS yr,
        count(*) AS resolved_loans,
        ROUND(100.0 * count(*) FILTER (WHERE outcome = 'Charged Off') / count(*), 2) AS default_rate
    FROM resolved r
    GROUP BY EXTRACT(YEAR FROM r.issue_date)
),
total_by_year AS (
    SELECT EXTRACT(YEAR FROM issue_date) AS yr, count(*) AS total_issued
    FROM fact_loan
    GROUP BY EXTRACT(YEAR FROM issue_date)
)
SELECT
    y.yr,
    y.resolved_loans,
    t.total_issued,
    ROUND(100.0 * y.resolved_loans / t.total_issued, 1) AS pct_resolved,
    y.default_rate,
    LAG(y.default_rate) OVER (ORDER BY y.yr) AS prev_year_rate,
    ROUND(y.default_rate - LAG(y.default_rate) OVER (ORDER BY y.yr), 2) AS change
FROM yearly y
JOIN total_by_year t ON y.yr = t.yr
ORDER BY y.yr;
