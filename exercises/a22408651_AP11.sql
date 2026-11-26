/* =====================================================================
   BD - Lesson 11: Autonomous Practice AP11
   Student number: a22408651
   Student name:   Gonçalo Almeida
   Date:           2026-11-20
   ===================================================================== 
*/

USE ULHT_DB26;
GO

-- Setup checks

-- Confirmar que os empregados usados neste ficheiro existem (esperado: 103, 104, 200)
SELECT employee_id, first_name, last_name, email
FROM   HR.employees
WHERE  employee_id IN (103, 104, 200)
ORDER BY employee_id;
GO

-- Part 1. Typed assignment

-- P1.1 Calcular a média e a contagem para variáveis tipadas e mostrá-las
DECLARE @average_salary DECIMAL(10,2);
DECLARE @employee_count INT;

SELECT @average_salary = AVG(salary),
       @employee_count = COUNT(*)
FROM   HR.employees;

SELECT @average_salary AS average_salary,
       @employee_count AS employee_count;

-- P1.2 Verificação com queries independentes só de leitura
SELECT CAST(AVG(salary) AS DECIMAL(10,2)) AS independent_average_salary
FROM   HR.employees;

SELECT COUNT(*) AS independent_employee_count
FROM   HR.employees;

SELECT CASE WHEN @average_salary = (SELECT CAST(AVG(salary) AS DECIMAL(10,2)) FROM HR.employees)
             AND @employee_count = (SELECT COUNT(*) FROM HR.employees)
            THEN 'PASS' ELSE 'FAIL' END AS part1_check;
GO

/* P1.3 O que acontece quando uma pesquisa de uma só linha não encontra empregado?
   Depende da forma de atribuição:
   - SELECT @v = coluna FROM ... WHERE (nenhuma linha): Não há erro e a variável não é alterada

   - SET @v = (SELECT coluna FROM ... WHERE (nenhuma linha)): a subquery escalar devolve NULL
     e a variável passa a NULL.

   - Se a pesquisa encontrar VÁRIAS linhas, o SELECT @v = ... fica com o valor da última linha lida, sem erro.
     o SET @v = (subquery) dá erro 512 ("Subquery returned more than 1 value").

   Por isso, depois de uma pesquisa de uma linha, testa @@ROWCOUNT ou IS NULL. */
DECLARE @lookup_salary DECIMAL(8,2) = -1;

SELECT @lookup_salary = salary
FROM   HR.employees
WHERE  employee_id = -1;  -- não existe

SELECT @lookup_salary AS after_select_assignment,
       @@ROWCOUNT     AS rows_found;

SET @lookup_salary = (SELECT salary
                      FROM   HR.employees
                      WHERE  employee_id = -1);

SELECT @lookup_salary AS after_set_assignment;
GO


-- Part 2. Table-variable isolation

-- P2.1 Criar a table variable tipada e copiar chaves e nomes dos empregados 103 e 104
DECLARE @employee_copy TABLE
(
    employee_id INT          NOT NULL PRIMARY KEY,
    first_name  NVARCHAR(50) NULL,
    last_name   NVARCHAR(50) NOT NULL
);

INSERT INTO @employee_copy (employee_id, first_name, last_name)
SELECT employee_id, first_name, last_name
FROM   HR.employees
WHERE  employee_id IN (103, 104);

-- P2.2 Cópia antes da alteração
SELECT employee_id, first_name, last_name
FROM   @employee_copy
ORDER BY employee_id;

-- P2.3 Alterar o apelido de UMA só linha da cópia
UPDATE @employee_copy
SET    last_name = last_name + N'-COPY'
WHERE  employee_id = 103;

-- P2.4 Verificação: cópia vs. tabela base, lado a lado
SELECT c.employee_id,
       c.last_name AS copy_last_name,
       (SELECT e.last_name
        FROM   HR.employees AS e
        WHERE  e.employee_id = c.employee_id) AS base_last_name
FROM   @employee_copy AS c
ORDER BY c.employee_id;

-- P2.5 Provas finais (esperado: 2, 1, 0 e PASS)
SELECT (SELECT COUNT(*) FROM @employee_copy) AS copied_rows,
       (SELECT COUNT(*) FROM @employee_copy WHERE last_name LIKE N'%-COPY') AS copy_rows_changed,
       (SELECT COUNT(*) FROM HR.employees   WHERE last_name LIKE N'%-COPY') AS base_rows_changed;

