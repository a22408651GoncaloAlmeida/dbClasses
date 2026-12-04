-- ============================================================
-- Bases de Dados 2026 - Trabalho Prático (SGD)
-- Ficheiro: BD26_a22408651_P1.sql
-- Grupo: Gonçalo Almeida (a22408651)
-- Autores: a22408651
-- SGBD: MS-SQL Server
-- ============================================================

CREATE DATABASE BD26_a22408651;
GO

USE BD26_a22408651;
GO

DROP TABLE IF EXISTS Notificacao;
DROP TABLE IF EXISTS Tarefa;
DROP TABLE IF EXISTS HistoricoEstado;
DROP TABLE IF EXISTS RegraEncaminhamento;
DROP TABLE IF EXISTS Certidao;
DROP TABLE IF EXISTS Fatura;
DROP TABLE IF EXISTS ArquivoFisico;
DROP TABLE IF EXISTS Documento;
DROP TABLE IF EXISTS PadraoProcesso;
DROP TABLE IF EXISTS Utilizador;
DROP TABLE IF EXISTS UnidadeOrganica;
DROP TABLE IF EXISTS FormaAquisicao;
DROP TABLE IF EXISTS Estado;
DROP TABLE IF EXISTS TipoDocumento;
GO


-- ============================================================
-- ETAPA 1 - EXERCÍCIOS 5 e 6: DDL + CONSTRAINTS
-- ============================================================

CREATE TABLE TipoDocumento (
    id_tipo_documento INT NOT NULL,
    nome              NVARCHAR(100) NOT NULL,
    CONSTRAINT PK_TipoDocumento PRIMARY KEY (id_tipo_documento),
    CONSTRAINT UQ_TipoDocumento_nome UNIQUE (nome)   -- 1.4
);

CREATE TABLE Estado (
    id_estado INT NOT NULL,
    nome      NVARCHAR(100) NOT NULL,
    CONSTRAINT PK_Estado PRIMARY KEY (id_estado),
    CONSTRAINT UQ_Estado_nome UNIQUE (nome)   -- 1.4
);

CREATE TABLE FormaAquisicao (
    id_forma_aquisicao INT NOT NULL,
    nome               NVARCHAR(100) NOT NULL,
    CONSTRAINT PK_FormaAquisicao PRIMARY KEY (id_forma_aquisicao),
    CONSTRAINT UQ_FormaAquisicao_nome UNIQUE (nome)
);

CREATE TABLE UnidadeOrganica (
    id_uo          INT NOT NULL,
    nome           NVARCHAR(100) NOT NULL,
    id_uo_superior INT NULL,   -- UO acima na hierarquia (NULL = Direção Geral)
    CONSTRAINT PK_UnidadeOrganica PRIMARY KEY (id_uo),
    CONSTRAINT UQ_UnidadeOrganica_nome UNIQUE (nome),   -- 1.4
    CONSTRAINT FK_UnidadeOrganica_superior FOREIGN KEY (id_uo_superior)
        REFERENCES UnidadeOrganica (id_uo),
    CONSTRAINT CK_UnidadeOrganica_superior CHECK (id_uo_superior <> id_uo)
);

CREATE TABLE Utilizador (
    id_utilizador INT NOT NULL,
    nome          NVARCHAR(100) NOT NULL,
    email         NVARCHAR(150) NOT NULL,
    telemovel     NVARCHAR(20) NULL,
    id_uo         INT NOT NULL,
    responsavel   CHAR(1) NOT NULL,   -- 'S' = responsável da sua UO
    CONSTRAINT PK_Utilizador PRIMARY KEY (id_utilizador),
    CONSTRAINT UQ_Utilizador_email UNIQUE (email),
    CONSTRAINT CK_Utilizador_email CHECK (email LIKE '%_@_%._%'),
    CONSTRAINT CK_Utilizador_responsavel CHECK (responsavel IN ('S', 'N')),
    CONSTRAINT FK_Utilizador_uo FOREIGN KEY (id_uo)
        REFERENCES UnidadeOrganica (id_uo)
);

