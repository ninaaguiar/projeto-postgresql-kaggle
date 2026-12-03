
-- Projeto avaliativo de Analise de Dados
-- Camada Gold: Criacao dos objetos analiticos
-- Arquitetura Medallion: Gold

-- Executar os comandos no banco projeto_vendas.

BEGIN;

-- 1. CRIACAO DA TABELA GOLD

CREATE TABLE IF NOT EXISTS gold_sales_monthly_shop (
    date_block_num INTEGER NOT NULL,
    shop_id INTEGER NOT NULL,
    receita_liquida NUMERIC(18,2) NOT NULL,
    quantidade_liquida NUMERIC(18,3) NOT NULL,
    diversidade_itens INTEGER NOT NULL,

    PRIMARY KEY (date_block_num, shop_id),

    FOREIGN KEY (shop_id)
        REFERENCES silver_shops(shop_id),

    CHECK (date_block_num BETWEEN 0 AND 11),

    CHECK (diversidade_itens >= 0)
);

-- 2. CARREGAMENTO DA TABELA GOLD

-- Limpeza dos registros para permitir uma nova carga.

TRUNCATE TABLE gold_sales_monthly_shop;

-- Consolidacao das vendas por mes e loja.

INSERT INTO gold_sales_monthly_shop (
    date_block_num,
    shop_id,
    receita_liquida,
    quantidade_liquida,
    diversidade_itens
)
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
    shop_id;

COMMIT;


-- 3. CRIACAO DA VIEW GOLD

-- Consolidacao dos indicadores por categoria
-- de produto durante o periodo analisado.

CREATE OR REPLACE VIEW vw_gold_category_performance AS
SELECT
    c.item_category_id,
    c.item_category_name,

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
    ON p.item_id = v.item_id

INNER JOIN silver_categories AS c
    ON c.item_category_id = p.item_category_id

GROUP BY
    c.item_category_id,
    c.item_category_name;
