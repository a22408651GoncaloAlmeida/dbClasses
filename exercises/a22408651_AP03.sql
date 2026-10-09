USE ULHT_DB26;
GO

-- Part A. Precise filters

-- A1. Historical high earners
SELECT employee_id, last_name, hire_date, salary 
FROM hr.employees
WHERE YEAR(hire_date) < 2005 AND salary > 11000
ORDER BY hire_date DESC;

-- A2. Two departments, one exclusion
SELECT employee_id, department_id, job_id
FROM hr.employees
WHERE department_id IN (20, 90) 
  AND job_id <> 'AD_VP';

-- A3. Middle employee identifiers
SELECT employee_id, last_name
FROM hr.employees
WHERE employee_id BETWEEN 130 AND 145 
  AND employee_id NOT IN (135, 138, 141);

-- A4. Commission without sales management
SELECT employee_id, job_id, commission_pct
FROM hr.employees
WHERE job_id <> 'SA_MAN' AND commission_pct IS NOT NULL;

-- PART B. Text and nullity
-- B1. Ending pattern
SELECT employee_id, last_name
FROM hr.employees
WHERE last_name LIKE '%son%';