CREATE TABLE PadraoProcesso (
    id_padrao_processo INT NOT NULL,
    nome               NVARCHAR(100) NOT NULL,
    id_tipo_documento  INT NOT NULL,
    CONSTRAINT PK_PadraoProcesso PRIMARY KEY (id_padrao_processo),
    CONSTRAINT UQ_PadraoProcesso_nome UNIQUE (nome),
    CONSTRAINT FK_PadraoProcesso_tipo FOREIGN KEY (id_tipo_documento)
        REFERENCES TipoDocumento (id_tipo_documento)
);

CREATE TABLE Documento (
    id_documento       INT NOT NULL,
    descricao          NVARCHAR(255) NOT NULL,
    data_criacao       DATE NOT NULL,
    data_insercao      DATETIME NOT NULL,   -- data e hora
    id_tipo_documento  INT NOT NULL,
    id_forma_aquisicao INT NOT NULL,
    id_uo              INT NULL,       -- só é preenchida na classificação
    id_utilizador      INT NOT NULL,   -- quem registou o documento
    id_padrao_processo INT NULL,       -- escolhido depois pelo secretariado
    CONSTRAINT PK_Documento PRIMARY KEY (id_documento),
    -- par único usado pelas FK compostas da Fatura e da Certidão (2.6 e 2.7)
    CONSTRAINT UQ_Documento_id_tipo UNIQUE (id_documento, id_tipo_documento),
    CONSTRAINT CK_Documento_descricao CHECK (descricao <> ''),               -- 1.1
    CONSTRAINT CK_Documento_data_criacao CHECK (data_criacao = '2020-01-01'), -- 1.2
    CONSTRAINT CK_Documento_data_insercao CHECK (data_insercao <= GETDATE()), -- 1.3
    CONSTRAINT FK_Documento_tipo FOREIGN KEY (id_tipo_documento)
        REFERENCES TipoDocumento (id_tipo_documento),
    CONSTRAINT FK_Documento_forma FOREIGN KEY (id_forma_aquisicao)
        REFERENCES FormaAquisicao (id_forma_aquisicao),
    CONSTRAINT FK_Documento_uo FOREIGN KEY (id_uo)
        REFERENCES UnidadeOrganica (id_uo),
    CONSTRAINT FK_Documento_utilizador FOREIGN KEY (id_utilizador)
        REFERENCES Utilizador (id_utilizador),
    CONSTRAINT FK_Documento_padrao FOREIGN KEY (id_padrao_processo)
        REFERENCES PadraoProcesso (id_padrao_processo)
);

-- Só para os documentos que chegaram em papel
CREATE TABLE ArquivoFisico (
    id_arquivo_fisico   INT NOT NULL,
    id_documento        INT NOT NULL,
    referencia_catalogo NVARCHAR(50) NOT NULL,
    localizacao         NVARCHAR(150) NOT NULL,
    data_arquivo        DATE NOT NULL,
    CONSTRAINT PK_ArquivoFisico PRIMARY KEY (id_arquivo_fisico),
    CONSTRAINT UQ_ArquivoFisico_documento UNIQUE (id_documento),
    CONSTRAINT UQ_ArquivoFisico_referencia UNIQUE (referencia_catalogo),
    CONSTRAINT FK_ArquivoFisico_documento FOREIGN KEY (id_documento)
        REFERENCES Documento (id_documento)
);

