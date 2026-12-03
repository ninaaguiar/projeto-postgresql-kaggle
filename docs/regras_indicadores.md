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

Após a criação e o carregamento dos objetos da camada Gold, foram realizadas consultas no PostgreSQL para verificar se os indicadores correspondiam aos valores calculados diretamente a partir da camada Silver.

### 6.1. Validação da tabela gold_sales_monthly_shop

A tabela apresentou 547 registros, correspondentes às combinações distintas de mês e loja com movimentações durante o período analisado.

| Verificação | Resultado |
| --- | ---: |
| Registros esperados | 547 |
| Registros encontrados | 547 |
| Combinações ausentes | 0 |
| Combinações excedentes | 0 |
| Divergências na receita líquida | 0 |
| Divergências na quantidade líquida | 0 |
| Divergências na diversidade de produtos | 0 |

### 6.2. Validação da view vw_gold_category_performance

A view apresentou 70 categorias de produtos com movimentações durante o período analisado, considerando as 84 categorias cadastradas na camada Silver.

| Verificação | Resultado |
| --- | ---: |
| Categorias com movimentações | 70 |
| Categorias ausentes | 0 |
| Categorias excedentes | 0 |
| Divergências na receita líquida | 0 |
| Divergências na quantidade líquida | 0 |
| Divergências no volume de devoluções | 0 |
| Divergências no preço médio | 0 |

### 6.3. Conciliação dos totais entre Silver e Gold

Para verificar se os valores totais foram preservados durante a agregação dos dados, foram comparados os indicadores da camada Silver com os dois objetos da camada Gold.

| Origem | Receita líquida | Quantidade líquida |
| --- | ---: | ---: |
| Silver — Vendas | 1.217.520.103,70 | 1.562.722 |
| Gold — Tabela mensal por loja | 1.217.520.103,70 | 1.562.722 |
| Gold — View por categoria | 1.217.520.103,70 | 1.562.722 |

Não foram identificadas diferenças nos totais de receita líquida e quantidade líquida vendida.

### 6.4. Teste de reprodutibilidade

Durante a implementação da camada Gold, foi identificada a necessidade de adequar o processo de recarga da camada Silver devido à dependência referencial existente entre a tabela `gold_sales_monthly_shop` e a tabela `silver_shops`.

Para tratar essa dependência, o script `src/2_transformar.py` foi atualizado para verificar a existência da tabela Gold e incluí-la na operação de limpeza das tabelas antes de uma nova carga da camada Silver.

Após essa alteração, foram realizadas as seguintes etapas:

1. Reexecução do processo de transformação e carregamento da camada Silver.
2. Reconstrução dos objetos da camada Gold.
3. Reexecução das consultas de validação dos indicadores.
4. Conciliação dos totais de receita e quantidade entre as camadas.

O processo foi executado sem erros de dependência, preservando a quantidade de registros da camada Silver e os totais anteriormente obtidos.

As consultas de validação também não apresentaram divergências após a reconstrução da camada Gold.

É importante destacar que, após uma nova carga da camada Silver, o script `sql/2_criar_gold.sql` deverá ser executado novamente para reconstruir a tabela agregada da camada Gold.

A view, por consultar diretamente as tabelas Silver, reflete os dados disponíveis nessa camada sem necessidade de uma carga específica.

## 7. Considerações finais

Os resultados das validações demonstraram que os indicadores disponibilizados na camada Gold estão de acordo com as regras estabelecidas neste documento.

As consultas utilizadas durante a conferência e a validação dos indicadores encontram-se no arquivo `sql/1_validar_banco.sql`.

A criação e o carregamento dos objetos analíticos encontram-se no arquivo `sql/2_criar_gold.sql`.

Com a conclusão das verificações realizadas, a camada Gold encontra-se preparada para a etapa de análise exploratória dos dados e elaboração das visualizações no notebook.