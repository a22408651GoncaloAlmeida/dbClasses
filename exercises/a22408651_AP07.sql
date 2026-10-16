/* =====================================================================
   BD - Lesson 07: Referential Integrity and Foreign Keys
   Autonomous Practice AP07
   Student: Gonçalo Almeida - a22408651
   Database: BikeStores   Schema: sales
   ===================================================================== 
*/

USE BikeStores;
GO

DROP TABLE IF EXISTS sales.visit_note;
DROP TABLE IF EXISTS sales.service_visit;
DROP TABLE IF EXISTS sales.service_plan;
DROP TABLE IF EXISTS sales.warranty_claim;
DROP TABLE IF EXISTS sales.claim_category;
GO


-- A1. Add the customer relationship

-- A1.1 Criar a tabela com PK
CREATE TABLE sales.warranty_claim
(
    claim_id     INT         NOT NULL,
    customer_id  INT         NOT NULL,
    staff_id     INT         NULL,
    product_code VARCHAR(20) NOT NULL,
    opened_on    DATE        NOT NULL,
    CONSTRAINT pk_warranty_claim PRIMARY KEY (claim_id)
);
GO

-- A1.2 Confirmar se as colunas customer são compativeis
SELECT TABLE_NAME, COLUMN_NAME, DATA_TYPE, IS_NULLABLE
FROM   INFORMATION_SCHEMA.COLUMNS
WHERE  TABLE_SCHEMA = 'sales'
  AND  COLUMN_NAME  = 'customer_id'
  AND  TABLE_NAME IN ('warranty_claim', 'customers');
GO

-- A1.3 Confirmar que não existem orfãos
SELECT COUNT(*) AS orphan_customer_rows
FROM   sales.warranty_claim
WHERE  customer_id NOT IN (SELECT customer_id FROM sales.customers);
GO

-- A1.4 Adicionar uma FK
ALTER TABLE sales.warranty_claim
    ADD CONSTRAINT fk_warranty_claim_customers
    FOREIGN KEY (customer_id) REFERENCES sales.customers (customer_id);
GO

-- A1.5 Estado (enabled / trusted) e ações
SELECT name, is_disabled, is_not_trusted,
       delete_referential_action_desc, update_referential_action_desc
FROM   sys.foreign_keys
WHERE  name = 'fk_warranty_claim_customers';

-- A1.6 Mapeamento das colunas
SELECT constraint_column_id                                   AS ordinal,
       COL_NAME(parent_object_id, parent_column_id)           AS child_column,
       OBJECT_NAME(referenced_object_id)                      AS parent_table,
       COL_NAME(referenced_object_id, referenced_column_id)   AS parent_column
FROM   sys.foreign_key_columns
WHERE  constraint_object_id = OBJECT_ID('sales.fk_warranty_claim_customers');
GO


-- A2. Add the staff relationship

-- A2.1 Validar os tipos, ambos devem ser int. Child é nullable, parent não.
SELECT TABLE_NAME, COLUMN_NAME, DATA_TYPE, IS_NULLABLE
FROM   INFORMATION_SCHEMA.COLUMNS
WHERE  TABLE_SCHEMA = 'sales'
  AND  COLUMN_NAME  = 'staff_id'
  AND  TABLE_NAME IN ('warranty_claim', 'staffs');
GO

-- A2.2 Confirmar que não existem orfãos
SELECT COUNT(*) AS orphan_staff_rows
FROM   sales.warranty_claim
WHERE  staff_id IS NOT NULL
  AND  staff_id NOT IN (SELECT staff_id FROM sales.staffs);
GO

-- A2.3 Adicionar uma FK
ALTER TABLE sales.warranty_claim
    ADD CONSTRAINT fk_warranty_claim_staffs
    FOREIGN KEY (staff_id) REFERENCES sales.staffs (staff_id);
GO

-- A2.4 Estado e ações das duas FKs
SELECT name, is_disabled, is_not_trusted,
       delete_referential_action_desc, update_referential_action_desc
FROM   sys.foreign_keys
WHERE  parent_object_id = OBJECT_ID('sales.warranty_claim');

