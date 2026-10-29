/* Lesson 06 
  Student: Gonçalo Almeida - a22408651
  Class: ?
  Date: 09/10/2026
*/

USE ULHT_DB26;
GO

-- A1
CREATE TABLE HR.employee_certification (
    certification_id INT NOT NULL,
    employee_id INT NOT NULL,
    certificate_code VARCHAR(20) NOT NULL,
    issue_date DATE NULL,
    expiry_date DATE NULL,
    score DECIMAL(5,2) NULL
);
GO

-- A2
SELECT COUNT(*) AS null_ids
FROM HR.employee_certification
WHERE certification_id IS NULL;

SELECT certification_id, COUNT(*) AS total
FROM HR.employee_certification
GROUP BY certification_id
HAVING COUNT(*) > 1;

ALTER TABLE HR.employee_certification
ADD CONSTRAINT PK_employee_certification PRIMARY KEY (certification_id);

SELECT i.name, i.type_desc, i.is_primary_key, i.is_unique
FROM sys.indexes i
WHERE i.object_id = OBJECT_ID('HR.employee_certification')
  AND i.is_primary_key = 1;
GO

-- A3
SELECT employee_id, certificate_code, COUNT(*) AS total
FROM HR.employee_certification
GROUP BY employee_id, certificate_code
HAVING COUNT(*) > 1;

ALTER TABLE HR.employee_certification
ADD CONSTRAINT UQ_employee_certification_pair UNIQUE (employee_id, certificate_code);

SELECT i.name AS index_name, ic.key_ordinal, c.name AS column_name
FROM sys.indexes i
JOIN sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
WHERE i.object_id = OBJECT_ID('HR.employee_certification')
  AND i.name = 'UQ_employee_certification_pair'
ORDER BY ic.key_ordinal;
GO

-- A4
SELECT *
FROM HR.employee_certification
WHERE score < 0 OR score > 100;

ALTER TABLE HR.employee_certification
ADD CONSTRAINT CK_employee_certification_score
CHECK (score IS NULL OR score BETWEEN 0 AND 100);

INSERT INTO HR.employee_certification (certification_id, employee_id, certificate_code, issue_date, expiry_date, score)
VALUES (1, 100, 'CERT-A', '2024-01-01', '2025-01-01', 85.50);

-- Invalid insert (fails, so kept as a comment):
-- INSERT INTO HR.employee_certification (certification_id, employee_id, certificate_code, issue_date, expiry_date, score)
-- VALUES (2, 101, 'CERT-B', '2024-01-01', '2025-01-01', 150.00);
-- Msg 547, Level 16: The INSERT statement conflicted with the CHECK constraint
-- "CK_employee_certification_score".
GO

-- A5
ALTER TABLE HR.employee_certification
ADD CONSTRAINT CK_employee_certification_dates
CHECK (expiry_date >= issue_date);
.
INSERT INTO HR.employee_certification (certification_id, employee_id, certificate_code, issue_date, expiry_date, score)
VALUES (3, 102, 'CERT-C', NULL, NULL, NULL);
GO

-- A6
ALTER TABLE HR.employee_certification
NOCHECK CONSTRAINT CK_employee_certification_score;

SELECT name, is_disabled, is_not_trusted
FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID('HR.employee_certification')
  AND name = 'CK_employee_certification_score';

ALTER TABLE HR.employee_certification
WITH CHECK CHECK CONSTRAINT CK_employee_certification_score;

SELECT name, is_disabled, is_not_trusted
FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID('HR.employee_certification')
  AND name = 'CK_employee_certification_score';

DROP TABLE HR.employee_certification;
GO
