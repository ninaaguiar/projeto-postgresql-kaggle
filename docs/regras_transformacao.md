# Regras de transformação — Camada Silver

## 1. Objetivo

Este documento tem como objetivo registrar as decisões tomadas durante o processo de transformação dos dados da camada Raw para a camada Silver.

Antes de iniciar o tratamento dos dados, foram realizadas algumas consultas no PostgreSQL para conhecer melhor a base de dados, identificar possíveis inconsistências e entender quais informações realmente precisavam ser corrigidas.

A ideia é não apenas realizar a limpeza dos dados, mas também entender e justificar cada alteração feita ao longo do processo.

## 2. Período analisado

Para este projeto, optou-se por trabalhar com os dados de vendas referentes ao ano de 2013, considerando os meses de janeiro a dezembro, representados pelos blocos mensais de 0 a 11.

Após a extração e o carregamento dos dados na camada Raw, obteve-se um total de 1.267.562 registros de vendas.

## 3. Análise da qualidade dos dados

Antes de iniciar a transformação, foram realizadas algumas consultas para verificar a qualidade dos dados armazenados na camada Raw.

Durante essa análise, foram identificados:

- 1 registro duplicado excedente;
- 11 grupos de registros com a mesma data, loja e produto;
- 1 registro com preço negativo;
- 3.071 registros com quantidades negativas;
- alguns registros com preços bastante elevados.

Também foi possível verificar que não havia valores nulos ou vazios nos campos de vendas analisados, nem problemas nos relacionamentos entre vendas, lojas, produtos e categorias.

A partir desses resultados, foram definidas quais informações seriam corrigidas, removidas ou mantidas.

## 4. Decisões tomadas durante a transformação

### 4.1. Registros duplicados

Durante a análise, foram encontrados dois registros exatamente iguais, referentes ao produto 20130, na loja 54, no dia 05/01/2013.

Como todas as informações eram idênticas, optou-se por considerar uma das ocorrências como uma possível duplicidade na base de origem.

Dessa forma, apenas um desses registros será mantido na camada Silver, evitando que a quantidade vendida e a receita sejam contabilizadas duas vezes.

### 4.2. Registros com a mesma data, loja e produto

Conforme estabelecido no enunciado do projeto, a tabela de vendas da camada Silver possui uma restrição de unicidade (UNIQUE), que não permite mais de um registro com a mesma combinação de data, loja e produto.

Durante a análise, foram identificados 11 grupos que apresentavam essa característica. Um deles correspondia à duplicidade exata mencionada anteriormente, enquanto os outros 10 apresentavam diferenças nos preços ou nas quantidades.

Esses registros podem representar movimentações diferentes realizadas no mesmo dia, como vendas com preços promocionais ou possíveis devoluções.

Apesar da possibilidade de serem movimentações válidas, optou-se por manter a estrutura original da tabela, respeitando os requisitos estabelecidos no enunciado do projeto.

Para definir qual registro será mantido em cada grupo, foram estabelecidos os seguintes critérios, em ordem de prioridade:

1. Quando houver conflito entre uma venda e uma possível devolução, será mantido o registro com quantidade negativa, priorizando a preservação das devoluções.
2. Nos demais casos, será mantido o registro com a maior quantidade em valor absoluto, independentemente do sinal.
3. Quando houver empate na quantidade absoluta, será mantido o registro com o maior preço.

A aplicação desses critérios permitirá manter apenas um registro por combinação de data, loja e produto, respeitando a restrição de unicidade da camada Silver.

É importante destacar que essa decisão pode resultar na exclusão de algumas movimentações válidas, influenciando os valores de quantidade vendida e receita líquida. Entretanto, todos os registros originais permanecerão disponíveis na camada Raw, permitindo futuras consultas e análises.

### 4.3. Preço negativo

Foi identificado um registro com preço negativo, no valor de -1,00, referente ao produto 2973, na loja 32, no dia 15/05/2013.

Antes de simplesmente excluir esse registro, foi realizada uma consulta para verificar o histórico de preços desse produto na mesma loja.

Também foram analisados os preços válidos praticados durante o mesmo mês, obtendo-se os seguintes resultados:

- Quantidade de registros válidos: 2;
- Menor preço: 1.249,00;
- Maior preço: 2.499,00;
- Média: 1.874,00;
- Mediana: 1.874,00.

Com base nesses resultados, optou-se por utilizar a mediana dos preços válidos do mesmo produto, na mesma loja e no mesmo mês, substituindo o valor de -1,00 por 1.874,00.

É importante destacar que esse valor é uma estimativa, pois não é possível confirmar o preço real da venda. Além disso, a correção foi baseada em apenas dois registros válidos.

