-- ============================================================================
-- Last Minute SQL Interview Prep Kit: Complete Revision (Ankit Bansal)
-- Video: https://www.youtube.com/watch?v=5K5_b6RKTJA
-- Dialect: MS SQL Server (T-SQL)
-- ============================================================================


-- ============================================================================
-- [00:00:00] 0. TABLE SETUP SCRIPT (FROM VIDEO DESCRIPTION)
-- ============================================================================

CREATE TABLE emp (
    emp_id INT,
    emp_name VARCHAR(20),
    department_id INT,
    salary INT,
    manager_id INT,
    emp_age INT
);

INSERT INTO emp VALUES (1, 'Ankit', 100, 10000, 4, 39);
INSERT INTO emp VALUES (2, 'Mohit', 100, 15000, 5, 48);
INSERT INTO emp VALUES (3, 'Vikas', 100, 10000, 4, 37);
INSERT INTO emp VALUES (4, 'Rohit', 100, 5000, 2, 16);
INSERT INTO emp VALUES (5, 'Mudit', 200, 12000, 6, 55);
INSERT INTO emp VALUES (6, 'Agam', 200, 12000, 2, 14);
INSERT INTO emp VALUES (7, 'Sanjay', 200, 9000, 2, 13);
INSERT INTO emp VALUES (8, 'Ashish', 200, 5000, 2, 12);
INSERT INTO emp VALUES (9, 'Mukesh', 300, 6000, 6, 51);
INSERT INTO emp VALUES (10, 'Rakesh', 300, 7000, 6, 50);


-- ============================================================================
-- [00:00:56] 1. CORE SQL INTERVIEW QUESTIONS
-- ============================================================================

-- [00:00:56] 1.1 Find duplicates in a table
SELECT emp_id, COUNT(1) AS duplicate_count
FROM emp
GROUP BY emp_id
HAVING COUNT(1) > 1;


-- [00:02:23] 1.2 Delete duplicates using CTE and ROW_NUMBER()
WITH cte AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY emp_id ORDER BY emp_id) AS rn
    FROM emp
)
DELETE FROM cte
WHERE rn > 1;


-- [00:05:01] 1.3 UNION vs UNION ALL
-- UNION ALL keeps all records including duplicates
SELECT manager_id FROM emp
UNION ALL
SELECT manager_id FROM emp1;

-- UNION removes duplicates
SELECT manager_id FROM emp
UNION
SELECT manager_id FROM emp1;


-- [00:07:29] 1.4 Employees whose department is not present in the dept table
-- Method 1: Subquery
SELECT *
FROM emp
WHERE department_id NOT IN (SELECT dep_id FROM dept);

-- Method 2: LEFT JOIN (preferred for performance on large tables)
SELECT emp.*, dept.dep_name
FROM emp
LEFT JOIN dept ON emp.department_id = dept.dep_id
WHERE dept.dep_name IS NULL;


-- [00:11:50] 1.5 Second highest salary in each department
SELECT *
FROM (
    SELECT emp.*,
           DENSE_RANK() OVER (PARTITION BY department_id ORDER BY salary DESC) AS rn
    FROM emp
) a
WHERE rn = 2;


-- [00:14:32] 1.6 Case-insensitive filtering (all transactions by 'Shilpa')
SELECT *
FROM orders
WHERE UPPER(customer_name) = 'SHILPA';


-- [00:17:09] 1.7 Swap column values (Male <-> Female) in a single UPDATE statement
UPDATE orders
SET customer_gender = CASE
    WHEN customer_gender = 'Male' THEN 'Female'
    WHEN customer_gender = 'Female' THEN 'Male'
END;


-- ============================================================================
-- [00:20:20] 2. JOINS, WINDOW FUNCTIONS, SELF JOIN, PIVOT & FILTERING
-- ============================================================================

-- [00:20:20] 2.1 Joins with duplicate keys and NULL values (tables t1 and t2)
SELECT * FROM t1 INNER JOIN t2 ON t1.id = t2.id;
SELECT * FROM t1 LEFT JOIN t2 ON t1.id = t2.id;
SELECT * FROM t1 RIGHT JOIN t2 ON t1.id = t2.id;
SELECT * FROM t1 FULL OUTER JOIN t2 ON t1.id = t2.id;


-- [00:34:51] 2.2 RANK(), DENSE_RANK(), and ROW_NUMBER() with tie-breaker and PARTITION BY
SELECT *,
       RANK() OVER (PARTITION BY department_id ORDER BY salary DESC, emp_age DESC) AS rn,
       DENSE_RANK() OVER (PARTITION BY department_id ORDER BY salary DESC, emp_age DESC) AS dense_rn,
       ROW_NUMBER() OVER (PARTITION BY department_id ORDER BY salary DESC, emp_age DESC) AS row_num_rn
FROM emp;


