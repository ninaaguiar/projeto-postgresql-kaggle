# Regras dos indicadores — Camada Gold

## 1. Objetivo

Este documento tem como objetivo registrar os critérios definidos para o cálculo dos indicadores utilizados nas análises da camada Gold.

Após a transformação e a validação dos dados da camada Silver, foram estabelecidas algumas regras para garantir que os resultados das análises sejam consistentes e que os indicadores sejam interpretados corretamente.

## 2. Período analisado

Assim como nas camadas Raw e Silver, serão considerados os dados de vendas referentes ao período de janeiro a dezembro de 2013.

## 3. Definição dos indicadores

### 3.1. Receita líquida

A receita líquida será calculada a partir da soma dos valores armazenados na coluna `receita_linha` da camada Silver.

`SUM(receita_linha)`

Como os registros com quantidades negativas foram preservados durante a transformação, as possíveis devoluções e estornos serão considerados no cálculo, reduzindo o valor total da receita.

### 3.2. Quantidade líquida vendida

A quantidade líquida vendida será calculada a partir da soma das quantidades registradas na coluna `item_cnt_day`.

`SUM(item_cnt_day)`

Dessa forma, as quantidades negativas serão descontadas das quantidades positivas, permitindo considerar as possíveis devoluções nas análises.

### 3.3. Diversidade de produtos comercializados

Para analisar a diversidade de produtos comercializados por cada loja, será considerada a quantidade de produtos distintos que apresentaram registros de vendas com quantidades positivas.

`COUNT(DISTINCT item_id) FILTER (WHERE item_cnt_day > 0)`

Optou-se por esse critério para evitar que produtos que apresentaram exclusivamente registros de devolução sejam considerados como produtos vendidos pela loja durante o período analisado.

Também é importante destacar que a quantidade de produtos distintos comercializados ao longo do ano não corresponde necessariamente à soma das quantidades mensais, uma vez que um mesmo produto pode ter sido vendido em diferentes meses.

### 3.4. Volume de devoluções

O volume de devoluções será calculado a partir da soma dos valores absolutos das quantidades negativas.

`COALESCE(SUM(ABS(item_cnt_day)) FILTER (WHERE item_cnt_day < 0), 0)`

Optou-se por considerar a quantidade de unidades devolvidas, e não apenas a quantidade de registros de devolução.

Dessa forma, o indicador será apresentado como um valor positivo, facilitando a comparação entre as categorias de produtos.

### 3.5. Preço médio

O preço médio será calculado a partir da média aritmética dos preços unitários registrados na camada Silver.

`AVG(item_price)`

Esse indicador não será ponderado pelas quantidades vendidas. Portanto, representa a média dos preços registrados, e não o preço médio efetivamente pago por unidade comercializada.

## 4. Organização da camada Gold

Conforme estabelecido no planejamento do projeto, serão criados dois objetos na camada Gold.

### 4.1. Tabela gold_sales_monthly_shop

A tabela será utilizada para armazenar informações agregadas por mês e loja, facilitando as análises relacionadas ao desempenho das vendas ao longo do período.

Cada registro representará uma combinação de mês e loja com movimentações na camada Silver.

### 4.2. View vw_gold_category_performance

A view será utilizada para disponibilizar informações relacionadas ao desempenho das categorias de produtos.

Os indicadores serão calculados a partir dos relacionamentos entre as tabelas de vendas, produtos e categorias da camada Silver.

## 5. Limitações das análises

Os indicadores da camada Gold serão calculados a partir dos dados tratados na camada Silver.

Dessa forma, os resultados estarão sujeitos às decisões tomadas durante o processo de transformação, incluindo a remoção de duplicidades, o tratamento dos conflitos de unicidade, a correção do preço negativo e a adequação da precisão dos valores numéricos.

Essas decisões encontram-se registradas no arquivo `docs/regras_transformacao.md`.

Além disso, as quantidades negativas serão interpretadas como possíveis devoluções ou estornos, uma vez que a base de origem não possui um campo específico que identifique o tipo de movimentação.

## 6. Validação dos indicadores

Após a criação dos objetos da camada Gold, serão realizadas consultas no PostgreSQL para verificar se os valores agregados correspondem aos dados armazenados na camada Silver.

A validação será realizada antes da utilização dos indicadores nas análises e visualizações do notebook.