-- 2.6: os 5 campos da fatura.
-- id_documento + id_tipo_documento ligam a fatura ao seu documento (FK composta);
-- o CHECK obriga o tipo a ser 1 (Fatura), por isso só documentos do tipo Fatura têm fatura.
CREATE TABLE Fatura (
    id_documento      INT NOT NULL,
    id_tipo_documento INT NOT NULL,
    numero_documento  NVARCHAR(30) NOT NULL,
    nipc_vendedor     CHAR(9) NOT NULL,
    nif_comprador     CHAR(9) NOT NULL,
    data_fatura       DATE NOT NULL,
    valor_total       DECIMAL(12, 2) NOT NULL,
    CONSTRAINT PK_Fatura PRIMARY KEY (id_documento),
    CONSTRAINT CK_Fatura_tipo CHECK (id_tipo_documento = 1),
    CONSTRAINT FK_Fatura_documento FOREIGN KEY (id_documento, id_tipo_documento)
        REFERENCES Documento (id_documento, id_tipo_documento),
    CONSTRAINT UQ_Fatura_numero UNIQUE (nipc_vendedor, numero_documento),
    -- NIF/NIPC: exatamente 9 algarismos
    CONSTRAINT CK_Fatura_nipc_vendedor CHECK (nipc_vendedor LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),
    CONSTRAINT CK_Fatura_nif_comprador CHECK (nif_comprador LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),
    CONSTRAINT CK_Fatura_valor CHECK (valor_total > 0)
);

-- 2.7: os 3 campos da certidão (mesma ideia da fatura, com o tipo 2 = Certidão)
CREATE TABLE Certidao (
    id_documento      INT NOT NULL,
    id_tipo_documento INT NOT NULL,
    numero_documento  NVARCHAR(30) NOT NULL,
    nome_certidao     NVARCHAR(150) NOT NULL,
    data_expiracao    DATE NOT NULL,
    CONSTRAINT PK_Certidao PRIMARY KEY (id_documento),
    CONSTRAINT CK_Certidao_tipo CHECK (id_tipo_documento = 2),
    CONSTRAINT FK_Certidao_documento FOREIGN KEY (id_documento, id_tipo_documento)
        REFERENCES Documento (id_documento, id_tipo_documento),
    CONSTRAINT UQ_Certidao_numero UNIQUE (numero_documento)
);

-- "Num documento com o padrão X, quando chega ao estado Y,
--  a UO Z recebe-o e tem de fazer a ação."
CREATE TABLE RegraEncaminhamento (
    id_regra           INT NOT NULL,
    id_padrao_processo INT NOT NULL,
    id_estado          INT NOT NULL,        -- estado que dispara a regra
    id_uo              INT NULL,            -- NULL = UO do próprio documento
    modo_envio         NVARCHAR(15) NOT NULL,
    acao               NVARCHAR(30) NOT NULL,
    prazo_dias         INT NULL,            -- NULL = sem limite de tempo
    valor_minimo       DECIMAL(12, 2) NULL, -- só faturas acima deste valor (NULL = todas)
    CONSTRAINT PK_RegraEncaminhamento PRIMARY KEY (id_regra),
    CONSTRAINT CK_RegraEncaminhamento_modo CHECK (modo_envio IN ('COPIA', 'NOTIFICACAO')),
    CONSTRAINT CK_RegraEncaminhamento_acao CHECK (acao IN ('Validar', 'Informar', 'Autorizar pagamento')),
    CONSTRAINT CK_RegraEncaminhamento_prazo CHECK (prazo_dias > 0),
    CONSTRAINT CK_RegraEncaminhamento_valor CHECK (valor_minimo > 0),
    CONSTRAINT FK_RegraEncaminhamento_padrao FOREIGN KEY (id_padrao_processo)
        REFERENCES PadraoProcesso (id_padrao_processo),
    CONSTRAINT FK_RegraEncaminhamento_estado FOREIGN KEY (id_estado)
        REFERENCES Estado (id_estado),
    CONSTRAINT FK_RegraEncaminhamento_uo FOREIGN KEY (id_uo)
        REFERENCES UnidadeOrganica (id_uo)
);

-- Workflow: cada linha é uma mudança de estado.
-- O estado atual de um documento é o seu último registo aqui.
CREATE TABLE HistoricoEstado (
    id_historico  INT NOT NULL,
    id_documento  INT NOT NULL,
    id_estado     INT NOT NULL,
    id_utilizador INT NOT NULL,   -- quem mudou o estado
    data_hora     DATETIME NOT NULL,
    CONSTRAINT PK_HistoricoEstado PRIMARY KEY (id_historico),
    CONSTRAINT FK_HistoricoEstado_documento FOREIGN KEY (id_documento)
        REFERENCES Documento (id_documento),
    CONSTRAINT FK_HistoricoEstado_estado FOREIGN KEY (id_estado)
        REFERENCES Estado (id_estado),
    CONSTRAINT FK_HistoricoEstado_utilizador FOREIGN KEY (id_utilizador)
        REFERENCES Utilizador (id_utilizador)
);

