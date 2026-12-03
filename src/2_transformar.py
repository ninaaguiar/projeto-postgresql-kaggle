
from contextlib import closing
from decimal import Decimal, ROUND_HALF_UP
from statistics import median

import pandas as pd
from psycopg2.extras import execute_values

from banco import conectar_banco
from config import DATE_BLOCK_MIN, DATE_BLOCK_MAX, CHUNK_SIZE


# ==================================================
# 1. LEITURA DOS DADOS DA CAMADA RAW
# ==================================================

def ler_tabela(conexao, tabela):
    """Realiza a leitura dos registros de uma tabela Raw."""

    with conexao.cursor() as cursor:
        cursor.execute(f"SELECT * FROM {tabela};")

        colunas = [coluna[0] for coluna in cursor.description]
        registros = cursor.fetchall()

    return pd.DataFrame(registros, columns=colunas)


# ==================================================
# 2. TRANSFORMACAO DAS CATEGORIAS
# ==================================================

def transformar_categorias(df):
    """Converte os tipos e padroniza os nomes das categorias."""

    df = df.copy()

    df["item_category_id"] = df["item_category_id"].astype(int)
    df["item_category_name"] = df["item_category_name"].str.strip()

    return df[["item_category_id", "item_category_name"]]


# ==================================================
# 3. TRANSFORMACAO DAS LOJAS
# ==================================================

def transformar_lojas(df):
    """Converte os tipos e padroniza os nomes das lojas."""

    df = df.copy()

    df["shop_id"] = df["shop_id"].astype(int)
    df["shop_name"] = df["shop_name"].str.strip()

    return df[["shop_id", "shop_name"]]


# ==================================================
# 4. TRANSFORMACAO DOS PRODUTOS
# ==================================================

def transformar_produtos(df):
    """Converte os tipos e padroniza os nomes dos produtos."""

    df = df.copy()

    df["item_id"] = df["item_id"].astype(int)
    df["item_category_id"] = df["item_category_id"].astype(int)
    df["item_name"] = df["item_name"].str.strip()

    return df[["item_id", "item_name", "item_category_id"]]


# ==================================================
# 5. TRANSFORMACAO DAS VENDAS
# ==================================================

def transformar_vendas(df):
    """Aplica as regras de transformacao da camada Silver."""

    df = df.copy()

    print(f"Registros recebidos da Raw: {len(df):,}")

    # Conversao dos tipos de dados

    df["data_venda"] = pd.to_datetime(
        df["date"],
        format="%d.%m.%Y",
        errors="raise",
    ).dt.date

    df["date_block_num"] = df["date_block_num"].astype(int)
    df["shop_id"] = df["shop_id"].astype(int)
    df["item_id"] = df["item_id"].astype(int)

    df["item_price"] = df["item_price"].map(
        lambda valor: Decimal(str(valor).strip())
    )

    df["item_cnt_day"] = df["item_cnt_day"].map(
        lambda valor: Decimal(str(valor).strip())
    )

    df = df.drop(columns=["date"])

    # Validacao do periodo analisado

    periodo_valido = df["date_block_num"].between(
        DATE_BLOCK_MIN,
        DATE_BLOCK_MAX,
    )

    if not periodo_valido.all():
        raise ValueError("Foram encontrados registros fora do periodo.")

    # Remocao das duplicidades exatas

    total_antes = len(df)

    df = df.drop_duplicates().copy()

    duplicados = total_antes - len(df)

    print(f"Duplicidades exatas removidas: {duplicados:,}")

    # Correcao dos precos negativos
    # Utiliza a mediana dos precos validos do mesmo
    # produto, loja e bloco mensal.

    precos_negativos = df["item_price"] < 0
    total_corrigidos = int(precos_negativos.sum())

    for indice in df.index[precos_negativos]:

        registro = df.loc[indice]

        precos_validos = df.loc[
            (df["item_id"] == registro["item_id"])
            & (df["shop_id"] == registro["shop_id"])
            & (df["date_block_num"] == registro["date_block_num"])
            & (df["item_price"] > 0),
            "item_price",
        ]

        if precos_validos.empty:
            raise ValueError(
                "Nao foram encontrados precos validos para correcao."
            )

        mediana = median(precos_validos)

        df.loc[indice, "item_price"] = mediana

        print(
            f"Preco corrigido: produto {registro['item_id']}, "
            f"loja {registro['shop_id']}, "
            f"novo preco: {mediana:.2f}"
        )

    print(f"Total de precos corrigidos: {total_corrigidos:,}")

    # Tratamento dos conflitos de unicidade
    #
    # Ordem de prioridade:
    # 1. Quantidades negativas (possiveis devolucoes);
    # 2. Maior quantidade em valor absoluto;
    # 3. Maior preco.

    df["prioridade_devolucao"] = df["item_cnt_day"] < 0
    df["quantidade_absoluta"] = df["item_cnt_day"].abs()

    df = df.sort_values(
        by=[
            "prioridade_devolucao",
            "quantidade_absoluta",
            "item_price",
        ],
        ascending=[False, False, False],
    )

    total_antes = len(df)

    df = df.drop_duplicates(
        subset=["data_venda", "shop_id", "item_id"],
        keep="first",
    ).copy()

    conflitos_removidos = total_antes - len(df)

    print(
        f"Registros removidos por conflitos de unicidade: "
        f"{conflitos_removidos:,}"
    )

    # Padronizacao da precisao numerica
    # Adequa os valores aos tipos definidos na camada Silver
    # antes de realizar o calculo da receita.

    df["item_price"] = df["item_price"].map(
        lambda valor: valor.quantize(
        Decimal("0.01"),
        rounding=ROUND_HALF_UP,
        )
    )

    df["item_cnt_day"] = df["item_cnt_day"].map(
        lambda valor: valor.quantize(
        Decimal("0.001"),
        rounding=ROUND_HALF_UP,
        )
    )

    # Calculo da receita por registro
    # Utiliza os valores ja padronizados para garantir
    # a consistencia com os dados armazenados na Silver.

    df["receita_linha"] = (
    df["item_price"] * df["item_cnt_day"]
    ).map(
        lambda valor: valor.quantize(
        Decimal("0.01"),
        rounding=ROUND_HALF_UP,
        )
    )

    print("Precisao numerica padronizada.")
    print("Receita por registro calculada.")

    # Preservacao das quantidades negativas e dos outliers

    total_devolucoes = int((df["item_cnt_day"] < 0).sum())

    print(f"Quantidades negativas preservadas: {total_devolucoes:,}")
    print(f"Registros apos a transformacao: {len(df):,}")

    # Selecao das colunas da camada Silver

    return df[
        [
            "data_venda",
            "date_block_num",
            "shop_id",
            "item_id",
            "item_price",
            "item_cnt_day",
            "receita_linha",
        ]
    ]


