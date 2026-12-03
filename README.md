# Análise de Dados de Vendas — 2013

## 1. Apresentação

Este projeto foi desenvolvido com finalidade avaliativa na área de Análise de Dados, utilizando Python e PostgreSQL para extração, armazenamento, tratamento e análise de dados de vendas.

O projeto utiliza a arquitetura Medallion, organizada em três camadas: Raw, Silver e Gold.

## 2. Objetivo

Analisar os dados de vendas referentes ao ano de 2013, identificando o desempenho das lojas, dos produtos e das categorias, além da evolução mensal da receita e do volume de devoluções.

## 3. Base de dados

Os dados foram obtidos na plataforma Kaggle, por meio da competição Predict Future Sales.

Fonte: https://www.kaggle.com/competitions/competitive-data-science-predict-future-sales

Arquivos utilizados:

- sales_train.csv
- items.csv
- item_categories.csv
- shops.csv

O período analisado corresponde aos meses de janeiro a dezembro de 2013, representados pelos blocos mensais de 0 a 11.

## 4. Tecnologias utilizadas

- Python 3.14.5
- PostgreSQL 18
- Pandas
- Psycopg2
- KaggleHub
- Python-dotenv
- Matplotlib
- Seaborn
- Jupyter Notebook
- VS Code
- pgAdmin
- Git e GitHub

## 5. Arquitetura do projeto

### Camada Raw

Responsável pelo armazenamento dos dados originais, preservando os valores recebidos dos arquivos CSV e realizando o recorte temporal das vendas.

### Camada Silver

Responsável pelo tratamento e pela organização dos dados, incluindo:

- Conversão dos tipos de dados.
- Remoção de duplicidades.
- Tratamento de inconsistências.
- Padronização da precisão numérica.
- Preservação dos registros de devoluções.
- Cálculo da receita por registro.
- Aplicação de restrições de integridade.

### Camada Gold

Responsável pela consolidação dos indicadores utilizados nas análises de negócio.

Foram criados dois objetos analíticos:

- `gold_sales_monthly_shop`: tabela com indicadores mensais por loja.
- `vw_gold_category_performance`: view com indicadores por categoria de produto.

### Relacionamento entre as tabelas Silver

```mermaid
erDiagram
    silver_categories ||--o{ silver_items : possui
    silver_items ||--o{ silver_sales : relaciona
    silver_shops ||--o{ silver_sales : registra
```

As tabelas da camada Silver são relacionadas por chaves primárias e estrangeiras, garantindo a integridade referencial entre categorias, produtos, lojas e vendas.

## 6. Estrutura do projeto

```text
projeto-postgresql-kaggle/
├── docs/
│   ├── regras_indicadores.md
│   └── regras_transformacao.md
├── notebooks/
│   └── 3_analise.ipynb
├── sql/
│   ├── 0_criar_banco.sql
│   ├── 1_validar_banco.sql
│   └── 2_criar_gold.sql
├── src/
│   ├── 1_extrair.py
│   ├── 2_transformar.py
│   ├── banco.py
│   └── config.py
├── .env.example
├── .gitignore
├── requirements.txt
└── README.md
```

## 7. Instruções de execução

### 7.1. Clonar o repositório

```bash
git clone https://github.com/ninaaguiar/projeto-postgresql-kaggle.git
cd projeto-postgresql-kaggle
```

### 7.2. Criar o ambiente virtual

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

### 7.3. Instalar as dependências

```bash
pip install -r requirements.txt
```

### 7.4. Configurar as variáveis de ambiente

Criar uma cópia do arquivo `.env.example` com o nome `.env`.

```powershell
Copy-Item .env.example .env
```

Preencher as informações de conexão com o PostgreSQL e a credencial do Kaggle.

O arquivo `.env` não deve ser compartilhado ou versionado.

Para realizar o download dos dados, é necessário possuir acesso à competição no Kaggle e aceitar suas regras, quando solicitado.

### 7.5. Criar o banco de dados

No pgAdmin, abrir o arquivo:

`sql/0_criar_banco.sql`

