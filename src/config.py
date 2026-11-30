
import os
from pathlib import Path

from dotenv import load_dotenv


# Diretórios do projeto
BASE_DIR = Path(__file__).resolve().parent.parent
RAW_DIR = BASE_DIR / "data" / "raw"

# Carregar as variáveis de ambiente
load_dotenv(BASE_DIR / ".env")

# Configurações do PostgreSQL
DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = int(os.getenv("DB_PORT", "5432"))
DB_NAME = os.getenv("DB_NAME")
DB_USER = os.getenv("DB_USER")
DB_PASSWORD = os.getenv("DB_PASSWORD")

# Configurações do Kaggle
KAGGLE_COMPETITION = (
    "competitive-data-science-predict-future-sales"
)

# Escopo temporal do projeto
DATE_BLOCK_MIN = 0
DATE_BLOCK_MAX = 11

# Quantidade de registros por lote
CHUNK_SIZE = 100_000