Mesmo com essa limitação, optou-se pela correção em vez da exclusão, permitindo que a quantidade vendida continue sendo considerada nas análises.

### 4.4. Quantidades negativas

Durante as consultas, foram identificados 3.071 registros com quantidades negativas.

Inicialmente, esses valores poderiam ser considerados inconsistências. Porém, uma análise mais detalhada dos registros indicou que eles podem representar devoluções ou estornos de produtos.

Por esse motivo, optou-se por manter as quantidades negativas, pois a exclusão desses registros poderia interferir nos resultados das análises, aumentando indevidamente as quantidades vendidas e a receita líquida.

Além disso, nos casos em que uma venda e uma possível devolução apresentarem a mesma combinação de data, loja e produto, será dada prioridade ao registro com quantidade negativa, conforme os critérios definidos para o tratamento dos conflitos de unicidade.

Dessa forma, as quantidades negativas não serão consideradas erros apenas por apresentarem valores inferiores a zero.

### 4.5. Valores extremos (outliers)

Também foi realizada uma consulta para verificar os maiores preços encontrados na base de dados.

O maior valor identificado foi de 307.980,00, referente ao software Radmin 3, com 522 licenças.

Ao analisar os produtos com os maiores preços, foi possível perceber que muitos deles eram softwares profissionais ou produtos que envolviam múltiplas licenças, o que pode justificar os valores elevados.

Dessa forma, optou-se por manter esses registros, pois não foram encontradas evidências suficientes para considerá-los incorretos.

Um valor muito acima dos demais não significa, necessariamente, que exista um erro na base de dados.

### 4.6. Padronização dos dados

Na camada Raw, os dados foram armazenados no formato TEXT, permitindo preservar as informações de origem dentro do período selecionado para o projeto.

Na camada Silver, será realizada a conversão desses dados para os tipos adequados, como datas, números inteiros, valores numéricos e textos.

Também serão removidos espaços desnecessários dos campos textuais, mantendo os nomes dos produtos, lojas e categorias em seu idioma original.

### 4.7. Integridade referencial

Foram realizadas consultas para verificar se todas as vendas possuíam lojas e produtos correspondentes nas tabelas de cadastro, assim como se todos os produtos estavam relacionados a uma categoria existente.

Não foram encontradas inconsistências nessas verificações.

Na camada Silver, serão mantidas as chaves primárias e estrangeiras para garantir que esses relacionamentos continuem sendo respeitados.

### 4.8. Cálculo da receita e precisão dos valores

Para facilitar as análises financeiras, foi utilizada a coluna `receita_linha`, calculada a partir da multiplicação do preço do produto pela quantidade registrada.

`receita_linha = item_price * item_cnt_day`

Após o primeiro carregamento da camada Silver, foram realizadas consultas para verificar se os valores armazenados nessa coluna correspondiam corretamente ao resultado da multiplicação.

Durante essa validação, foram identificados 3.842 registros com divergências no cálculo da receita.

A partir desse resultado, foram realizadas novas consultas para entender a origem dessas diferenças e avaliar o impacto financeiro.

Foram obtidos os seguintes resultados:

| Indicador | Resultado |
|---|---:|
| Total de registros com divergências | 3.842 |
| Menor diferença absoluta | 0,01 |
| Maior diferença absoluta | 1,21 |
| Diferença média absoluta | 0,0244 |
| Soma das diferenças absolutas | 93,56 |
| Diferença líquida na receita | -11,72 |

Durante a investigação, foi possível identificar que a base de origem possuía 3.842 registros com preços que apresentavam precisão superior a duas casas decimais.

Inicialmente, o cálculo da receita era realizado antes da adequação dos preços à precisão definida na estrutura da tabela Silver. Dessa forma, o preço armazenado no PostgreSQL nem sempre correspondia exatamente ao preço utilizado no cálculo da receita.

Também foi realizada uma consulta para verificar a precisão das quantidades, não sendo encontrados registros com precisão superior a três casas decimais.

Como a estrutura estabelecida para a camada Silver utiliza duas casas decimais para os preços e três para as quantidades, optou-se por adequar o cálculo da receita a essa estrutura, utilizando os valores com a mesma precisão adotada no armazenamento.

Após a alteração no script de transformação e a realização de uma nova carga, as consultas de validação foram executadas novamente.

Não foram encontradas divergências no cálculo da receita após a correção.

As 3.071 ocorrências com quantidades negativas também foram preservadas, apresentando receitas negativas e permitindo que possíveis devoluções e estornos continuem sendo considerados nas análises financeiras.

Os valores com a precisão original permanecem disponíveis na camada Raw, possibilitando futuras consultas e comparações.

### 4.9. Preservação dos dados originais

Todas as correções e tratamentos serão realizados durante a transformação para a camada Silver.