CREATE TABLE Tarefa (
    id_tarefa        INT NOT NULL,
    id_documento     INT NOT NULL,
    id_regra         INT NOT NULL,
    id_utilizador    INT NOT NULL,   -- quem tem de fazer a tarefa
    data_atribuicao  DATE NOT NULL,
    data_limite      DATE NULL,      -- NULL = sem limite de tempo
    data_conclusao   DATE NULL,
    estado_tarefa    NVARCHAR(15) NOT NULL,
    id_tarefa_origem INT NULL,       -- tarefa que foi escalada para esta
    CONSTRAINT PK_Tarefa PRIMARY KEY (id_tarefa),
    CONSTRAINT CK_Tarefa_estado CHECK (estado_tarefa IN ('PENDENTE', 'CONCLUIDA', 'ESCALADA')),
    CONSTRAINT CK_Tarefa_limite CHECK (data_limite >= data_atribuicao),
    CONSTRAINT CK_Tarefa_conclusao CHECK (
        (estado_tarefa = 'CONCLUIDA' AND data_conclusao IS NOT NULL)
     OR (estado_tarefa <> 'CONCLUIDA' AND data_conclusao IS NULL)),
    CONSTRAINT FK_Tarefa_documento FOREIGN KEY (id_documento)
        REFERENCES Documento (id_documento),
    CONSTRAINT FK_Tarefa_regra FOREIGN KEY (id_regra)
        REFERENCES RegraEncaminhamento (id_regra),
    CONSTRAINT FK_Tarefa_utilizador FOREIGN KEY (id_utilizador)
        REFERENCES Utilizador (id_utilizador),
    CONSTRAINT FK_Tarefa_origem FOREIGN KEY (id_tarefa_origem)
        REFERENCES Tarefa (id_tarefa)
);

-- Sem id_documento: obtém-se pelo histórico (3FN)
CREATE TABLE Notificacao (
    id_notificacao INT NOT NULL,
    id_historico   INT NOT NULL,   -- mudança de estado que originou a notificação
    id_utilizador  INT NOT NULL,   -- destinatário
    canal          NVARCHAR(10) NOT NULL,
    assunto        NVARCHAR(150) NOT NULL,
    data_envio     DATETIME NOT NULL,
    CONSTRAINT PK_Notificacao PRIMARY KEY (id_notificacao),
    CONSTRAINT CK_Notificacao_canal CHECK (canal IN ('EMAIL', 'SMS')),
    CONSTRAINT FK_Notificacao_historico FOREIGN KEY (id_historico)
        REFERENCES HistoricoEstado (id_historico),
    CONSTRAINT FK_Notificacao_utilizador FOREIGN KEY (id_utilizador)
        REFERENCES Utilizador (id_utilizador)
);
GO


-- ============================================================
-- ETAPA 2 - DADOS (INSERT)
-- ============================================================

-- 2.1
INSERT INTO TipoDocumento (id_tipo_documento, nome) VALUES
(1, 'Fatura'),
(2, 'Certidão'),
(3, 'Nota Informativa'),
(4, 'Informação de Suporte à Gestão'),
(5, 'Contrato'),
(6, 'Ofício'),
(7, 'Requerimento'),
(8, 'Relatório');

-- 2.2
INSERT INTO Estado (id_estado, nome) VALUES
(1, 'Recebido'),       -- inicial
(2, 'Catalogado'),
(3, 'Encaminhado'),
(4, 'Em Validação'),
(5, 'Validado'),
(6, 'Arquivado');      -- final

