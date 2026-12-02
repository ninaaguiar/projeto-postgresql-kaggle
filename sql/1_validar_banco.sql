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

-- 04. VALIDACAO DA QUANTIDADE DE REGISTROS - RAW
-- Objetivo: conferir o total de registros carregados
-- em cada tabela da camada Raw.

SELECT 'raw_categories' AS tabela, COUNT(*) AS total
FROM raw_categories

UNION ALL

SELECT 'raw_shops', COUNT(*)
FROM raw_shops

UNION ALL

SELECT 'raw_items', COUNT(*)
FROM raw_items

UNION ALL

SELECT 'raw_sales', COUNT(*)
FROM raw_sales;

-- 05. VALIDACAO DO ESCOPO TEMPORAL - RAW
-- Objetivo: confirmar que foram carregadas somente
-- as vendas de janeiro a dezembro de 2013.

SELECT
    MIN(date_block_num::INTEGER) AS primeiro_bloco,
    MAX(date_block_num::INTEGER) AS ultimo_bloco,
    COUNT(DISTINCT date_block_num) AS total_meses
FROM raw_sales;

-- 06. DISTRIBUICAO MENSAL DOS REGISTROS - RAW
-- Objetivo: verificar a quantidade de registros
-- de vendas em cada mes de 2013.

SELECT
    date_block_num::INTEGER AS bloco_mensal,
    COUNT(*) AS total_registros
FROM raw_sales
GROUP BY date_block_num::INTEGER
ORDER BY bloco_mensal;