-- A2.5 Mapeamento das duas constraints
SELECT OBJECT_NAME(constraint_object_id)                      AS fk_name,
       constraint_column_id                                   AS ordinal,
       COL_NAME(parent_object_id, parent_column_id)           AS child_column,
       OBJECT_NAME(referenced_object_id)                      AS parent_table,
       COL_NAME(referenced_object_id, referenced_column_id)   AS parent_column
FROM   sys.foreign_key_columns
WHERE  parent_object_id = OBJECT_ID('sales.warranty_claim');
GO


-- A3. Insert with active foreign keys

-- A3.1 Escolher ids existentes com queries escalares e inserir uma claim
DECLARE @customer_id INT = (SELECT MIN(customer_id) FROM sales.customers);
DECLARE @staff_id    INT = (SELECT MIN(staff_id)    FROM sales.staffs);

INSERT INTO sales.warranty_claim (claim_id, customer_id, staff_id, product_code, opened_on)
VALUES (1, @customer_id, @staff_id, 'BIKE-0001', '2026-01-10');
GO

-- A3.2 Insert inválido (comentado): o customer_id não existe
-- Erro esperado 547: o INSERT entra em conflito com a FOREIGN KEY
-- "fk_warranty_claim_customers". Não existe a linha pai em sales.customers,
-- por isso a linha é rejeitada e nada fica guardado.
/*
INSERT INTO sales.warranty_claim (claim_id, customer_id, staff_id, product_code, opened_on)
VALUES (900, (SELECT MAX(customer_id) + 1000 FROM sales.customers), NULL, 'BIKE-BAD', '2026-01-11');
*/

-- A3.3 Verificação: existe exatamente uma claim e a inválida (900) não existe
SELECT * FROM sales.warranty_claim;

SELECT COUNT(*) AS invalid_rows          -- esperado: 0
FROM   sales.warranty_claim
WHERE  claim_id = 900;
GO


-- A4. Insert and update with active foreign keys

-- A4.1 Segunda claim: outro customer existente e staff NULL (permitido)
DECLARE @customer2 INT = (SELECT MAX(customer_id) FROM sales.customers);

INSERT INTO sales.warranty_claim (claim_id, customer_id, staff_id, product_code, opened_on)
VALUES (2, @customer2, NULL, 'BIKE-0002', '2026-01-12');
GO

-- A4.2 Pré-visualizar e depois atribuir outro staff existente
SELECT claim_id, customer_id, staff_id
FROM   sales.warranty_claim
WHERE  claim_id = 2;

DECLARE @staff2 INT = (SELECT MAX(staff_id) FROM sales.staffs);

UPDATE sales.warranty_claim
SET    staff_id = @staff2
WHERE  claim_id = 2;
GO

/* A4.3 Update inválido (comentado): o staff_id não existe
   Erro esperado 547: o UPDATE entra em conflito com a FOREIGN KEY
   "fk_warranty_claim_staffs". Ser nullable só significa que o valor NULL
   ("sem staff") é aceite. Qualquer valor NÃO nulo tem de existir em
   sales.staffs, por isso um id inexistente continua a ser rejeitado.

UPDATE sales.warranty_claim
SET    staff_id = (SELECT MAX(staff_id) + 1000 FROM sales.staffs)
WHERE  claim_id = 2;
*/

-- A4.4 Verificação: duas claims e as duas FKs continuam trusted
SELECT claim_id, customer_id, staff_id
FROM   sales.warranty_claim;

SELECT name, is_disabled, is_not_trusted
FROM   sys.foreign_keys
WHERE  parent_object_id = OBJECT_ID('sales.warranty_claim');
GO


-- A5. Delete under NO ACTION

-- A5.1 Criar a tabela de categorias e a coluna nullable na claim
CREATE TABLE sales.claim_category
(
    category_code VARCHAR(12) NOT NULL,
    CONSTRAINT pk_claim_category PRIMARY KEY (category_code)
);
GO

ALTER TABLE sales.warranty_claim ADD category_code VARCHAR(12) NULL;
GO

