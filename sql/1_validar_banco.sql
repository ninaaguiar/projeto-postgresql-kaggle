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

-- 21. COMPARACAO DA QUANTIDADE DE REGISTROS - RAW E SILVER
-- Objetivo: comparar a quantidade de registros entre
-- as duas camadas e verificar se as diferencas
-- correspondem as regras de transformacao definidas.

WITH contagem AS (
    SELECT
        'Categorias' AS tabela,
        (SELECT COUNT(*) FROM raw_categories) AS total_raw,
        (SELECT COUNT(*) FROM silver_categories) AS total_silver

    UNION ALL

    SELECT
        'Lojas',
        (SELECT COUNT(*) FROM raw_shops),
        (SELECT COUNT(*) FROM silver_shops)

    UNION ALL

    SELECT
        'Produtos',
        (SELECT COUNT(*) FROM raw_items),
        (SELECT COUNT(*) FROM silver_items)

    UNION ALL

    SELECT
        'Vendas',
        (SELECT COUNT(*) FROM raw_sales),
        (SELECT COUNT(*) FROM silver_sales)
)

SELECT
    tabela,
    total_raw,
    total_silver,
    total_raw - total_silver AS diferenca
FROM contagem;

-- 22. VERIFICACAO DE VALORES NULOS - SILVER
-- Objetivo: verificar se existem campos nulos
-- nos registros de vendas apos a transformacao,
-- incluindo a coluna calculada receita_linha.

SELECT
    COUNT(*) FILTER (
        WHERE id_venda IS NULL
    ) AS ids_nulos,

    COUNT(*) FILTER (
        WHERE data_venda IS NULL
    ) AS datas_nulas,

    COUNT(*) FILTER (
        WHERE date_block_num IS NULL
    ) AS blocos_nulos,

    COUNT(*) FILTER (
        WHERE shop_id IS NULL
    ) AS lojas_nulas,

    COUNT(*) FILTER (
        WHERE item_id IS NULL
    ) AS produtos_nulos,

    COUNT(*) FILTER (
        WHERE item_price IS NULL
    ) AS precos_nulos,

    COUNT(*) FILTER (
        WHERE item_cnt_day IS NULL
    ) AS quantidades_nulas,

    COUNT(*) FILTER (
        WHERE receita_linha IS NULL
    ) AS receitas_nulas

FROM silver_sales;

-- 23. VERIFICACAO DA CHAVE COMPOSTA - SILVER
-- Objetivo: verificar se os conflitos de unicidade
-- foram tratados corretamente, garantindo apenas
-- um registro por data, loja e produto.

SELECT
    COUNT(*) AS grupos_repetidos,
    COALESCE(SUM(total - 1), 0) AS registros_excedentes
FROM (
    SELECT
        data_venda,
        shop_id,
        item_id,
        COUNT(*) AS total
    FROM silver_sales
    GROUP BY
        data_venda,
        shop_id,
        item_id
    HAVING COUNT(*) > 1
) AS repeticoes;

-- 24. VALIDACAO DA CORRECAO DO PRECO NEGATIVO
-- Objetivo: verificar se o preco invalido foi
-- corrigido conforme a regra de transformacao,
-- preservando o registro original na camada Raw.

SELECT
    TO_DATE(r.date, 'DD.MM.YYYY') AS data_venda,
    s.shop_id,
    s.item_id,
    r.item_price::NUMERIC AS preco_raw,
    s.item_price AS preco_silver,
    s.item_cnt_day AS quantidade,
    s.receita_linha
FROM raw_sales AS r
INNER JOIN silver_sales AS s
    ON TO_DATE(r.date, 'DD.MM.YYYY') = s.data_venda
    AND r.shop_id::INTEGER = s.shop_id
    AND r.item_id::INTEGER = s.item_id
WHERE r.item_price::NUMERIC < 0;

-- 25. VALIDACAO DOS PRECOS E QUANTIDADES - SILVER
-- Objetivo: verificar a ausencia de precos negativos,
-- a preservacao das quantidades negativas e a
-- manutencao dos valores extremos.

