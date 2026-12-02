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

-- 07. VERIFICACAO DA ESTRUTURA - SILVER
-- Objetivo: identificar as colunas, os tipos de dados
-- e a permissao de valores nulos nas tabelas Silver,
-- antes do processo de transformacao e carregamento.

SELECT
    table_name,
    column_name,
    data_type,
    is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
    AND table_name LIKE 'silver_%'
ORDER BY table_name, ordinal_position;

-- 08. VERIFICACAO DE VALORES NULOS - RAW
-- Objetivo: identificar campos obrigatorios
-- ausentes ou vazios nos registros de vendas.

SELECT
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(date), '') IS NULL
    ) AS datas_nulas,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(date_block_num), '') IS NULL
    ) AS blocos_nulos,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(shop_id), '') IS NULL
    ) AS lojas_nulas,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(item_id), '') IS NULL
    ) AS produtos_nulos,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(item_price), '') IS NULL
    ) AS precos_nulos,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(item_cnt_day), '') IS NULL
    ) AS quantidades_nulas

FROM raw_sales;

-- 09. VERIFICACAO DE DUPLICIDADES EXATAS - RAW
-- Objetivo: identificar registros de vendas
-- que possuem todos os campos identicos.

SELECT
    COUNT(*) AS grupos_duplicados,
    COALESCE(SUM(total - 1), 0) AS registros_excedentes
FROM (
    SELECT
        date,
        date_block_num,
        shop_id,
        item_id,
        item_price,
        item_cnt_day,
        COUNT(*) AS total
    FROM raw_sales
    GROUP BY
        date,
        date_block_num,
        shop_id,
        item_id,
        item_price,
        item_cnt_day
    HAVING COUNT(*) > 1
) AS duplicidades;

-- 10. VERIFICACAO DA CHAVE COMPOSTA - RAW
-- Objetivo: identificar registros que possuem
-- a mesma data, loja e produto, podendo gerar
-- conflitos com a restricao UNIQUE da Silver.

SELECT
    COUNT(*) AS grupos_repetidos,
    COALESCE(SUM(total - 1), 0) AS registros_excedentes
FROM (
    SELECT
        date,
        shop_id,
        item_id,
        COUNT(*) AS total
    FROM raw_sales
    GROUP BY
        date,
        shop_id,
        item_id
    HAVING COUNT(*) > 1
) AS repeticoes;

-- 11. ANALISE DE PRECOS E QUANTIDADES - RAW
-- Objetivo: identificar valores negativos,
-- valores zerados e extremos nos dados de vendas.

SELECT
    COUNT(*) FILTER (
        WHERE item_price::NUMERIC < 0
    ) AS precos_negativos,

    COUNT(*) FILTER (
        WHERE item_price::NUMERIC = 0
    ) AS precos_zerados,

    COUNT(*) FILTER (
        WHERE item_cnt_day::NUMERIC < 0
    ) AS quantidades_negativas,

    COUNT(*) FILTER (
        WHERE item_cnt_day::NUMERIC = 0
    ) AS quantidades_zeradas,

    MIN(item_price::NUMERIC) AS menor_preco,
    MAX(item_price::NUMERIC) AS maior_preco,

    MIN(item_cnt_day::NUMERIC) AS menor_quantidade,
    MAX(item_cnt_day::NUMERIC) AS maior_quantidade

FROM raw_sales;

-- 12. VERIFICACAO DA INTEGRIDADE REFERENCIAL - RAW
-- Objetivo: identificar vendas sem lojas ou produtos
-- correspondentes nas tabelas de cadastro e produtos
-- sem categorias correspondentes.

SELECT
    'Vendas sem loja' AS verificacao,
    COUNT(*) AS total
FROM raw_sales AS v
WHERE NOT EXISTS (
    SELECT 1
    FROM raw_shops AS l
    WHERE l.shop_id = v.shop_id
)

UNION ALL

SELECT
    'Vendas sem produto',
    COUNT(*)
FROM raw_sales AS v
WHERE NOT EXISTS (
    SELECT 1
    FROM raw_items AS p
    WHERE p.item_id = v.item_id
)

UNION ALL

SELECT
    'Produtos sem categoria',
    COUNT(*)
FROM raw_items AS p
WHERE NOT EXISTS (
    SELECT 1
    FROM raw_categories AS c
    WHERE c.item_category_id = p.item_category_id
);