-- 2.3
INSERT INTO UnidadeOrganica (id_uo, nome, id_uo_superior) VALUES
(1, 'Direção Geral',      NULL),
(2, 'Direção Financeira', 1),
(3, 'Tesouraria',         2),
(4, 'Contabilidade',      2),
(5, 'Recursos Humanos',   1),
(6, 'Informática',        1),
(7, 'Secretariado',       1),
(8, 'Jurídico',           1),
(9, 'Comercial',          1);

-- 2.4 (os utilizadores 1 a 9 são os responsáveis das UO 1 a 9)
INSERT INTO Utilizador (id_utilizador, nome, email, telemovel, id_uo, responsavel) VALUES
(1,  'Ana Costa',     'ana.costa@empresa.pt',     '910000001', 1, 'S'),
(2,  'Bruno Dias',    'bruno.dias@empresa.pt',    '910000002', 2, 'S'),
(3,  'Carla Mendes',  'carla.mendes@empresa.pt',  '910000003', 3, 'S'),
(4,  'David Lopes',   'david.lopes@empresa.pt',   '910000004', 4, 'S'),
(5,  'Eva Martins',   'eva.martins@empresa.pt',   '910000005', 5, 'S'),
(6,  'Filipe Rocha',  'filipe.rocha@empresa.pt',  '910000006', 6, 'S'),
(7,  'Gonçalo Silva', 'goncalo.silva@empresa.pt', '910000007', 7, 'S'),
(8,  'Helena Pinto',  'helena.pinto@empresa.pt',  '910000008', 8, 'S'),
(9,  'Inês Barros',   'ines.barros@empresa.pt',   '910000009', 9, 'S'),
(10, 'João Faria',    'joao.faria@empresa.pt',    '910000010', 7, 'N'),
(11, 'Kátia Neves',   'katia.neves@empresa.pt',   '910000011', 2, 'N'),
(12, 'Luís Teixeira', 'luis.teixeira@empresa.pt', '910000012', 3, 'N'),
(13, 'Marta Sousa',   'marta.sousa@empresa.pt',   '910000013', 4, 'N'),
(14, 'Nuno Ramos',    'nuno.ramos@empresa.pt',    '910000014', 6, 'N'),
(15, 'Olga Matos',    'olga.matos@empresa.pt',    '910000015', 5, 'N');

-- 2.8
INSERT INTO FormaAquisicao (id_forma_aquisicao, nome) VALUES
(1, 'Email'),
(2, 'Correio Postal'),
(3, 'Digitalização');

-- 2.8
INSERT INTO PadraoProcesso (id_padrao_processo, nome, id_tipo_documento) VALUES
(1, 'Validação de Fatura', 1),
(2, 'Informação Interna',  3),
(3, 'Revisão Jurídica',    5),
(4, 'Arquivo de Certidão', 2);

-- 2.8 (regras 1 a 5 = exemplo da fatura do enunciado)
INSERT INTO RegraEncaminhamento
    (id_regra, id_padrao_processo, id_estado, id_uo, modo_envio, acao, prazo_dias, valor_minimo) VALUES
(1, 1, 3, NULL, 'COPIA',       'Validar',             7,    NULL),
(2, 1, 3, 4,    'NOTIFICACAO', 'Informar',            NULL, NULL),
(3, 1, 3, 3,    'NOTIFICACAO', 'Informar',            NULL, NULL),
(4, 1, 3, 2,    'COPIA',       'Validar',             NULL, 5000),
(5, 1, 5, 3,    'NOTIFICACAO', 'Autorizar pagamento', NULL, NULL),
(6, 2, 3, 1,    'NOTIFICACAO', 'Informar',            NULL, NULL),
(7, 3, 3, 8,    'COPIA',       'Validar',             7,    NULL),
(8, 4, 3, NULL, 'NOTIFICACAO', 'Informar',            NULL, NULL);

-- 2.5 (1.2: data de criação 2020-01-01 | 1.3: data de inserção = GETDATE(), o momento atual)
INSERT INTO Documento
    (id_documento, descricao, data_criacao, data_insercao,
     id_tipo_documento, id_forma_aquisicao, id_uo, id_utilizador, id_padrao_processo) VALUES
