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

-- 13. INVESTIGACAO DAS DUPLICIDADES EXATAS - RAW
-- Objetivo: visualizar os registros que possuem
-- todos os campos identicos, auxiliando na
-- definicao da regra de remocao de duplicidades.

SELECT
    date,
    date_block_num,
    shop_id,
    item_id,
    item_price,
    item_cnt_day,
    COUNT(*) AS total_ocorrencias
FROM raw_sales
GROUP BY
    date,
    date_block_num,
    shop_id,
    item_id,
    item_price,
    item_cnt_day
HAVING COUNT(*) > 1;

-- 14. INVESTIGACAO DOS CONFLITOS DE CHAVE COMPOSTA
-- Objetivo: visualizar os registros que possuem
-- a mesma data, loja e produto, verificando
-- possiveis diferencas de precos e quantidades.

WITH chaves_repetidas AS (
    SELECT
        date,
        shop_id,
        item_id
    FROM raw_sales
    GROUP BY
        date,
        shop_id,
        item_id
    HAVING COUNT(*) > 1
)

SELECT
    v.date,
    v.date_block_num,
    v.shop_id,
    v.item_id,
    v.item_price,
    v.item_cnt_day
FROM raw_sales AS v
INNER JOIN chaves_repetidas AS c
    ON v.date = c.date
    AND v.shop_id = c.shop_id
    AND v.item_id = c.item_id
ORDER BY
    TO_DATE(v.date, 'DD.MM.YYYY'),
    v.shop_id::INTEGER,
    v.item_id::INTEGER;

-- 15. INVESTIGACAO DE PRECOS NEGATIVOS - RAW
-- Objetivo: identificar o produto, a loja e
-- a quantidade associada ao preco invalido.

SELECT
    v.date,
    v.date_block_num,
    v.shop_id,
    l.shop_name,
    v.item_id,
    p.item_name,
    v.item_price::NUMERIC AS preco,
    v.item_cnt_day::NUMERIC AS quantidade
FROM raw_sales AS v
INNER JOIN raw_items AS p
    ON v.item_id = p.item_id
INNER JOIN raw_shops AS l
    ON v.shop_id = l.shop_id
WHERE v.item_price::NUMERIC < 0;

-- 16. INVESTIGACAO DOS MAIORES PRECOS - RAW
-- Objetivo: identificar valores extremos
-- e verificar se os precos sao coerentes
-- com os produtos comercializados.

SELECT
    v.date,
    v.shop_id,
    v.item_id,
    p.item_name,
    v.item_price::NUMERIC AS preco,
    v.item_cnt_day::NUMERIC AS quantidade
FROM raw_sales AS v
INNER JOIN raw_items AS p
    ON v.item_id = p.item_id
ORDER BY v.item_price::NUMERIC DESC
LIMIT 10;

-- 17. INVESTIGACAO DAS QUANTIDADES NEGATIVAS
-- Objetivo: analisar registros que podem
-- representar devolucoes ou estornos.

SELECT
    v.date,
    v.shop_id,
    v.item_id,
    p.item_name,
    v.item_price::NUMERIC AS preco,
    v.item_cnt_day::NUMERIC AS quantidade,
    ROUND(
        v.item_price::NUMERIC *
        v.item_cnt_day::NUMERIC, 2
    ) AS receita_linha
FROM raw_sales AS v
INNER JOIN raw_items AS p
    ON v.item_id = p.item_id
WHERE v.item_cnt_day::NUMERIC < 0
ORDER BY v.item_cnt_day::NUMERIC
LIMIT 20;

-- 18. HISTORICO DE PRECOS DO PRODUTO COM VALOR INVALIDO
-- Objetivo: identificar os precos praticados para
-- o produto 2973 na loja 32, auxiliando na
-- definicao de uma possivel correcao.

SELECT
    date,
    date_block_num,
    shop_id,
    item_id,
    item_price::NUMERIC AS preco,
    item_cnt_day::NUMERIC AS quantidade
FROM raw_sales
WHERE item_id = '2973'
    AND shop_id = '32'
ORDER BY TO_DATE(date, 'DD.MM.YYYY');

-- 19. ESTATISTICAS DE PRECOS PARA CORRECAO
-- Objetivo: calcular medidas estatisticas dos
-- precos validos do produto 2973 na loja 32
-- durante o mes de maio de 2013.

SELECT
    COUNT(*) AS total_registros_validos,
    MIN(item_price::NUMERIC) AS menor_preco,
    MAX(item_price::NUMERIC) AS maior_preco,
    ROUND(AVG(item_price::NUMERIC), 2) AS preco_medio,
    PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY item_price::NUMERIC
    ) AS preco_mediano
FROM raw_sales
WHERE item_id = '2973'
    AND shop_id = '32'
    AND date_block_num = '4'
    AND item_price::NUMERIC > 0;

-- 20. IDENTIFICACAO DA RESTRICAO UNIQUE - SILVER
-- Objetivo: identificar a restricao de unicidade
-- da tabela silver_sales antes da adequacao
-- da estrutura para preservar movimentacoes distintas.

SELECT
    conname AS nome_restricao,
    pg_get_constraintdef(oid) AS definicao
FROM pg_constraint
WHERE conrelid = 'public.silver_sales'::regclass
    AND contype = 'u';