-- A5.2 Validar os tipos (ambos varchar(12)) e confirmar que não existem orfãos
SELECT TABLE_NAME, COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM   INFORMATION_SCHEMA.COLUMNS
WHERE  TABLE_SCHEMA = 'sales'
  AND  COLUMN_NAME  = 'category_code'
  AND  TABLE_NAME IN ('warranty_claim', 'claim_category');

SELECT COUNT(*) AS orphan_category_rows
FROM   sales.warranty_claim
WHERE  category_code IS NOT NULL
  AND  category_code NOT IN (SELECT category_code FROM sales.claim_category);
GO

-- A5.3 Adicionar a FK com as ações por defeito (NO ACTION)
ALTER TABLE sales.warranty_claim
    ADD CONSTRAINT fk_warranty_claim_claim_category
    FOREIGN KEY (category_code) REFERENCES sales.claim_category (category_code);
GO

-- A5.4 Inserir uma categoria e ligar a claim 1 a ela
INSERT INTO sales.claim_category (category_code) VALUES ('BATTERY');

UPDATE sales.warranty_claim
SET    category_code = 'BATTERY'
WHERE  claim_id = 1;
GO

-- A5.5 Evidência: ação NO_ACTION, enabled e trusted
SELECT name, is_disabled, is_not_trusted,
       delete_referential_action_desc, update_referential_action_desc
FROM   sys.foreign_keys
WHERE  name = 'fk_warranty_claim_claim_category';
GO

-- A5.6 Pré-visualizar as duas linhas envolvidas
SELECT * FROM sales.claim_category WHERE category_code = 'BATTERY';

SELECT claim_id, category_code
FROM   sales.warranty_claim
WHERE  category_code = 'BATTERY';
GO

-- A5.7 Apagar primeiro o pai (comentado)
-- Erro esperado 547: o DELETE entra em conflito com a constraint REFERENCE
-- "fk_warranty_claim_claim_category". Com NO ACTION não é possível apagar
-- uma linha pai que ainda tenha linhas filhas a referenciá-la.
/*
DELETE FROM sales.claim_category WHERE category_code = 'BATTERY';
*/

-- A5.8 Ordem segura: limpar a referência, pré-visualizar e apagar o pai
UPDATE sales.warranty_claim
SET    category_code = NULL
WHERE  claim_id = 1;

SELECT category_code
FROM   sales.claim_category
WHERE  category_code = 'BATTERY';

DELETE FROM sales.claim_category
WHERE  category_code = 'BATTERY';
GO

-- A5.9 Verificação: a claim mantém-se com categoria NULL e a categoria desapareceu
SELECT claim_id, category_code
FROM   sales.warranty_claim
WHERE  claim_id = 1;

SELECT COUNT(*) AS category_rows_left
FROM   sales.claim_category;
GO


-- A6. Compare a cascading deletion

-- A6.1 Recriar apenas a FK da categoria com ON DELETE CASCADE
ALTER TABLE sales.warranty_claim
    DROP CONSTRAINT fk_warranty_claim_claim_category;
GO

ALTER TABLE sales.warranty_claim
    ADD CONSTRAINT fk_warranty_claim_claim_category
    FOREIGN KEY (category_code) REFERENCES sales.claim_category (category_code)
    ON DELETE CASCADE;
GO

-- A6.2 Evidência: ação CASCADE, trusted e mapeamento
SELECT name, is_disabled, is_not_trusted,
       delete_referential_action_desc, update_referential_action_desc
FROM   sys.foreign_keys
WHERE  name = 'fk_warranty_claim_claim_category';

SELECT constraint_column_id                                   AS ordinal,
       COL_NAME(parent_object_id, parent_column_id)           AS child_column,
       COL_NAME(referenced_object_id, referenced_column_id)   AS parent_column
FROM   sys.foreign_key_columns
WHERE  constraint_object_id = OBJECT_ID('sales.fk_warranty_claim_claim_category');
GO

-- A6.3 Nova categoria e duas novas claims (customers existentes)
INSERT INTO sales.claim_category (category_code) VALUES ('RECALL');