(1,  'Fatura de licenças de software',    '2020-01-01', GETDATE(), 1, 1, 6,    7,  1),
(2,  'Certidão permanente da empresa',    '2020-01-01', GETDATE(), 2, 2, 5,    7,  4),
(3,  'Nota informativa sobre horários',   '2020-01-01', GETDATE(), 3, 1, 1,    10, 2),
(4,  'Mapa de apoio à gestão trimestral', '2020-01-01', GETDATE(), 4, 1, 2,    10, NULL),
(5,  'Contrato de prestação de serviços', '2020-01-01', GETDATE(), 5, 2, 8,    7,  3),
(6,  'Ofício da Segurança Social',        '2020-01-01', GETDATE(), 6, 2, 7,    10, NULL),
(7,  'Requerimento de férias',            '2020-01-01', GETDATE(), 7, 3, 5,    7,  NULL),
(8,  'Relatório anual de atividades',     '2020-01-01', GETDATE(), 8, 3, 2,    10, NULL),
(9,  'Fatura de material de escritório',  '2020-01-01', GETDATE(), 1, 1, 9,    7,  1),
(10, 'Fatura de equipamento informático', '2020-01-01', GETDATE(), 1, 1, 6,    10, 1),
(11, 'Certidão de situação tributária',   '2020-01-01', GETDATE(), 2, 1, NULL, 7,  4),
(12, 'Nota informativa sobre manutenção', '2020-01-01', GETDATE(), 3, 3, NULL, 10, 2);

-- 2.8
INSERT INTO ArquivoFisico (id_arquivo_fisico, id_documento, referencia_catalogo, localizacao, data_arquivo) VALUES
(1, 2, 'ARQ-2026-001', 'Sala 1 - Estante A', GETDATE()),
(2, 5, 'ARQ-2026-002', 'Sala 1 - Estante B', GETDATE()),
(3, 6, 'ARQ-2026-003', 'Sala 2 - Estante A', GETDATE());

-- 2.6
INSERT INTO Fatura
    (id_documento, id_tipo_documento, numero_documento, nipc_vendedor, nif_comprador, data_fatura, valor_total) VALUES
(1,  1, 'FT 2026/101', '500123456', '501234567', '2026-11-05', 1250.00),
(9,  1, 'FT 2026/230', '500222333', '501234567', '2026-11-18',  320.50),
(10, 1, 'FT 2026/245', '500999888', '501234567', '2026-11-19', 8900.00);

-- 2.7
INSERT INTO Certidao (id_documento, id_tipo_documento, numero_documento, nome_certidao, data_expiracao) VALUES
(2,  2, 'CERT 2026/15', 'Certidão Permanente',             '2027-11-01'),
(11, 2, 'CERT 2026/22', 'Certidão de Situação Tributária', '2027-05-30');