SELECT
    COUNT(*) FILTER (
        WHERE item_price < 0
    ) AS precos_negativos,

    COUNT(*) FILTER (
        WHERE item_price = 0
    ) AS precos_zerados,

    COUNT(*) FILTER (
        WHERE item_cnt_day < 0
    ) AS quantidades_negativas,

    COUNT(*) FILTER (
        WHERE item_cnt_day = 0
    ) AS quantidades_zeradas,

    MAX(item_price) AS maior_preco,

    MIN(item_cnt_day) AS menor_quantidade,

    MAX(item_cnt_day) AS maior_quantidade

FROM silver_sales;

-- 26. VALIDACAO DO CALCULO DA RECEITA - SILVER
-- Objetivo: verificar se a receita foi calculada
-- corretamente e se as quantidades negativas
-- resultaram em receitas negativas.

SELECT
    COUNT(*) FILTER (
        WHERE receita_linha IS DISTINCT FROM
            ROUND(item_price * item_cnt_day, 2)
    ) AS receitas_incorretas,

    COUNT(*) FILTER (
        WHERE item_cnt_day < 0
        AND receita_linha >= 0
    ) AS devolucoes_com_receita_incorreta,

    COUNT(*) FILTER (
        WHERE receita_linha < 0
    ) AS receitas_negativas

FROM silver_sales;

-- 27. INVESTIGACAO DAS DIVERGENCIAS NA RECEITA - SILVER
-- Objetivo: identificar os registros que apresentam
-- diferencas entre a receita armazenada e a receita
-- calculada a partir do preco e da quantidade.

SELECT
    id_venda,
    data_venda,
    shop_id,
    item_id,
    item_price,
    item_cnt_day,
    receita_linha AS receita_armazenada,
    ROUND(item_price * item_cnt_day, 2) AS receita_calculada,
    receita_linha -
        ROUND(item_price * item_cnt_day, 2) AS diferenca
FROM silver_sales
WHERE receita_linha IS DISTINCT FROM
    ROUND(item_price * item_cnt_day, 2)
ORDER BY ABS(
    receita_linha - ROUND(item_price * item_cnt_day, 2)
) DESC
LIMIT 30;

-- 28. DIMENSIONAMENTO DAS DIVERGENCIAS NA RECEITA
-- Objetivo: identificar a magnitude das diferencas
-- e avaliar o impacto financeiro das inconsistencias.

WITH divergencias AS (
    SELECT
        receita_linha -
            ROUND(item_price * item_cnt_day, 2) AS diferenca
    FROM silver_sales
    WHERE receita_linha IS DISTINCT FROM
        ROUND(item_price * item_cnt_day, 2)
)

SELECT
    COUNT(*) AS total_divergencias,
    MIN(ABS(diferenca)) AS menor_diferenca,
    MAX(ABS(diferenca)) AS maior_diferenca,
    ROUND(AVG(ABS(diferenca)), 4) AS diferenca_media,
    SUM(ABS(diferenca)) AS diferenca_total_absoluta,
    SUM(diferenca) AS impacto_na_receita
FROM divergencias;

-- 29. INVESTIGACAO DA PRECISAO DOS PRECOS - RAW
-- Objetivo: verificar se existem precos com
-- precisao superior a duas casas decimais
-- na base de origem.

SELECT
    COUNT(*) AS precos_com_maior_precisao
FROM raw_sales
WHERE item_price::NUMERIC <>
    ROUND(item_price::NUMERIC, 2);

-- 30. COMPARACAO DA PRECISAO DOS PRECOS - RAW E SILVER
-- Objetivo: verificar se as divergencias na receita
-- estao relacionadas ao arredondamento dos precos
-- durante o carregamento da camada Silver.

SELECT
    s.id_venda,
    s.data_venda,
    s.shop_id,
    s.item_id,
    r.item_price::NUMERIC AS preco_raw,
    s.item_price AS preco_silver,
    s.item_cnt_day AS quantidade,
    s.receita_linha AS receita_armazenada,

    ROUND(
        r.item_price::NUMERIC * r.item_cnt_day::NUMERIC,
        2
    ) AS receita_com_preco_raw,

    ROUND(
        s.item_price * s.item_cnt_day,
        2
    ) AS receita_com_preco_silver

FROM silver_sales AS s

INNER JOIN raw_sales AS r
    ON s.data_venda = TO_DATE(r.date, 'DD.MM.YYYY')
    AND s.shop_id = r.shop_id::INTEGER
    AND s.item_id = r.item_id::INTEGER
    AND s.item_price = ROUND(r.item_price::NUMERIC, 2)
    AND s.item_cnt_day = ROUND(r.item_cnt_day::NUMERIC, 3)

