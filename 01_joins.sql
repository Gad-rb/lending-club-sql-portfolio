-- Average interest rate and funded amount by state and grade
SELECT
    f.state,
    g.grade,
    ROUND(AVG(g.int_rate), 2) AS avg_rate,
    ROUND(AVG(f.funded_amnt), 2) AS avg_funded
FROM fact_loan f
JOIN dim_loan_grade g ON f.grade_id = g.grade_id
GROUP BY f.state, g.grade
ORDER BY f.state, g.grade;