# ==================================================
# 6. PREPARACAO DAS TABELAS SILVER
# ==================================================


def preparar_tabelas(cursor):
    """Prepara as tabelas Silver e suas dependencias para uma nova carga."""

    # Verificacao da existencia da tabela Gold

    cursor.execute(
        """
        SELECT to_regclass(
            'public.gold_sales_monthly_shop'
        );
        """
    )

    gold_existe = cursor.fetchone()[0] is not None

    # Limpeza das tabelas respeitando as dependencias

    if gold_existe:

        cursor.execute(
            """
            TRUNCATE TABLE
                gold_sales_monthly_shop,
                silver_sales,
                silver_items,
                silver_shops,
                silver_categories
            RESTART IDENTITY;
            """
        )

        print(
            "Tabela Gold limpa para posterior recarga."
        )

    else:

        cursor.execute(
            """
            TRUNCATE TABLE
                silver_sales,
                silver_items,
                silver_shops,
                silver_categories
            RESTART IDENTITY;
            """
        )

    print("Tabelas Silver preparadas para nova carga.")

# ==================================================
# 7. CARREGAMENTO DOS DADOS
# ==================================================

def carregar_tabela(cursor, tabela, df):
    """Realiza a insercao dos registros em lotes."""

    colunas = ", ".join(df.columns)

    sql = f"""
        INSERT INTO {tabela} ({colunas})
        VALUES %s;
    """

    total = 0

    for inicio in range(0, len(df), CHUNK_SIZE):

        lote = df.iloc[inicio:inicio + CHUNK_SIZE]

        dados = list(
            lote.itertuples(index=False, name=None)
        )

        execute_values(
            cursor,
            sql,
            dados,
            page_size=1000,
        )

        total += len(dados)

        if tabela == "silver_sales":
            print(f"Vendas carregadas: {total:,}")

    print(f"{tabela}: {total:,} registros inseridos.")


# ==================================================
# 8. EXECUCAO DA TRANSFORMACAO E CARREGAMENTO
# ==================================================

def executar_transformacao():
    """Executa a transformacao e a carga da camada Silver."""

    print("Iniciando transformacao dos dados...")

    with closing(conectar_banco()) as conexao:

        with conexao:

            categorias = transformar_categorias(
                ler_tabela(conexao, "raw_categories")
            )

            lojas = transformar_lojas(
                ler_tabela(conexao, "raw_shops")
            )

            produtos = transformar_produtos(
                ler_tabela(conexao, "raw_items")
            )

            vendas = transformar_vendas(
                ler_tabela(conexao, "raw_sales")
            )

            print("\nIniciando carregamento da camada Silver...")

            with conexao.cursor() as cursor:

                preparar_tabelas(cursor)

                carregar_tabela(
                    cursor, "silver_categories", categorias
                )

                carregar_tabela(
                    cursor, "silver_shops", lojas
                )

                carregar_tabela(
                    cursor, "silver_items", produtos
                )

                carregar_tabela(
                    cursor, "silver_sales", vendas
                )

    print("\nCamada Silver carregada com sucesso!")


# ==================================================
# 9. EXECUCAO PRINCIPAL
# ==================================================

if __name__ == "__main__":

    try:
        executar_transformacao()

    except Exception as erro:
        print(f"Erro durante a transformacao: {erro}")
        raise SystemExit(1)