-- 2.5: workflow dos documentos
-- Estado atual: docs 1, 2, 3 = Arquivado | docs 4, 5, 9, 10 = Em Validação
--               doc 6 = Validado | doc 7 = Encaminhado | doc 8 = Catalogado | docs 11, 12 = Recebido
INSERT INTO HistoricoEstado (id_historico, id_documento, id_estado, id_utilizador, data_hora) VALUES
-- documento 1
(1,  1, 1, 7,  GETDATE()), (2,  1, 2, 7,  GETDATE()), (3,  1, 3, 7,  GETDATE()),
(4,  1, 4, 6,  GETDATE()), (5,  1, 5, 6,  GETDATE()), (6,  1, 6, 7,  GETDATE()),
-- documento 2
(7,  2, 1, 7,  GETDATE()), (8,  2, 2, 7,  GETDATE()), (9,  2, 3, 7,  GETDATE()),
(10, 2, 4, 5,  GETDATE()), (11, 2, 5, 5,  GETDATE()), (12, 2, 6, 7,  GETDATE()),
-- documento 3
(13, 3, 1, 10, GETDATE()), (14, 3, 2, 10, GETDATE()), (15, 3, 3, 10, GETDATE()),
(16, 3, 4, 1,  GETDATE()), (17, 3, 5, 1,  GETDATE()), (18, 3, 6, 10, GETDATE()),
-- documento 4
(19, 4, 1, 10, GETDATE()), (20, 4, 2, 10, GETDATE()), (21, 4, 3, 10, GETDATE()),
(22, 4, 4, 2,  GETDATE()),
-- documento 5
(23, 5, 1, 7,  GETDATE()), (24, 5, 2, 7,  GETDATE()), (25, 5, 3, 7,  GETDATE()),
(26, 5, 4, 8,  GETDATE()),
-- documento 6
(27, 6, 1, 10, GETDATE()), (28, 6, 2, 10, GETDATE()), (29, 6, 3, 10, GETDATE()),
(30, 6, 4, 7,  GETDATE()), (31, 6, 5, 7,  GETDATE()),
-- documento 7
(32, 7, 1, 7,  GETDATE()), (33, 7, 2, 7,  GETDATE()), (34, 7, 3, 7,  GETDATE()),
-- documento 8
(35, 8, 1, 10, GETDATE()), (36, 8, 2, 10, GETDATE()),
-- documento 9
(37, 9, 1, 7,  GETDATE()), (38, 9, 2, 7,  GETDATE()), (39, 9, 3, 7,  GETDATE()),
(40, 9, 4, 9,  GETDATE()),
-- documento 10
(41, 10, 1, 10, GETDATE()), (42, 10, 2, 10, GETDATE()), (43, 10, 3, 10, GETDATE()),
(44, 10, 4, 6,  GETDATE()),
-- documento 11
(45, 11, 1, 7,  GETDATE()),
-- documento 12
(46, 12, 1, 10, GETDATE());

-- 2.8 (tarefa 2 falhou o prazo e foi escalada para a Direção Geral: tarefa 3)
INSERT INTO Tarefa
    (id_tarefa, id_documento, id_regra, id_utilizador, data_atribuicao, data_limite,
     data_conclusao, estado_tarefa, id_tarefa_origem) VALUES
(1, 1,  1, 6, DATEADD(DAY, -10, GETDATE()), DATEADD(DAY, -3, GETDATE()), DATEADD(DAY, -8, GETDATE()), 'CONCLUIDA', NULL),
(2, 5,  7, 8, DATEADD(DAY, -10, GETDATE()), DATEADD(DAY, -3, GETDATE()), NULL, 'ESCALADA', NULL),
(3, 5,  7, 1, DATEADD(DAY, -2,  GETDATE()), DATEADD(DAY,  5, GETDATE()), NULL, 'PENDENTE', 2),
(4, 9,  1, 9, GETDATE(), DATEADD(DAY, 7, GETDATE()), NULL, 'PENDENTE', NULL),
(5, 10, 1, 6, GETDATE(), DATEADD(DAY, 7, GETDATE()), NULL, 'PENDENTE', NULL),
(6, 10, 4, 2, GETDATE(), NULL,                       NULL, 'PENDENTE', NULL);

-- 2.8
INSERT INTO Notificacao (id_notificacao, id_historico, id_utilizador, canal, assunto, data_envio) VALUES
(1,  3,  6, 'EMAIL', 'Fatura para validação',                            GETDATE()),
(2,  3,  4, 'EMAIL', 'Fatura recebida - para conhecimento',              GETDATE()),
(3,  3,  3, 'EMAIL', 'Fatura recebida - para conhecimento',              GETDATE()),
(4,  5,  3, 'EMAIL', 'Fatura validada - pagamento autorizado',           GETDATE()),
(5,  25, 8, 'EMAIL', 'Contrato para validação',                          GETDATE()),
(6,  25, 1, 'EMAIL', 'Prazo falhado - contrato escalado para validação', GETDATE()),
(7,  34, 5, 'EMAIL', 'Requerimento para validação',                      GETDATE()),
(8,  39, 9, 'EMAIL', 'Fatura para validação',                            GETDATE()),
(9,  43, 6, 'EMAIL', 'Fatura para validação',                            GETDATE()),
(10, 43, 4, 'EMAIL', 'Fatura recebida - para conhecimento',              GETDATE()),
(11, 43, 2, 'SMS',   'Fatura acima de 5.000 EUR - requer validação',     GETDATE());


