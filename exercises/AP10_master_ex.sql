SELECT COUNT(*) FROM HR.employees;
SELECT COUNT(*) FROM HR.job_history;
SELECT COUNT(DISTINCT jh.EMPLOYEE_ID) FROM HR.job_history jh;

/* 1. Historico completo de funcionários */
SELECT * 
    FROM HR.EMPLOYEES e LEFT JOIN
        HR.JOB_HISTORY jh ON e.EMPLOYEE_ID = jh.EMPLOYEE_ID

/* extras:
 * 1.1. A partir do resultado anterior, lista os funcionários sem histórico
 * 1.2. Obtém o mesmo resultado sem juntar tabelas
 * 1.3. Quantos funcionários (diferentes) têm histórico? Quantos registos tem cada um deles?
 */
 -- 1.1
SELECT * 
    FROM HR.EMPLOYEES e LEFT JOIN
        HR.JOB_HISTORY jh ON e.EMPLOYEE_ID = jh.EMPLOYEE_ID
    WHERE jh.EMPLOYEE_ID IS NULL

-- 1.2
SELECT * 
    FROM hr.EMPLOYEES e
    WHERE e.EMPLOYEE_ID NOT IN (SELECT DISTINCT jh.EMPLOYEE_ID FROM hr.JOB_HISTORY jh)

-- 1.3
SELECT DISTINCT jh.EMPLOYEE_ID, COUNT(jh.EMPLOYEE_ID)
    FROM hr.JOB_HISTORY jh    
    GROUP BY jh.EMPLOYEE_ID

/* 2.
 * Nome completo (apelido, nome próprio)    
 * numero funcionário (só 1 vez)
 * função (extenso)
 * departamento (extenso)
 * data inicio função (hire_date)
 * função histórico (extenso)
 * departamento (extenso)
 * data inicio
 * data fim
 *
 * ordem: nome, cronologia
 */
 SELECT e.LAST_NAME + ', ' + e.FIRST_NAME as FULL_NAME,
        e.EMPLOYEE_ID,
        (SELECT j.JOB_TITLE FROM HR.JOBS j WHERE j.JOB_ID = e.JOB_ID) as funcao,
        (SELECT d.DEPARTMENT_NAME FROM HR.DEPARTMENTS d WHERE d.DEPARTMENT_ID =e.DEPARTMENT_ID) as departamento,
        e.HIRE_DATE,
        (SELECT j.JOB_TITLE FROM HR.JOBS j WHERE j.JOB_ID = jh.JOB_ID) as funcao_historico,
        (SELECT d.DEPARTMENT_NAME FROM HR.DEPARTMENTS d WHERE d.DEPARTMENT_ID =jh.DEPARTMENT_ID) as departamento_historico,
        jh.START_DATE,
        jh.END_DATE
    FROM HR.EMPLOYEES e LEFT JOIN
        HR.JOB_HISTORY jh ON e.EMPLOYEE_ID = jh.EMPLOYEE_ID
    ORDER BY FULL_NAME, jh.START_DATE DESC


/* 3.
 * Apresentar apenas uma coluna de data
 * Juntar em coluna única e.[HIRE_DATE] e j.[START_DATE]
 * Fazer o mesmo query anterior
 * 1. Usar 'Replace' por comparação de colunas entre tabelas
 * 2. Usar junção vertical
 */
-- 3.1. 
 SELECT e.LAST_NAME + ', ' + e.FIRST_NAME as FULL_NAME,
        e.EMPLOYEE_ID,
        (SELECT j.JOB_TITLE FROM HR.JOBS j WHERE j.JOB_ID = e.JOB_ID) as funcao,
        (SELECT d.DEPARTMENT_NAME FROM HR.DEPARTMENTS d WHERE d.DEPARTMENT_ID =e.DEPARTMENT_ID) as departamento,
        (SELECT j.JOB_TITLE FROM HR.JOBS j WHERE j.JOB_ID = jh.JOB_ID) as funcao_historico,
        (SELECT d.DEPARTMENT_NAME FROM HR.DEPARTMENTS d WHERE d.DEPARTMENT_ID =jh.DEPARTMENT_ID) as departamento_historico,
        ISNULL(jh.START_DATE,e.HIRE_DATE),
        jh.END_DATE
    FROM HR.EMPLOYEES e LEFT JOIN
        HR.JOB_HISTORY jh ON e.EMPLOYEE_ID = jh.EMPLOYEE_ID
    ORDER BY FULL_NAME, jh.START_DATE

