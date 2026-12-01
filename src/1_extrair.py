
from pathlib import Path

import kagglehub

from config import RAW_DIR, KAGGLE_COMPETITION


def baixar_dados():
    """Realiza o download dos arquivos do Kaggle."""

    RAW_DIR.mkdir(parents=True, exist_ok=True)

    print("Iniciando download dos dados do Kaggle...")

    caminho = kagglehub.competition_download(
        KAGGLE_COMPETITION,
        output_dir=str(RAW_DIR),
    )

    print("Download concluído!")
    print(f"Diretório: {caminho}")

    return Path(caminho)


if __name__ == "__main__":
    baixar_dados()