WHERE s.receita_linha IS DISTINCT FROM
    ROUND(s.item_price * s.item_cnt_day, 2)

ORDER BY ABS(
    s.receita_linha -
    ROUND(s.item_price * s.item_cnt_day, 2)
) DESC

LIMIT 20;

-- 31. INVESTIGACAO DA PRECISAO DAS QUANTIDADES - RAW
-- Objetivo: verificar se existem quantidades com
-- precisao superior a tres casas decimais na
-- base de origem.

SELECT
    COUNT(*) AS quantidades_com_maior_precisao
FROM raw_sales
WHERE item_cnt_day::NUMERIC <>
    ROUND(item_cnt_day::NUMERIC, 3);

-- 32. VALIDACAO DOS CRITERIOS DE DEDUPLICACAO
-- Objetivo: verificar se os registros mantidos na Silver
-- respeitam os criterios de prioridade definidos nas
-- regras de transformacao.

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
),

registros_classificados AS (
    SELECT
        TO_DATE(r.date, 'DD.MM.YYYY') AS data_venda,
        r.shop_id::INTEGER AS shop_id,
        r.item_id::INTEGER AS item_id,
        r.item_price::NUMERIC AS preco,
        r.item_cnt_day::NUMERIC AS quantidade,

        ROW_NUMBER() OVER (
            PARTITION BY
                r.date,
                r.shop_id,
                r.item_id
            ORDER BY
                (r.item_cnt_day::NUMERIC < 0) DESC,
                ABS(r.item_cnt_day::NUMERIC) DESC,
                r.item_price::NUMERIC DESC
        ) AS prioridade

    FROM raw_sales AS r

    INNER JOIN chaves_repetidas AS c
        ON r.date = c.date
        AND r.shop_id = c.shop_id
        AND r.item_id = c.item_id
)

SELECT
    r.data_venda,
    r.shop_id,
    r.item_id,
    ROUND(r.preco, 2) AS preco_esperado,
    s.item_price AS preco_silver,
    ROUND(r.quantidade, 3) AS quantidade_esperada,
    s.item_cnt_day AS quantidade_silver,

    CASE
        WHEN ROUND(r.preco, 2) = s.item_price
            AND ROUND(r.quantidade, 3) = s.item_cnt_day
        THEN 'CORRETO'
        ELSE 'DIVERGENTE'
    END AS resultado

FROM registros_classificados AS r

LEFT JOIN silver_sales AS s
    ON r.data_venda = s.data_venda
    AND r.shop_id = s.shop_id
    AND r.item_id = s.item_id

WHERE r.prioridade = 1

ORDER BY
    r.data_venda,
    r.shop_id,
    r.item_id;

-- 33. VALIDACAO DA INTEGRIDADE REFERENCIAL - SILVER
-- Objetivo: verificar se os relacionamentos entre
-- vendas, lojas, produtos e categorias foram
-- preservados apos a transformacao.

SELECT
    'Vendas sem loja correspondente' AS verificacao,
    COUNT(*) AS total_inconsistencias
FROM silver_sales AS v
WHERE NOT EXISTS (
    SELECT 1
    FROM silver_shops AS l
    WHERE l.shop_id = v.shop_id
)

UNION ALL

SELECT
    'Vendas sem produto correspondente',
    COUNT(*)
FROM silver_sales AS v
WHERE NOT EXISTS (
    SELECT 1
    FROM silver_items AS p
    WHERE p.item_id = v.item_id
)

UNION ALL

SELECT
    'Produtos sem categoria correspondente',
    COUNT(*)
FROM silver_items AS p
WHERE NOT EXISTS (
    SELECT 1
    FROM silver_categories AS c
    WHERE c.item_category_id = p.item_category_id
);

-- 34. VALIDACAO DO PERIODO ANALISADO - SILVER
-- Objetivo: verificar se os registros pertencem
-- ao ano de 2013 e se os blocos mensais
-- correspondem corretamente as datas das vendas.

