
from contextlib import closing

import psycopg2
from psycopg2.extras import execute_values

from config import (
    DB_HOST,
    DB_PORT,
    DB_NAME,
    DB_USER,
    DB_PASSWORD,
)


def conectar_banco(database=None):
    """Cria uma conexão com o PostgreSQL."""
    return psycopg2.connect(
        host=DB_HOST,
        port=DB_PORT,
        database=database or DB_NAME,
        user=DB_USER,
        password=DB_PASSWORD,
    )


def executar_sql(sql, parametros=None):
    """Executa um comando SQL no banco."""
    with closing(conectar_banco()) as conexao:
        with conexao:
            with conexao.cursor() as cursor:
                cursor.execute(sql, parametros)


def consultar_sql(sql, parametros=None):
    """Executa uma consulta e retorna os registros."""
    with closing(conectar_banco()) as conexao:
        with conexao:
            with conexao.cursor() as cursor:
                cursor.execute(sql, parametros)
                return cursor.fetchall()


def inserir_lote(sql, dados):
    """Insere vários registros de uma vez."""
    if not dados:
        return

    with closing(conectar_banco()) as conexao:
        with conexao:
            with conexao.cursor() as cursor:
                execute_values(
                    cursor,
                    sql,
                    dados,
                    page_size=1000,
                )


def testar_conexao():
    """Verifica a conexão com o PostgreSQL."""
    try:
        with closing(conectar_banco("postgres")) as conexao:
            with conexao.cursor() as cursor:
                cursor.execute("SELECT version();")
                versao = cursor.fetchone()

                print("Conexão realizada com sucesso!")
                print(versao[0])

    except psycopg2.Error as erro:
        print("Erro ao conectar ao PostgreSQL:")
        print(erro)
        raise SystemExit(1)


if __name__ == "__main__":
    testar_conexao()