-- [00:49:47] 2.3 Highest salaried (or top N) employee in each department
WITH cte AS (
    SELECT *,
           RANK() OVER (PARTITION BY department_id ORDER BY salary DESC) AS rn,
           DENSE_RANK() OVER (PARTITION BY department_id ORDER BY salary DESC) AS dense_rn,
           ROW_NUMBER() OVER (PARTITION BY department_id ORDER BY salary DESC) AS row_num_rn
    FROM emp
)
SELECT *
FROM cte
WHERE rn = 1; -- Change to rn <= 2 for top 2 employees per department


-- [00:53:16] 2.4 Self Join: Employees earning more than their manager
SELECT e.emp_id,
       e.emp_name,
       m.emp_name AS manager_name,
       e.salary AS emp_salary,
       m.salary AS manager_salary
FROM emp e
INNER JOIN emp m ON e.manager_id = m.emp_id
WHERE e.salary > m.salary;


-- [01:00:05] 2.5 Pivot (Rows to Columns) and Unpivot (Columns to Rows)
-- Pivot: Rows to Columns using SUM + CASE WHEN
SELECT emp_id,
       SUM(CASE WHEN salary_component_type = 'salary' THEN val END) AS salary,
       SUM(CASE WHEN salary_component_type = 'bonus' THEN val END) AS bonus,
       SUM(CASE WHEN salary_component_type = 'hike_percent' THEN val END) AS hike_percent
INTO emp_compensation_pivot
FROM emp_compensation
GROUP BY emp_id;

-- [01:05:10] Unpivot: Columns to Rows using UNION ALL
SELECT *
FROM (
    SELECT emp_id, 'salary' AS salary_component_type, salary AS val FROM emp_compensation_pivot
    UNION ALL
    SELECT emp_id, 'bonus' AS salary_component_type, bonus AS val FROM emp_compensation_pivot
    UNION ALL
    SELECT emp_id, 'hike_percent' AS salary_component_type, hike_percent AS val FROM emp_compensation_pivot
) a
ORDER BY emp_id;


-- [01:08:42] 2.6 WHERE vs HAVING clause
-- Row-level filter
SELECT * FROM emp WHERE salary > 10000;

-- Aggregated filter
SELECT department_id, AVG(salary) AS avg_sal
FROM emp
GROUP BY department_id
HAVING AVG(salary) > 9500;

-- Combined (WHERE filters individual rows first, then HAVING filters groups)
SELECT department_id, AVG(salary) AS avg_sal
FROM emp
WHERE salary > 10000
GROUP BY department_id
HAVING AVG(salary) > 12000;


-- ============================================================================
-- [01:15:21] 3. ADVANCED SQL PATTERNS (ORDERS DATASET)
-- ============================================================================

-- [01:24:01] 3.1 Top 5 products by sales within each category
WITH cte AS (
    SELECT category, product_id, SUM(sales) AS sales
    FROM orders
    GROUP BY category, product_id
)
SELECT *
FROM (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY category ORDER BY sales DESC) AS rn
    FROM cte
) a
WHERE rn <= 5;


-- [01:27:58] 3.2 Year-over-Year (YoY) growth within each category using LAG()
WITH cte AS (
    SELECT category,
           YEAR(order_date) AS year_order,
           SUM(sales) AS sales
    FROM orders
    GROUP BY category, YEAR(order_date)
),
cte2 AS (
    SELECT *,
           LAG(sales, 1, sales) OVER (PARTITION BY category ORDER BY year_order) AS prev_year_sales
    FROM cte
)
SELECT *,
       (sales - prev_year_sales) * 100.0 / prev_year_sales AS yoy
FROM cte2;


-- [01:37:20] 3.3 Cumulative (running) sum & rolling 3-month sales
-- Cumulative sum per category
WITH cte AS (
    SELECT category,
           YEAR(order_date) AS year_order,
           SUM(sales) AS sales
    FROM orders
    GROUP BY category, YEAR(order_date)
)
SELECT *,
       SUM(sales) OVER (PARTITION BY category ORDER BY year_order) AS cumulative_sales
FROM cte;

-- [01:43:13] Rolling 3-month sales (current month + previous 2 months)
-- Note: Use ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING to exclude current month
WITH cte AS (
    SELECT YEAR(order_date) AS year_order,
           MONTH(order_date) AS month_order,
           SUM(sales) AS sales
    FROM orders
    GROUP BY YEAR(order_date), MONTH(order_date)
)
SELECT *,
       SUM(sales) OVER (
           ORDER BY year_order, month_order
           ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
       ) AS rolling_3_months_sales
FROM cte;


-- [01:48:19] 3.4 Year-wise category sales pivot
SELECT YEAR(order_date) AS year_order,
       SUM(CASE WHEN category = 'Furniture' THEN sales ELSE 0 END) AS furniture_sales,
       SUM(CASE WHEN category = 'Office Supplies' THEN sales ELSE 0 END) AS office_supplies_sales,
       SUM(CASE WHEN category = 'Technology' THEN sales ELSE 0 END) AS technology_sales