SELECT
    MIN(data_venda) AS primeira_data,
    MAX(data_venda) AS ultima_data,
    MIN(date_block_num) AS menor_bloco,
    MAX(date_block_num) AS maior_bloco,
    COUNT(DISTINCT date_block_num) AS total_meses,

    COUNT(*) FILTER (
        WHERE EXTRACT(YEAR FROM data_venda) <> 2013
    ) AS registros_fora_do_ano,

    COUNT(*) FILTER (
        WHERE date_block_num NOT BETWEEN 0 AND 11
    ) AS blocos_invalidos,

    COUNT(*) FILTER (
        WHERE date_block_num <>
            EXTRACT(MONTH FROM data_venda) - 1
    ) AS blocos_inconsistentes

FROM silver_sales;


-- VALIDACOES DA CAMADA GOLD

-- 35. QUANTIDADE DE REGISTROS - GOLD
-- Objetivo: verificar a quantidade de registros
-- gerados apos a agregacao por mes e loja.

SELECT COUNT(*) AS total_registros
FROM gold_sales_monthly_shop;


-- 36. CONFERENCIA DOS REGISTROS - GOLD
-- Objetivo: visualizar uma amostra dos registros
-- e dos indicadores calculados na tabela Gold.

SELECT *
FROM gold_sales_monthly_shop
ORDER BY
    date_block_num,
    shop_id
LIMIT 20;


-- 37. QUANTIDADE DE LOJAS POR MES - GOLD
-- Objetivo: verificar a quantidade de lojas
-- que apresentaram movimentacoes em cada mes
-- do periodo analisado.

SELECT
    date_block_num,
    COUNT(*) AS total_lojas
FROM gold_sales_monthly_shop
GROUP BY date_block_num
ORDER BY date_block_num;


-- 38. QUANTIDADE DE CATEGORIAS - VIEW GOLD
-- Objetivo: verificar a quantidade de categorias
-- com movimentacoes no periodo analisado.

SELECT COUNT(*) AS total_categorias
FROM vw_gold_category_performance;


-- 39. CONFERENCIA DOS INDICADORES - VIEW GOLD
-- Objetivo: visualizar os indicadores calculados
-- e identificar as categorias com maior receita.

SELECT *
FROM vw_gold_category_performance
ORDER BY
    receita_liquida DESC,
    item_category_id
LIMIT 20;


-- 40. CONFERENCIA DO VOLUME DE DEVOLUCOES
-- Objetivo: visualizar as categorias que
-- apresentaram maior volume de devolucoes.

SELECT
    item_category_id,
    item_category_name,
    volume_devolucoes
FROM vw_gold_category_performance
ORDER BY
    volume_devolucoes DESC,
    item_category_id
LIMIT 10;


-- 41. VALIDACAO DA QUANTIDADE DE REGISTROS - GOLD
-- Objetivo: verificar se a quantidade de registros
-- da tabela Gold corresponde as combinacoes
-- distintas de mes e loja da camada Silver.

WITH total_silver AS (
    SELECT
        COUNT(DISTINCT (date_block_num, shop_id))
            AS registros_esperados
    FROM silver_sales
),

total_gold AS (
    SELECT
        COUNT(*) AS registros_gold
    FROM gold_sales_monthly_shop
)

SELECT
    s.registros_esperados,
    g.registros_gold,
    s.registros_esperados - g.registros_gold AS diferenca,

    CASE
        WHEN s.registros_esperados = g.registros_gold
            THEN 'CORRETO'
        ELSE 'DIVERGENCIA'
    END AS resultado

FROM total_silver AS s
CROSS JOIN total_gold AS g;


-- 42. VALIDACAO DOS INDICADORES POR MES E LOJA
-- Objetivo: verificar se as combinacoes de mes e loja
-- e os indicadores armazenados na Gold correspondem
-- aos valores calculados diretamente na camada Silver.

WITH indicadores_silver AS (
    SELECT
        date_block_num,
        shop_id,
        SUM(receita_linha) AS receita_liquida,
        SUM(item_cnt_day) AS quantidade_liquida,
        COUNT(DISTINCT item_id) FILTER (
            WHERE item_cnt_day > 0
        ) AS diversidade_itens
    FROM silver_sales
    GROUP BY
        date_block_num,
        shop_id
)

