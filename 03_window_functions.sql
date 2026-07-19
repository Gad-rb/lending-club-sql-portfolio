-- Running total of funded amount by issue month
SELECT
    DATE_TRUNC('month', issue_date) AS month,
    SUM(funded_amnt) AS monthly_funded,
    SUM(SUM(funded_amnt)) OVER (ORDER BY DATE_TRUNC('month', issue_date)) AS running_total
FROM fact_loan
GROUP BY DATE_TRUNC('month', issue_date)
ORDER BY month;

-- Month-over-month growth rate in funded amount
SELECT
    month,
    monthly_funded,
    ROUND(
        100.0 * (monthly_funded - LAG(monthly_funded) OVER (ORDER BY month))
        / NULLIF(LAG(monthly_funded) OVER (ORDER BY month), 0), 1
    ) AS mom_growth_pct
FROM (
    SELECT DATE_TRUNC('month', issue_date) AS month, SUM(funded_amnt) AS monthly_funded
    FROM fact_loan
    GROUP BY DATE_TRUNC('month', issue_date)
) t
ORDER BY month;

-- Highest-default-rate state within each grade (resolved loans only, states
-- with >200 resolved loans to avoid small-sample noise)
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
ranked AS (
    SELECT
        g.grade,
        r.state,
        count(*) AS n,
        ROUND(100.0 * count(*) FILTER (WHERE r.outcome = 'Charged Off') / count(*), 2) AS state_default_rate,
        RANK() OVER (
            PARTITION BY g.grade
            ORDER BY ROUND(100.0 * count(*) FILTER (WHERE r.outcome = 'Charged Off') / count(*), 2) DESC
        ) AS risk_rank
    FROM resolved r
    JOIN dim_loan_grade g ON r.grade_id = g.grade_id
    GROUP BY g.grade, r.state
    HAVING count(*) > 200
)
SELECT * FROM ranked WHERE risk_rank = 1 ORDER BY grade;