DECLARE @c1 INT = (SELECT MIN(customer_id) FROM sales.customers);
DECLARE @c2 INT = (SELECT MAX(customer_id) FROM sales.customers);

INSERT INTO sales.warranty_claim (claim_id, customer_id, staff_id, product_code, opened_on, category_code)
VALUES (3, @c1, NULL, 'BIKE-0003', '2026-02-01', 'RECALL'),
       (4, @c2, NULL, 'BIKE-0004', '2026-02-02', 'RECALL');
GO

-- A6.4 Pré-visualizar o predicado e as claims dependentes (esperado: claims 3 e 4)
SELECT * FROM sales.claim_category WHERE category_code = 'RECALL';

SELECT claim_id, customer_id, category_code
FROM   sales.warranty_claim
WHERE  category_code = 'RECALL';
GO

-- A6.5 Apagar o pai: as duas claims dependentes são apagadas em cascata
DELETE FROM sales.claim_category
WHERE  category_code = 'RECALL';
GO

-- A6.6 Verificação: as claims 3 e 4 desapareceram e as originais mantêm-se
SELECT claim_id, category_code
FROM   sales.warranty_claim;

SELECT COUNT(*) AS recall_claims_left
FROM   sales.warranty_claim
WHERE  category_code = 'RECALL';
GO


-- A7. Remove foreign keys

-- A7.1 Metadados ANTES de remover as FKs
SELECT name, is_disabled, is_not_trusted,
       delete_referential_action_desc, update_referential_action_desc
FROM   sys.foreign_keys
WHERE  parent_object_id = OBJECT_ID('sales.warranty_claim');

SELECT OBJECT_NAME(constraint_object_id)                      AS fk_name,
       constraint_column_id                                   AS ordinal,
       COL_NAME(parent_object_id, parent_column_id)           AS child_column,
       OBJECT_NAME(referenced_object_id)                      AS parent_table,
       COL_NAME(referenced_object_id, referenced_column_id)   AS parent_column
FROM   sys.foreign_key_columns
WHERE  parent_object_id = OBJECT_ID('sales.warranty_claim');
GO

-- A7.2 Remover as três FKs (colunas e linhas não são afetadas)
ALTER TABLE sales.warranty_claim DROP CONSTRAINT fk_warranty_claim_customers;
ALTER TABLE sales.warranty_claim DROP CONSTRAINT fk_warranty_claim_staffs;
ALTER TABLE sales.warranty_claim DROP CONSTRAINT fk_warranty_claim_claim_category;
GO

-- A7.3 Verificação: zero FKs, colunas e linhas intactas
SELECT COUNT(*) AS fk_count
FROM   sys.foreign_keys
WHERE  parent_object_id = OBJECT_ID('sales.warranty_claim');

SELECT COLUMN_NAME
FROM   INFORMATION_SCHEMA.COLUMNS
WHERE  TABLE_SCHEMA = 'sales'
  AND  TABLE_NAME   = 'warranty_claim';

SELECT COUNT(*) AS rows_still_present
FROM   sales.warranty_claim;
GO


-- A8. Restore and trust one relationship

-- A8.1 Voltar a adicionar a FK do customer
ALTER TABLE sales.warranty_claim
    ADD CONSTRAINT fk_warranty_claim_customers
    FOREIGN KEY (customer_id) REFERENCES sales.customers (customer_id);
GO

-- A8.2 Desativar a FK para um teste controlado
ALTER TABLE sales.warranty_claim
    NOCHECK CONSTRAINT fk_warranty_claim_customers;
GO

-- A8.3 Com a FK desativada, é possível inserir uma claim órfã
INSERT INTO sales.warranty_claim (claim_id, customer_id, staff_id, product_code, opened_on)
VALUES (99, (SELECT MAX(customer_id) + 1000 FROM sales.customers), NULL, 'BIKE-ORPH', '2026-03-01');
GO

-- A8.4 Detetar a linha órfã com uma subquery (esperado: claim 99)
SELECT claim_id, customer_id
FROM   sales.warranty_claim
WHERE  customer_id NOT IN (SELECT customer_id FROM sales.customers);
GO

