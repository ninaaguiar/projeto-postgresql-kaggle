# ============================================================
# 1 - EXTRACAO E CARREGAMENTO DA CAMADA RAW
# ============================================================

# 01. IMPORTACAO DAS BIBLIOTECAS

from pathlib import Path
from contextlib import closing

import kagglehub
import pandas as pd

from psycopg2 import sql
from psycopg2.extras import execute_values

from banco import conectar_banco

from config import (
    RAW_DIR,
    KAGGLE_COMPETITION,
    DATE_BLOCK_MIN,
    DATE_BLOCK_MAX,
    CHUNK_SIZE,
)


# 02. DOWNLOAD DOS DADOS DO KAGGLE

def baixar_dados():
    """Realiza o download caso os arquivos ainda nao existam."""

    RAW_DIR.mkdir(parents=True, exist_ok=True)

    arquivos_necessarios = [
        "item_categories.csv",
        "shops.csv",
        "items.csv",
        "sales_train.csv",
    ]

    # Verifica se os arquivos necessarios ja existem.
    if all(
        (RAW_DIR / arquivo).is_file()
        and (RAW_DIR / arquivo).stat().st_size > 0
        for arquivo in arquivos_necessarios
    ):
        print("Arquivos do Kaggle ja disponiveis.")
        print("Utilizando os arquivos existentes.")
        print(f"Diretorio: {RAW_DIR}")

        return RAW_DIR

    # Realiza o download quando faltam arquivos.
    print("Iniciando download dos dados do Kaggle...")

    caminho = kagglehub.competition_download(
        KAGGLE_COMPETITION,
        output_dir=str(RAW_DIR),
        force_download=True,
    )

    print("Download concluido!")
    print(f"Diretorio: {caminho}")

    return Path(caminho)


# 03. LIMPEZA DAS TABELAS RAW

def limpar_raw(cursor):
    """Remove cargas anteriores para evitar duplicidades."""

    cursor.execute("""
        TRUNCATE TABLE
            raw_sales,
            raw_items,
            raw_categories,
            raw_shops;
    """)

    print("Tabelas Raw preparadas para nova carga.")


# 04. INSERCAO DOS REGISTROS

def inserir_dataframe(cursor, tabela, dataframe):
    """Insere os registros preservando os valores como texto."""

    if dataframe.empty:
        return 0

    colunas = dataframe.columns.tolist()

    comando = sql.SQL(
        "INSERT INTO {} ({}) VALUES %s"
    ).format(
        sql.Identifier(tabela),
        sql.SQL(", ").join(
            sql.Identifier(coluna)
            for coluna in colunas
        ),
    )

    dados = list(
        dataframe.itertuples(index=False, name=None)
    )

    execute_values(
        cursor,
        comando.as_string(cursor),
        dados,
        page_size=1000,
    )

    return len(dados)


# 05. CARREGAMENTO DAS TABELAS MENORES

def carregar_tabela(cursor, caminho, arquivo, tabela):
    """Le um arquivo CSV e carrega sua tabela Raw."""

    dataframe = pd.read_csv(
        caminho / arquivo,
        dtype=str,
        keep_default_na=False,
        encoding="utf-8",
    )

    total = inserir_dataframe(
        cursor,
        tabela,
        dataframe,
    )

    print(f"{tabela}: {total:,} registros inseridos.")


# 06. CARREGAMENTO DAS VENDAS EM CHUNKS

def carregar_vendas(cursor, caminho):
    """Carrega as vendas dos 12 primeiros blocos mensais."""

    total = 0

    lotes = pd.read_csv(
        caminho / "sales_train.csv",
        dtype=str,
        keep_default_na=False,
        encoding="utf-8",
        chunksize=CHUNK_SIZE,
    )

    for numero, lote in enumerate(lotes, start=1):

        # Conversao temporaria apenas para filtrar o periodo.
        blocos = pd.to_numeric(
            lote["date_block_num"],
            errors="coerce",
        )

        # Preserva os valores originais das colunas.
        lote_filtrado = lote.loc[
            blocos.between(
                DATE_BLOCK_MIN,
                DATE_BLOCK_MAX,
            )
        ]

        quantidade = inserir_dataframe(
            cursor,
            "raw_sales",
            lote_filtrado,
        )

        total += quantidade

        print(
            f"Lote {numero}: "
            f"{quantidade:,} registros inseridos."
        )

    print(f"raw_sales: {total:,} registros inseridos.")


# 07. EXECUCAO DO PIPELINE RAW

def executar_extracao():
    """Executa o download e o carregamento da camada Raw."""

    try:
        caminho = baixar_dados()

        print("\nIniciando carregamento da camada Raw...")

        with closing(conectar_banco()) as conexao:
            with conexao:
                with conexao.cursor() as cursor:

                    limpar_raw(cursor)

                    carregar_tabela(
                        cursor,
                        caminho,
                        "item_categories.csv",
                        "raw_categories",
                    )

                    carregar_tabela(
                        cursor,
                        caminho,
                        "shops.csv",
                        "raw_shops",
                    )

                    carregar_tabela(
                        cursor,
                        caminho,
                        "items.csv",
                        "raw_items",
                    )

                    carregar_vendas(cursor, caminho)

        print("\nCamada Raw carregada com sucesso!")

    except Exception as erro:
        print(f"\nErro durante a extração: {erro}")
        raise SystemExit(1) from erro


# 08. PONTO DE ENTRADA DO PROGRAMA

if __name__ == "__main__":
    executar_extracao()