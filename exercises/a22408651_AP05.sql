/* Lesson 05 - DDL base syntax and objects 
  Student: Gonçalo Almeida - a22408651
  Class: ?
  Date: 09/10/2026
*/
USE ULHT_DB26;
GO

-- A1. Design a project table
CREATE TABLE HR.learning_project (
    project_id  INT,
    title       NVARCHAR(80),
    budget      DECIMAL(12,2),
    due_date    DATE NULL
);

-- A2. Evolve its columns
ALTER TABLE HR.learning_project
ADD status_code VARCHAR(12) NULL;

ALTER TABLE HR.learning_project
ALTER COLUMN status_code VARCHAR(20) NULL;

SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'HR'
  AND TABLE_NAME   = 'learning_project'
  AND COLUMN_NAME  = 'status_code';~

-- A3. Save a query
GO
CREATE VIEW HR.vw_department_headcount
AS
SELECT department_id,
       COUNT(*) AS employee_count
FROM HR.employees
GROUP BY department_id;
GO

-- Departments with at least three employees
SELECT department_id, employee_count
FROM HR.vw_department_headcount
WHERE employee_count >= 3
ORDER BY employee_count DESC;

-- Inspect view metadata
SELECT TABLE_SCHEMA, TABLE_NAME, VIEW_DEFINITION
FROM INFORMATION_SCHEMA.VIEWS
WHERE TABLE_SCHEMA = 'HR' AND TABLE_NAME = 'vw_department_headcount';

SELECT v.name, v.object_id, v.create_date, v.modify_date
FROM sys.views AS v
WHERE v.object_id = OBJECT_ID('HR.vw_department_headcount');

SELECT c.column_id, c.name, t.name AS type_name
FROM sys.columns AS c
JOIN sys.types   AS t ON t.user_type_id = c.user_type_id
WHERE c.object_id = OBJECT_ID('HR.vw_department_headcount')
ORDER BY c.column_id;

-- A4. Add an access path
CREATE NONCLUSTERED INDEX IX_learning_project_due_date
ON HR.learning_project (due_date);
GO

-- Inspect (reuse this query after each step)
SELECT name, type_desc, is_disabled
FROM sys.indexes
WHERE object_id = OBJECT_ID('HR.learning_project')
  AND name = 'IX_learning_project_due_date';
-- NONCLUSTERED, is_disabled = 0

-- Disable
ALTER INDEX IX_learning_project_due_date ON HR.learning_project DISABLE;

-- Inspect again
SELECT name, type_desc, is_disabled
FROM sys.indexes
WHERE object_id = OBJECT_ID('HR.learning_project')
  AND name = 'IX_learning_project_due_date';
-- is_disabled = 1

-- Rebuild 
ALTER INDEX IX_learning_project_due_date ON HR.learning_project REBUILD;

-- Inspect again
SELECT name, type_desc, is_disabled
FROM sys.indexes
WHERE object_id = OBJECT_ID('HR.learning_project')
  AND name = 'IX_learning_project_due_date';
-- is_disabled = 0

-- A5. Materialize a result
-- Preview
SELECT employee_id, last_name, commission_pct
FROM HR.employees
WHERE commission_pct IS NOT NULL;

-- Materialize with SELECT ... INTO
SELECT employee_id, last_name, commission_pct
INTO HR.commission_employee_copy
FROM HR.employees
WHERE commission_pct IS NOT NULL;

-- Verify table metadata
SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH,
       NUMERIC_PRECISION, NUMERIC_SCALE, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'HR'
  AND TABLE_NAME   = 'commission_employee_copy'
ORDER BY ORDINAL_POSITION;

-- Compare source and destination counts
SELECT
    (SELECT COUNT(*) FROM HR.employees
     WHERE commission_pct IS NOT NULL)        AS source_count,
    (SELECT COUNT(*) FROM HR.commission_employee_copy) AS copy_count;

-- A6. Append a second set
-- Create explicitly
CREATE TABLE HR.high_salary_copy (
    employee_id  INT,
    full_name    NVARCHAR(100),
    salary       DECIMAL(10,2)
);

-- Insert employees with salary > 12000
INSERT INTO HR.high_salary_copy (employee_id, full_name, salary)
SELECT employee_id,
       CONCAT(first_name, N' ', last_name),
       salary
FROM HR.employees
WHERE salary > 12000;

-- Verify row count
SELECT
    (SELECT COUNT(*) FROM HR.employees WHERE salary > 12000) AS source_count,
    (SELECT COUNT(*) FROM HR.high_salary_copy)               AS copy_count;


-- Drop everything
-- View from A3
DROP VIEW IF EXISTS HR.vw_department_headcount;

-- Copy tables from A5 and A6
DROP TABLE IF EXISTS HR.high_salary_copy;
DROP TABLE IF EXISTS HR.commission_employee_copy;

-- Table from A1 (its index from A4 is dropped with it)
DROP TABLE IF EXISTS HR.learning_project;

-- Verify nothing is left
SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'HR'
  AND TABLE_NAME IN ('learning_project', 'commission_employee_copy',
                     'high_salary_copy', 'vw_department_headcount');
-- Expected: 0 rows