Os registros armazenados na camada Raw não serão alterados durante esse processo.

Optou-se por manter essa separação para que seja possível consultar os dados originais sempre que necessário, comparar os resultados e realizar novamente o processo de transformação.

## 5. Resultados esperados

Com base nas análises realizadas e nas decisões tomadas, são esperados os seguintes resultados:

| Descrição | Quantidade |
|---|---:|
| Registros de vendas na camada Raw | 1.267.562 |
| Registros duplicados exatos removidos | 1 |
| Registros removidos por conflitos de unicidade, além da duplicidade exata | 10 |
| Total de registros removidos | 11 |
| Registros com preço corrigido | 1 |
| Registros esperados na camada Silver | 1.267.551 |

A correção do preço negativo não resultará na exclusão do registro, uma vez que apenas o seu valor será substituído.

Os resultados serão conferidos após o carregamento da camada Silver, por meio de novas consultas no PostgreSQL. Também será verificada a preservação das quantidades negativas e a ausência de conflitos com as restrições estabelecidas na estrutura das tabelas.

Caso sejam identificadas outras inconsistências durante o processo, elas também serão analisadas e documentadas antes de qualquer alteração.

## 6. Resultados obtidos após a transformação

Após a aplicação das regras de transformação e o carregamento dos dados na camada Silver, foram realizadas novas consultas no PostgreSQL para verificar se os resultados correspondiam ao que havia sido definido anteriormente.

### 6.1. Comparação entre as camadas Raw e Silver

| Tabela | Raw | Silver | Diferença |
|---|---:|---:|---:|
| Categorias | 84 | 84 | 0 |
| Lojas | 60 | 60 | 0 |
| Produtos | 22.170 | 22.170 | 0 |
| Vendas | 1.267.562 | 1.267.551 | 11 |

A diferença de 11 registros na tabela de vendas corresponde à remoção de uma duplicidade exata e de dez registros que apresentavam conflitos de unicidade.

Não houve redução na quantidade de registros das tabelas de categorias, lojas e produtos.

### 6.2. Validação da qualidade dos dados

Após o carregamento da camada Silver e a correção das divergências no cálculo da receita, foram obtidos os seguintes resultados:

| Verificação | Resultado |
|---|---:|
| Valores nulos nos campos de vendas analisados | 0 |
| Grupos com conflitos de unicidade | 0 |
| Preços negativos | 0 |
| Preços zerados | 0 |
| Quantidades zeradas | 0 |
| Quantidades negativas preservadas | 3.071 |
| Divergências no cálculo da receita | 0 |
| Quantidades negativas com receita não negativa | 0 |
| Receitas negativas | 3.071 |
| Vendas sem loja correspondente | 0 |
| Vendas sem produto correspondente | 0 |
| Produtos sem categoria correspondente | 0 |

Também foi confirmada a correção do preço negativo do produto 2973, na loja 32, cujo valor passou de -1,00 para 1.874,00.

O maior preço identificado na base, no valor de 307.980,00, foi mantido conforme a decisão estabelecida para o tratamento dos valores extremos.

### 6.3. Validação dos critérios de deduplicação

Para verificar se os critérios definidos para o tratamento dos conflitos de unicidade foram respeitados, foi realizada uma comparação entre os registros da camada Raw e os registros mantidos na camada Silver.

Os 11 grupos analisados apresentaram resultados corretos, confirmando a aplicação dos critérios de prioridade estabelecidos nas regras de transformação.

### 6.4. Validação do período analisado

| Indicador | Resultado |
|---|---|
| Primeira data | 01/01/2013 |
| Última data | 31/12/2013 |
| Menor bloco mensal | 0 |
| Maior bloco mensal | 11 |
| Total de meses | 12 |
| Registros fora do ano de 2013 | 0 |
| Blocos mensais inválidos | 0 |
| Blocos mensais inconsistentes | 0 |

Foi possível confirmar que os registros de vendas armazenados na camada Silver pertencem ao período estabelecido para o projeto e que os blocos mensais correspondem corretamente às datas das vendas.

### 6.5. Considerações finais

Os resultados obtidos após a transformação corresponderam aos resultados esperados.

Além das inconsistências identificadas inicialmente na camada Raw, o processo de validação permitiu identificar uma diferença relacionada à precisão dos preços e ao cálculo da receita, que foi investigada e corrigida antes da finalização desta etapa.

As consultas utilizadas durante o diagnóstico, a investigação e a validação dos dados encontram-se no arquivo `sql/1_validar_banco.sql`.

Com a conclusão das verificações previstas, a camada Silver encontra-se preparada para a próxima etapa do projeto, respeitando as regras de transformação definidas e os requisitos estabelecidos no enunciado.