-- ============================================================
-- ETAPA 2 - LISTAGENS (SELECT)
-- ============================================================

-- 3.1 (UO 6 = Informática)
SELECT d.id_documento,
       d.descricao,
       e.nome AS estado
FROM Documento AS d
JOIN HistoricoEstado AS h ON h.id_documento = d.id_documento
JOIN Estado AS e ON e.id_estado = h.id_estado
WHERE d.id_uo = 6
  AND NOT EXISTS (SELECT 1
                  FROM HistoricoEstado AS h2
                  WHERE h2.id_documento = d.id_documento
                    AND h2.id_historico > h.id_historico);

-- 3.2 (LEFT JOIN para mostrar também documentos ainda sem UO)
SELECT d.id_documento,
       d.descricao,
       uo.nome AS unidade_organica
FROM Documento AS d
JOIN HistoricoEstado AS h ON h.id_documento = d.id_documento
JOIN Estado AS e ON e.id_estado = h.id_estado
LEFT JOIN UnidadeOrganica AS uo ON uo.id_uo = d.id_uo
WHERE e.nome = 'Em Validação'
  AND NOT EXISTS (SELECT 1
                  FROM HistoricoEstado AS h2
                  WHERE h2.id_documento = d.id_documento
                    AND h2.id_historico > h.id_historico);

-- 3.3 (todas as mudanças de estado do documento 1, por ordem)
SELECT h.id_historico,
       e.nome AS estado,
       u.nome AS alterado_por,
       h.data_hora
FROM HistoricoEstado AS h
JOIN Estado AS e ON e.id_estado = h.id_estado
JOIN Utilizador AS u ON u.id_utilizador = h.id_utilizador
WHERE h.id_documento = 1
ORDER BY h.id_historico;

-- 3.4 (CAST para DATE ignora as horas; aqui o dia é hoje)
SELECT id_documento, descricao, data_insercao
FROM Documento
WHERE CAST(data_insercao AS DATE) = CAST(GETDATE() AS DATE);

-- 3.5
SELECT d.id_documento,
       d.descricao,
       e.nome AS estado_atual,
       uo.nome AS unidade_organica
FROM Documento AS d
JOIN HistoricoEstado AS h ON h.id_documento = d.id_documento
JOIN Estado AS e ON e.id_estado = h.id_estado
LEFT JOIN UnidadeOrganica AS uo ON uo.id_uo = d.id_uo
WHERE CAST(d.data_insercao AS DATE) = CAST(GETDATE() AS DATE)
  AND NOT EXISTS (SELECT 1
                  FROM HistoricoEstado AS h2
                  WHERE h2.id_documento = d.id_documento
                    AND h2.id_historico > h.id_historico);

-- 3.6 (documento 10; o documento chega-se pelo histórico)
SELECT n.id_notificacao,
       e.nome AS mudanca_de_estado,
       n.canal,
       n.assunto,
       u.nome AS destinatario,
       n.data_envio
FROM Notificacao AS n
JOIN HistoricoEstado AS h ON h.id_historico = n.id_historico
JOIN Estado AS e ON e.id_estado = h.id_estado
JOIN Utilizador AS u ON u.id_utilizador = n.id_utilizador
WHERE h.id_documento = 10;

-- 3.7 (ação = id_historico 3: documento 1 passou a "Encaminhado")
SELECT n.id_notificacao,
       d.descricao AS documento,
       e.nome AS novo_estado,
       n.canal,
       n.assunto,
       u.nome AS destinatario
FROM Notificacao AS n
JOIN HistoricoEstado AS h ON h.id_historico = n.id_historico
JOIN Estado AS e ON e.id_estado = h.id_estado
JOIN Documento AS d ON d.id_documento = h.id_documento
JOIN Utilizador AS u ON u.id_utilizador = n.id_utilizador
WHERE n.id_historico = 3;