SELECT CASE WHEN (SELECT COUNT(*) FROM @employee_copy) = 2
             AND (SELECT COUNT(*) FROM @employee_copy WHERE last_name LIKE N'%-COPY') = 1
             AND (SELECT COUNT(*) FROM HR.employees   WHERE last_name LIKE N'%-COPY') = 0
            THEN 'PASS' ELSE 'FAIL' END AS part2_check;
GO


-- Part 3. Temporary report

-- P3.1 Criar a tabela temporária local, independente das tabelas de origem
CREATE TABLE #employee_history_report
(
    employee_id INT           NOT NULL,
    first_name  NVARCHAR(50)  NULL,
    last_name   NVARCHAR(50)  NOT NULL,
    email       NVARCHAR(100) NULL,
    job_id      VARCHAR(20)   NOT NULL,
    job_title   NVARCHAR(100) NOT NULL,
    start_date  DATE          NULL,
    end_date    DATE          NULL,
    row_source  VARCHAR(10)   NOT NULL
);
GO

-- P3.2 Inserir as linhas de histórico
INSERT INTO #employee_history_report
       (employee_id, first_name, last_name, email, job_id, job_title, start_date, end_date, row_source)
SELECT e.employee_id, e.first_name, e.last_name, e.email,
       h.job_id, j.job_title, h.start_date, h.end_date, 'HISTORY'
FROM   HR.job_history AS h
JOIN   HR.employees   AS e ON e.employee_id = h.employee_id
JOIN   HR.jobs        AS j ON j.job_id      = h.job_id;

-- P3.3 Inserir o cargo atual só dos empregados com histórico registado
INSERT INTO #employee_history_report
       (employee_id, first_name, last_name, email, job_id, job_title, start_date, end_date, row_source)
SELECT e.employee_id, e.first_name, e.last_name, e.email,
       e.job_id, j.job_title, e.hire_date, NULL, 'CURRENT'
FROM HR.employees AS e
JOIN HR.jobs AS j ON j.job_id = e.job_id
WHERE e.employee_id IN (SELECT employee_id FROM HR.job_history);
GO

-- P3.4 Verificação do relatório
SELECT COUNT(*) AS report_rows,
       COUNT(DISTINCT employee_id) AS employees_in_report
FROM   #employee_history_report;

SELECT employee_id, last_name, email, job_id, job_title, start_date, end_date, row_source
FROM   #employee_history_report
ORDER BY employee_id, start_date;
GO

-- P3.5 Pré-visualizar o predicado antes de limpar o email
SELECT employee_id, job_title, email, row_source
FROM   #employee_history_report
WHERE  employee_id = 200;
GO

-- P3.6 Limpar o email do empregado 200 apenas na cópia temporária
UPDATE #employee_history_report
SET    email = NULL
WHERE  employee_id = 200;
GO

-- P3.7 Verificar a independência: cópia com email NULL, origem com JWHALEN
SELECT employee_id, job_title, email, row_source
FROM   #employee_history_report
WHERE  employee_id = 200;

SELECT employee_id, email AS source_email
FROM   HR.employees
WHERE  employee_id = 200;

SELECT CASE WHEN (SELECT COUNT(*) FROM #employee_history_report
                  WHERE employee_id = 200 AND email IS NULL) = 3
             AND (SELECT email FROM HR.employees WHERE employee_id = 200) = 'JWHALEN'
            THEN 'PASS' ELSE 'FAIL' END AS part3_check;
GO

-- P3.8 Remover o objeto temporário e verificar
DROP TABLE #employee_history_report;
GO

SELECT OBJECT_ID('tempdb..#employee_history_report') AS temp_table_id;
GO

-- Final check: nenhum objeto de prática ficou e os dados HR não foram alterados

-- F.1 Nenhum email alterado no empregado 200 e nenhum apelido com sufixo de teste
SELECT (SELECT email FROM HR.employees WHERE employee_id = 200)             AS email_200,   -- JWHALEN
       (SELECT COUNT(*) FROM HR.employees WHERE last_name LIKE N'%-COPY')   AS test_surnames;  -- 0
GO