-- A8.5 Remover apenas a órfã: pré-visualizar e depois apagar
SELECT claim_id, customer_id
FROM   sales.warranty_claim
WHERE  claim_id = 99;

DELETE FROM sales.warranty_claim
WHERE  claim_id = 99;
GO

-- A8.6 Ativar a FK e validar todas as linhas guardadas, para ficar trusted
ALTER TABLE sales.warranty_claim
    WITH CHECK CHECK CONSTRAINT fk_warranty_claim_customers;
GO

-- A8.7 Registar o estado (esperado: is_disabled = 0 e is_not_trusted = 0) e confirmar 0 órfãs
SELECT name, is_disabled, is_not_trusted
FROM   sys.foreign_keys
WHERE  name = 'fk_warranty_claim_customers';

SELECT COUNT(*) AS orphan_rows           -- esperado: 0
FROM   sales.warranty_claim
WHERE  customer_id NOT IN (SELECT customer_id FROM sales.customers);
GO

-- A8.8 Remover a FK explicitamente e verificar (esperado: 0 linhas)
ALTER TABLE sales.warranty_claim DROP CONSTRAINT fk_warranty_claim_customers;
GO

SELECT name
FROM   sys.foreign_keys
WHERE  name = 'fk_warranty_claim_customers';
GO

-- A8.9 Limpeza: remover as duas tabelas de prática
DROP TABLE sales.warranty_claim;
DROP TABLE sales.claim_category;
GO

-- A8.10 Verificação: as tabelas já não existem (esperado: 0 linhas)
SELECT TABLE_NAME
FROM   INFORMATION_SCHEMA.TABLES
WHERE  TABLE_SCHEMA = 'sales'
  AND  TABLE_NAME IN ('warranty_claim', 'claim_category');
GO


-- A9. Design a three-table dependency chain

-- A9.1 Criar as três tabelas com PK e ainda sem FKs
CREATE TABLE sales.service_plan
(
    plan_id     INT          NOT NULL,
    plan_name   VARCHAR(50)  NOT NULL,
    monthly_fee DECIMAL(8,2) NOT NULL,
    CONSTRAINT pk_service_plan PRIMARY KEY (plan_id)
);

CREATE TABLE sales.service_visit
(
    visit_id   INT  NOT NULL,
    plan_id    INT  NOT NULL,
    visit_date DATE NOT NULL,
    CONSTRAINT pk_service_visit PRIMARY KEY (visit_id)
);

CREATE TABLE sales.visit_note
(
    note_id   INT          NOT NULL,
    visit_id  INT          NOT NULL,
    note_text VARCHAR(200) NOT NULL,
    CONSTRAINT pk_visit_note PRIMARY KEY (note_id)
);
GO

-- A9.2 Validar os tipos dos dois pares (plan_id e visit_id), todos devem ser int
SELECT TABLE_NAME, COLUMN_NAME, DATA_TYPE
FROM   INFORMATION_SCHEMA.COLUMNS
WHERE  TABLE_SCHEMA = 'sales'
  AND  COLUMN_NAME IN ('plan_id', 'visit_id')
  AND  TABLE_NAME  IN ('service_plan', 'service_visit', 'visit_note');
GO

-- A9.3 Validar as linhas existentes (esperado: 0 e 0)
SELECT COUNT(*) AS orphan_visits
FROM   sales.service_visit
WHERE  plan_id NOT IN (SELECT plan_id FROM sales.service_plan);

SELECT COUNT(*) AS orphan_notes
FROM   sales.visit_note
WHERE  visit_id NOT IN (SELECT visit_id FROM sales.service_visit);
GO

-- A9.4 Adicionar exatamente duas FKs
ALTER TABLE sales.service_visit
    ADD CONSTRAINT fk_service_visit_service_plan
    FOREIGN KEY (plan_id) REFERENCES sales.service_plan (plan_id);

ALTER TABLE sales.visit_note
    ADD CONSTRAINT fk_visit_note_service_visit
    FOREIGN KEY (visit_id) REFERENCES sales.service_visit (visit_id);
GO