-- 3.2. 
SELECT e.LAST_NAME +', '+ e.FIRST_NAME AS FULL_NAME,
        e.EMPLOYEE_ID,
        (SELECT jk.job_title FROM HR.jobs AS jk
            WHERE jk.job_id = e.job_id) AS job_title,
        (SELECT d.DEPARTMENT_NAME FROM HR.DEPARTMENTS d
            WHERE d.DEPARTMENT_ID = e.DEPARTMENT_ID) AS Departement_Name,
        e.HIRE_DATE,
        'Actual' AS END_DATE
    FROM HR.EMPLOYEES e
UNION
SELECT 
    (SELECT e2.LAST_NAME +', '+ e2.FIRST_NAME FROM HR.EMPLOYEES e2 WHERE e2.EMPLOYEE_ID = j.EMPLOYEE_ID) ,
    j.EMPLOYEE_ID,
    (SELECT jk.job_title FROM HR.jobs AS jk
        WHERE jk.job_id = j.job_id),
    (SELECT d.DEPARTMENT_NAME FROM HR.DEPARTMENTS d
        WHERE d.DEPARTMENT_ID = j.DEPARTMENT_ID),
    j.START_DATE,
    CAST(j.END_DATE  as VARCHAR(12))
 FROM HR.JOB_HISTORY AS j
ORDER BY 1, HIRE_DATE

/* 4. Colocar o historico completo numa view */
GO
CREATE VIEW vw_full_history AS 
    SELECT e.LAST_NAME +', '+ e.FIRST_NAME AS FULL_NAME,
            e.EMPLOYEE_ID,
            (SELECT jk.job_title FROM HR.jobs AS jk
                WHERE jk.job_id = e.job_id) AS job_title,
            (SELECT d.DEPARTMENT_NAME FROM HR.DEPARTMENTS d
                WHERE d.DEPARTMENT_ID = e.DEPARTMENT_ID) AS Departement_Name,
            e.HIRE_DATE,
            'Actual' AS END_DATE
        FROM HR.EMPLOYEES e
    UNION
    SELECT 
        (SELECT e2.LAST_NAME +', '+ e2.FIRST_NAME FROM HR.EMPLOYEES e2 WHERE e2.EMPLOYEE_ID = j.EMPLOYEE_ID) ,
        j.EMPLOYEE_ID,
        (SELECT jk.job_title FROM HR.jobs AS jk
            WHERE jk.job_id = j.job_id),
        (SELECT d.DEPARTMENT_NAME FROM HR.DEPARTMENTS d
            WHERE d.DEPARTMENT_ID = j.DEPARTMENT_ID),
        j.START_DATE,
        CAST(j.END_DATE  as VARCHAR(12))
    FROM HR.JOB_HISTORY AS j;

GO
SELECT * FROM vw_full_history

-- DROP VIEW vw_full_history
-- GO

/* 5. Inserir dados no historico 
 * passar o departamento actual para[JOB_HISTORY] 
 * inserir nova função
 */
INSERT INTO HR.JOB_HISTORY
    VALUES(200
            ,(SELECT e.HIRE_DATE FROM HR.EMPLOYEES e WHERE e.EMPLOYEE_ID = 200)
            ,GETDATE()
            ,(SELECT e.JOB_ID FROM HR.EMPLOYEES e WHERE e.EMPLOYEE_ID = 200)
            ,(SELECT e.DEPARTMENT_ID FROM HR.EMPLOYEES e WHERE e.EMPLOYEE_ID = 200)
    )
UPDATE HR.EMPLOYEES
    SET  DEPARTMENT_ID = 60
        ,HIRE_DATE = GETDATE() 
WHERE EMPLOYEE_ID = 200