SELECT
    COUNT(*) FILTER (
        WHERE g.shop_id IS NULL
    ) AS combinacoes_ausentes_gold,

    COUNT(*) FILTER (
        WHERE s.shop_id IS NULL
    ) AS combinacoes_excedentes_gold,

    COUNT(*) FILTER (
        WHERE s.receita_liquida
            IS DISTINCT FROM g.receita_liquida
    ) AS divergencias_receita,

    COUNT(*) FILTER (
        WHERE s.quantidade_liquida
            IS DISTINCT FROM g.quantidade_liquida
    ) AS divergencias_quantidade,

    COUNT(*) FILTER (
        WHERE s.diversidade_itens
            IS DISTINCT FROM g.diversidade_itens
    ) AS divergencias_diversidade

FROM indicadores_silver AS s
FULL OUTER JOIN gold_sales_monthly_shop AS g
    ON s.date_block_num = g.date_block_num
    AND s.shop_id = g.shop_id;


-- 43. VALIDACAO DOS INDICADORES POR CATEGORIA
-- Objetivo: verificar se as categorias e os indicadores
-- disponibilizados na VIEW Gold correspondem aos
-- valores calculados diretamente na camada Silver.

WITH indicadores_silver AS (
    SELECT
        c.item_category_id,
        SUM(v.receita_linha) AS receita_liquida,
        SUM(v.item_cnt_day) AS quantidade_liquida,

        COALESCE(
            SUM(ABS(v.item_cnt_day)) FILTER (
                WHERE v.item_cnt_day < 0
            ),
            0
        ) AS volume_devolucoes,

        ROUND(AVG(v.item_price), 2) AS preco_medio

    FROM silver_sales AS v

    INNER JOIN silver_items AS p
        ON v.item_id = p.item_id

    INNER JOIN silver_categories AS c
        ON p.item_category_id = c.item_category_id

    GROUP BY
        c.item_category_id
)

SELECT
    COUNT(*) FILTER (
        WHERE g.item_category_id IS NULL
    ) AS categorias_ausentes_gold,

    COUNT(*) FILTER (
        WHERE s.item_category_id IS NULL
    ) AS categorias_excedentes_gold,

    COUNT(*) FILTER (
        WHERE s.receita_liquida
            IS DISTINCT FROM g.receita_liquida
    ) AS divergencias_receita,

    COUNT(*) FILTER (
        WHERE s.quantidade_liquida
            IS DISTINCT FROM g.quantidade_liquida
    ) AS divergencias_quantidade,

    COUNT(*) FILTER (
        WHERE s.volume_devolucoes
            IS DISTINCT FROM g.volume_devolucoes
    ) AS divergencias_devolucoes,

    COUNT(*) FILTER (
        WHERE s.preco_medio
            IS DISTINCT FROM g.preco_medio
    ) AS divergencias_preco_medio

FROM indicadores_silver AS s

FULL OUTER JOIN vw_gold_category_performance AS g
    ON s.item_category_id = g.item_category_id;


-- 44. CONCILIACAO DOS TOTAIS ENTRE SILVER E GOLD
-- Objetivo: verificar se os totais de receita
-- liquida e quantidade liquida foram preservados
-- nos dois objetos da camada Gold.

WITH totais AS (
    SELECT
        'Silver - Vendas' AS origem,
        SUM(receita_linha) AS receita_liquida,
        SUM(item_cnt_day) AS quantidade_liquida
    FROM silver_sales

    UNION ALL

    SELECT
        'Gold - Tabela mensal por loja',
        SUM(receita_liquida),
        SUM(quantidade_liquida)
    FROM gold_sales_monthly_shop

    UNION ALL

    SELECT
        'Gold - View por categoria',
        SUM(receita_liquida),
        SUM(quantidade_liquida)
    FROM vw_gold_category_performance
),

referencia AS (
    SELECT
        receita_liquida,
        quantidade_liquida
    FROM totais
    WHERE origem = 'Silver - Vendas'
)

SELECT
    t.origem,
    t.receita_liquida,
    t.quantidade_liquida,

    t.receita_liquida - r.receita_liquida
        AS diferenca_receita,

    t.quantidade_liquida - r.quantidade_liquida
        AS diferenca_quantidade,

    CASE
        WHEN t.receita_liquida = r.receita_liquida
            AND t.quantidade_liquida = r.quantidade_liquida
            THEN 'CORRETO'
        ELSE 'DIVERGENCIA'
    END AS resultado

FROM totais AS t
CROSS JOIN referencia AS r;
