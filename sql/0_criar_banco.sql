
-- Projeto avaliativo de Analise de Dados
-- Fase 0: Criacao do banco e das tabelas
-- Arquitetura Medallion: Raw e Silver

-- =========================================
-- 1. CRIACAO DO BANCO DE DADOS
-- =========================================

CREATE DATABASE projeto_vendas;

-- A partir daqui, conectar ao banco projeto_vendas
-- antes de executar os comandos seguintes.

-- =========================================
-- 2. CAMADA RAW
-- =========================================

CREATE TABLE IF NOT EXISTS raw_sales (
    date TEXT,
    date_block_num TEXT,
    shop_id TEXT,
    item_id TEXT,
    item_price TEXT,
    item_cnt_day TEXT
);

CREATE TABLE IF NOT EXISTS raw_items (
    item_name TEXT,
    item_id TEXT,
    item_category_id TEXT
);

CREATE TABLE IF NOT EXISTS raw_categories (
    item_category_name TEXT,
    item_category_id TEXT
);

CREATE TABLE IF NOT EXISTS raw_shops (
    shop_name TEXT,
    shop_id TEXT
);

-- =========================================
-- 3. CAMADA SILVER
-- =========================================

CREATE TABLE IF NOT EXISTS silver_categories (
    item_category_id INTEGER PRIMARY KEY,
    item_category_name VARCHAR(255) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS silver_shops (
    shop_id INTEGER PRIMARY KEY,
    shop_name VARCHAR(255) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS silver_items (
    item_id INTEGER PRIMARY KEY,
    item_name VARCHAR(255) NOT NULL,
    item_category_id INTEGER NOT NULL,

    FOREIGN KEY (item_category_id)
        REFERENCES silver_categories(item_category_id),

    CHECK (char_length(trim(item_name)) > 0)
);

CREATE TABLE IF NOT EXISTS silver_sales (
    id_venda BIGSERIAL PRIMARY KEY,
    data_venda DATE NOT NULL,
    date_block_num INTEGER NOT NULL,
    shop_id INTEGER NOT NULL,
    item_id INTEGER NOT NULL,
    item_price NUMERIC(12,2) NOT NULL,
    item_cnt_day NUMERIC(10,3) NOT NULL,
    receita_linha NUMERIC(14,2),

    FOREIGN KEY (shop_id)
        REFERENCES silver_shops(shop_id),

    FOREIGN KEY (item_id)
        REFERENCES silver_items(item_id),

    CHECK (item_price >= 0),

    CHECK (date_block_num BETWEEN 0 AND 11),

    UNIQUE (data_venda, shop_id, item_id)
);