Executar inicialmente apenas o comando de criação do banco de dados:

```sql
CREATE DATABASE projeto_vendas;
```

Em seguida, conectar-se ao banco `projeto_vendas` e executar os demais comandos do arquivo para criar as tabelas Raw e Silver.

### 7.6. Executar a extração dos dados

```bash
python src/1_extrair.py
```

### 7.7. Executar a transformação dos dados

```bash
python src/2_transformar.py
```

### 7.8. Criar a camada Gold

Executar o arquivo abaixo no banco `projeto_vendas`, utilizando o pgAdmin:

`sql/2_criar_gold.sql`

### 7.9. Validar os dados

Executar as consultas disponíveis no arquivo:

`sql/1_validar_banco.sql`

As consultas permitem verificar a qualidade, a integridade e a consistência dos dados entre as camadas.

### 7.10. Executar o notebook de análise

Abrir o arquivo:

`notebooks/3_analise.ipynb`

Selecionar o ambiente virtual do projeto como kernel e executar todas as células do notebook.

## 8. Perguntas de negócio

O notebook foi desenvolvido para responder às seguintes perguntas:

1. Quais são as cinco lojas com maior receita líquida em 2013?
2. Quais são os dez itens com maior quantidade líquida vendida?
3. Qual mês apresentou a maior receita líquida em 2013?
4. Quais são as cinco categorias com maior receita líquida?
5. Qual loja apresentou a maior diversidade de produtos comercializados?
6. Quais categorias apresentaram o maior volume de devoluções?

## 9. Principais resultados

| Indicador | Resultado |
|---|---:|
| Registros de vendas na camada Raw | 1.267.562 |
| Registros de vendas na camada Silver | 1.267.551 |
| Registros da tabela Gold | 547 |
| Categorias presentes na view Gold | 70 |
| Receita líquida total | 1.217.520.103,70 |
| Quantidade líquida total | 1.562.722 |

Entre os principais resultados encontrados, destacam-se:

- A loja de ID 31 apresentou a maior receita líquida.
- O produto de ID 20949 apresentou a maior quantidade líquida vendida.
- Dezembro foi o mês com maior receita líquida.
- Maio foi o mês com menor receita líquida.
- A categoria de jogos para PS3 apresentou a maior receita líquida.
- A loja de ID 54 apresentou a maior diversidade de produtos, com 10.427 itens distintos comercializados.
- A categoria de jogos para PC — edições padrão apresentou o maior volume de devoluções, com 442 unidades.

As validações realizadas não identificaram divergências entre os indicadores comparados das camadas Silver e Gold.

## 10. Documentação complementar

As regras adotadas durante o desenvolvimento estão disponíveis nos seguintes arquivos:

- [Regras de transformação](docs/regras_transformacao.md)
- [Regras dos indicadores](docs/regras_indicadores.md)
- [Notebook de análise](notebooks/3_analise.ipynb)

## 11. Versionamento

O desenvolvimento foi organizado em branches específicas para cada etapa:

- feature/banco
- feature/raw
- feature/silver
- feature/gold
- feature/analise
- feature/documentacao

As etapas foram integradas à branch principal após suas respectivas verificações.

## 12. Limitações e melhorias futuras

A análise está limitada aos dados de vendas de 2013, não permitindo comparações entre diferentes anos.

A base de dados não apresenta informações sobre os custos dos produtos, o que impossibilita a análise de lucro e margem de rentabilidade.

Como melhorias futuras, seria possível:

- Ampliar a análise para os demais períodos disponíveis na base.
- Automatizar a execução das etapas do pipeline.
- Desenvolver um dashboard interativo para acompanhamento dos indicadores.

## 13. Conclusão

O desenvolvimento deste projeto permitiu aplicar conhecimentos relacionados à extração, transformação, armazenamento e análise de dados.

A utilização da arquitetura Medallion contribuiu para a organização dos dados e para a separação das etapas de processamento.

As consultas SQL e as visualizações desenvolvidas no notebook possibilitaram responder às perguntas de negócio e identificar informações relevantes sobre o desempenho das vendas durante o período analisado.