FROM orders
GROUP BY YEAR(order_date)
ORDER BY year_order;


-- ============================================================================
-- [01:52:02] 4. HARD-LEVEL CODING PROBLEMS (NAMASTESQL)
-- ============================================================================

-- [01:52:34] 4.1 Workaholic Employees (Meta)
-- Criteria 1: > 8 hrs/day for at least 3 days in a week
-- Criteria 2: > 10 hrs/day for at least 2 days in a week
WITH cte1 AS (
    SELECT *,
           DATEDIFF(MINUTE, login, logout) * 1.0 / 60 AS hours_worked
    FROM employees
),
cte2 AS (
    SELECT *,
           CASE
               WHEN hours_worked >= 10 THEN '10+'
               WHEN hours_worked >= 8 THEN '8+'
               ELSE '8-'
           END AS time_window
    FROM cte1
)
SELECT emp_id,
       CASE
           WHEN total_8_hrs_days >= 3 AND total_10_hrs_days >= 2 THEN 'both'
           WHEN total_8_hrs_days >= 3 THEN '1'
           ELSE '2'
       END AS criteria
FROM (
    SELECT emp_id,
           COUNT(*) AS total_8_hrs_days,
           SUM(CASE WHEN time_window = '10+' THEN 1 ELSE 0 END) AS total_10_hrs_days
    FROM cte2
    WHERE time_window != '8-'
    GROUP BY emp_id
) a
ORDER BY emp_id;


-- [02:07:25] 4.2 Malware Detection (LinkedIn)
-- Software with >= 2 runs and >= 10 malwares detected in the latest run
WITH cte1 AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY software_id ORDER BY run_date DESC) AS rn
    FROM malware
),
cte2 AS (
    SELECT software_id,
           MAX(CASE WHEN rn = 1 THEN malware_detected END) AS latest_run,
           MAX(CASE WHEN rn = 2 THEN malware_detected END) AS previous_run
    FROM cte1
    WHERE rn IN (1, 2)
    GROUP BY software_id
    HAVING COUNT(*) = 2
)
SELECT software_id,
       latest_run,
       latest_run - previous_run AS diff
FROM cte2
WHERE latest_run >= 10;


-- [02:18:20] 4.3 User Session Activity (30-Minute Sessionization)
WITH cte AS (
    SELECT *,
           DATEDIFF(
               MINUTE,
               LAG(event_time, 1, event_time) OVER (PARTITION BY user_id ORDER BY event_time),
               event_time
           ) AS prev_diff
    FROM user_events
),
cte2 AS (
    SELECT *,
           SUM(CASE WHEN prev_diff > 30 THEN 1 ELSE 0 END) OVER (
               PARTITION BY user_id ORDER BY event_time
           ) AS group_id
    FROM cte
)
SELECT user_id,
       ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY group_id) AS session_id,
       MIN(event_time) AS session_start,
       MAX(event_time) AS session_end,
       DATEDIFF(MINUTE, MIN(event_time), MAX(event_time)) AS session_duration,
       COUNT(*) AS event_count
FROM cte2
GROUP BY user_id, group_id
ORDER BY user_id, group_id;


-- [02:33:47] 4.4 Project Budget Forecast
WITH cte AS (
    SELECT p.*, pe.employee_id, e.salary
    FROM projects p
    INNER JOIN project_employees pe ON p.id = pe.project_id
    INNER JOIN employees e ON pe.employee_id = e.id
)
SELECT title,
       budget,
       CASE
           WHEN project_salaries > budget THEN 'overbudget'
           ELSE 'within budget'
       END AS label
FROM (
    SELECT title,
           budget,
           (SUM(salary) / 365.0) * MAX(DATEDIFF(DAY, start_date, end_date)) AS project_salaries
    FROM cte
    GROUP BY title, budget
) a
ORDER BY title;


-- [02:48:51] 4.5 Employees Current Salary (Compounding Promotions via Recursive CTE)
WITH promos AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY emp_id ORDER BY promotion_date) AS promo_id
    FROM promotions
),
r_cte AS (
    SELECT id,
           name,
           joining_salary AS initial_salary,
           CAST(joining_salary AS DECIMAL(6, 1)) AS current_salary,
           0 AS promo_id
    FROM employees

    UNION ALL

    SELECT r.id,
           r.name,
           r.initial_salary,
           CAST(r.current_salary * (100.0 + p.percent_increase) / 100.0 AS DECIMAL(6, 1)) AS current_salary,
           r.promo_id + 1 AS promo_id
    FROM r_cte r
    INNER JOIN promos p
        ON r.id = p.emp_id
        AND r.promo_id + 1 = p.promo_id
)
SELECT id,
       name,
       initial_salary,
       MAX(current_salary) AS current_salary
FROM r_cte
GROUP BY id, name, initial_salary;