SELECT * FROM vw_full_history fh WHERE fh.EMPLOYEE_ID = 200 ORDER BY HIRE_DATE DESC

/* 6. O mesmo do exercício anterior utilizando TRANSACTION */
BEGIN TRANSACTION
    INSERT INTO HR.JOB_HISTORY
        VALUES(200
                ,(SELECT e.HIRE_DATE FROM HR.EMPLOYEES e WHERE e.EMPLOYEE_ID = 200)
                ,GETDATE()
                ,(SELECT e.JOB_ID FROM HR.EMPLOYEES e WHERE e.EMPLOYEE_ID = 200)
                ,(SELECT e.DEPARTMENT_ID FROM HR.EMPLOYEES e WHERE e.EMPLOYEE_ID = 200)
        )
    UPDATE HR.EMPLOYEES
        SET  DEPARTMENT_ID = 60
            ,HIRE_DATE = GETDATE() 
    WHERE EMPLOYEE_ID = 200
COMMIT

SELECT * FROM vw_full_history fh WHERE fh.EMPLOYEE_ID = 200 ORDER BY HIRE_DATE DESC

/* 7. O mesmo do exercício anterior com controlo de erros */
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @today DATE = CAST(GETDATE() AS DATE);

    -- Um único SELECT no insert que lê a linha do empregado 200.
    INSERT INTO HR.JOB_HISTORY (EMPLOYEE_ID, START_DATE, END_DATE, JOB_ID, DEPARTMENT_ID)
    SELECT e.EMPLOYEE_ID, e.HIRE_DATE, @today, e.JOB_ID, e.DEPARTMENT_ID
    FROM   HR.EMPLOYEES AS e
    WHERE  e.EMPLOYEE_ID = 200;

    UPDATE HR.EMPLOYEES
    SET    DEPARTMENT_ID = 60,
           HIRE_DATE     = @today
    WHERE  EMPLOYEE_ID = 200;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    SELECT 'erro ' + CAST(ERROR_NUMBER() AS VARCHAR(6))
         + ' na linha ' + CAST(ERROR_LINE() AS VARCHAR(4))
         + ': ' + ERROR_MESSAGE() AS erro;

    IF @@TRANCOUNT <> 0 ROLLBACK TRANSACTION;
END CATCH
GO

SELECT * FROM vw_full_history fh WHERE fh.EMPLOYEE_ID = 200 ORDER BY HIRE_DATE DESC

-- Reverter actualização de funcionário (com transação e controlo de erros)
-- atenção à data, utiliza-se a mesma abrodagem da inserção que pode não resultar se a reversão for realizada em data diferente da inserção
BEGIN TRY
    BEGIN TRANSACTION
        UPDATE hr.EMPLOYEES
            SET  HIRE_DATE = (SELECT jh.START_DATE FROM HR.JOB_HISTORY jh WHERE jh.EMPLOYEE_ID = 200 AND jh.END_DATE = CAST(GETDATE() AS DATE))
                ,DEPARTMENT_ID = (SELECT jh.DEPARTMENT_ID FROM HR.JOB_HISTORY jh WHERE jh.EMPLOYEE_ID = 200 AND jh.END_DATE = CAST(GETDATE() AS DATE))
                ,JOB_ID = (SELECT jh.JOB_ID FROM HR.JOB_HISTORY jh WHERE jh.EMPLOYEE_ID = 200 AND jh.END_DATE = CAST(GETDATE() AS DATE))
            WHERE EMPLOYEE_ID = 200
        DELETE FROM HR.JOB_HISTORY
            WHERE EMPLOYEE_ID = 200 AND END_DATE = CAST(GETDATE() AS DATE)  
    COMMIT
END TRY
BEGIN CATCH
    SELECT 'erro '+ CAST(ERROR_NUMBER() AS VARCHAR(6)) +' na linha '+CAST(ERROR_LINE() AS VARCHAR(4))+': '+ERROR_MESSAGE() as erro
    IF @@TRANCOUNT <> 0 ROLLBACK;
END CATCH
GO
   

SELECT * FROM vw_full_history fh WHERE fh.EMPLOYEE_ID = 200 ORDER BY HIRE_DATE DESC