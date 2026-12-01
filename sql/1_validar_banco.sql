-- 01. VERIFICACAO DAS TABELAS CRIADAS
-- Objetivo: listar as tabelas Raw e Silver
-- existentes no banco de dados do projeto.

SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;

-- 02. VERIFICACAO DAS RESTRICOES - SILVER
-- Objetivo: conferir as chaves primarias,
-- chaves estrangeiras e regras de integridade
-- das tabelas da camada Silver.

SELECT
    table_name,
    constraint_name,
    constraint_type
FROM information_schema.table_constraints
WHERE table_schema = 'public'
  AND table_name LIKE 'silver_%'
ORDER BY table_name, constraint_type;

-- 03. VERIFICACAO DAS COLUNAS - RAW
-- Objetivo: conferir os nomes, a ordem e os
-- tipos de dados das colunas, garantindo
-- compatibilidade com os arquivos CSV do Kaggle.

SELECT
    table_name,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
    AND table_name LIKE 'raw_%'
ORDER BY table_name, ordinal_position;