-- A9.5 Inserir uma cadeia completa por ordem de dependência (master primeiro)
INSERT INTO sales.service_plan  (plan_id, plan_name, monthly_fee) VALUES (1, 'Annual Basic', 19.90);
INSERT INTO sales.service_visit (visit_id, plan_id, visit_date)   VALUES (1, 1, '2026-04-01');
INSERT INTO sales.visit_note    (note_id, visit_id, note_text)    VALUES (1, 1, 'Chain lubricated; brakes adjusted.');
GO

-- A9.6 Evidência antes da limpeza: uma linha por tabela
SELECT 'service_plan'  AS table_name, COUNT(*) AS row_count FROM sales.service_plan
UNION ALL
SELECT 'service_visit', COUNT(*) FROM sales.service_visit
UNION ALL
SELECT 'visit_note',    COUNT(*) FROM sales.visit_note;

-- A9.7 Evidência: as três chaves primárias
SELECT TABLE_NAME, CONSTRAINT_NAME
FROM   INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE  TABLE_SCHEMA = 'sales'
  AND  CONSTRAINT_TYPE = 'PRIMARY KEY'
  AND  TABLE_NAME IN ('service_plan', 'service_visit', 'visit_note');

-- A9.8 Evidência: as duas FKs, enabled e trusted, e respetivas ações
SELECT name, is_disabled, is_not_trusted,
       delete_referential_action_desc, update_referential_action_desc
FROM   sys.foreign_keys
WHERE  parent_object_id IN (OBJECT_ID('sales.service_visit'), OBJECT_ID('sales.visit_note'));

-- A9.9 Evidência: mapeamento das colunas
SELECT OBJECT_NAME(constraint_object_id)                      AS fk_name,
       constraint_column_id                                   AS ordinal,
       OBJECT_NAME(parent_object_id)                          AS slave_table,
       COL_NAME(parent_object_id, parent_column_id)           AS slave_column,
       OBJECT_NAME(referenced_object_id)                      AS master_table,
       COL_NAME(referenced_object_id, referenced_column_id)   AS master_column
FROM   sys.foreign_key_columns
WHERE  parent_object_id IN (OBJECT_ID('sales.service_visit'), OBJECT_ID('sales.visit_note'));
GO

/* A9.10 Identificação de master e slave
   Relação 1: service_plan  = MASTER (tabela referenciada, tem a PK plan_id)
              service_visit = SLAVE  (tabela que referencia, tem a FK plan_id)
   Relação 2: service_visit = MASTER (tabela referenciada, tem a PK visit_id)
              visit_note    = SLAVE  (tabela que referencia, tem a FK visit_id)
   A tabela service_visit é slave numa relação e master na outra. */

-- A9.11 Remover os dados na ordem inversa e segura (slave primeiro), com pré-visualização
SELECT * FROM sales.visit_note    WHERE note_id  = 1;
DELETE FROM sales.visit_note      WHERE note_id  = 1;

SELECT * FROM sales.service_visit WHERE visit_id = 1;
DELETE FROM sales.service_visit   WHERE visit_id = 1;

SELECT * FROM sales.service_plan  WHERE plan_id  = 1;
DELETE FROM sales.service_plan    WHERE plan_id  = 1;
GO

-- A9.12 Remover as três tabelas por ordem de dependência segura
DROP TABLE sales.visit_note;
DROP TABLE sales.service_visit;
DROP TABLE sales.service_plan;
GO

-- A9.13 Verificação: as tabelas já não existem (esperado: 0 linhas)
SELECT TABLE_NAME
FROM   INFORMATION_SCHEMA.TABLES
WHERE  TABLE_SCHEMA = 'sales'
  AND  TABLE_NAME IN ('service_plan', 'service_visit', 'visit_note');
GO

-- Verificação final: nenhum objeto de prática ficou na base de dados (esperado: 0 linhas)
SELECT TABLE_NAME
FROM   INFORMATION_SCHEMA.TABLES
WHERE  TABLE_SCHEMA = 'sales'
  AND  TABLE_NAME IN ('warranty_claim', 'claim_category',
                      'service_plan', 'service_visit', 'visit_note');
GO