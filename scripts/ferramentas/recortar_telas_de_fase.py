#!/usr/bin/env python3
# ---------------------------------------------------------------------------
# FERRAMENTA: recorta as artes da Larissa (prints de celular) e salva só a
# ARTE, sem a barra de status, botões, ícones de curtida e menus do app.
#
# Entrada:  assets/referencias/telas_de_fase/*.jpg   (os prints originais)
# Saída:    assets/telas_de_fase/*.png               (as artes recortadas)
#
# Cada recorte é um retângulo (esquerda, topo, direita, baixo) em pixels do
# print original (1080 x 2340). Os números foram medidos olhando os prints.
# Se mandar um print novo, abra no GIMP/Paint, veja os cantos da arte e
# adicione uma linha na lista RECORTES.
#
# As grades do Instagram têm 3 colunas; cada miniatura é recortada sozinha
# (são pequenas, ~350 x 470 px, mas servem para cartões e pergaminhos).
#
# Como rodar (na pasta do projeto):
#   pip install pillow
#   python3 scripts/ferramentas/recortar_telas_de_fase.py
# ---------------------------------------------------------------------------
from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
ENTRADA = RAIZ / "assets/referencias/telas_de_fase"
SAIDA = RAIZ / "assets/telas_de_fase"

# Colunas e linhas das grades do Instagram (pixels do print), já sem as
# linhas pretas que separam as miniaturas.
COLUNAS = [(4, 352), (366, 714), (730, 1076)]
LINHAS_GRADE_1 = [(134, 589), (603, 1082), (1096, 1563), (1577, 2040)]
LINHAS_GRADE_2 = [(267, 726), (740, 1206), (1221, 1688)]


def celula(linhas, linha, coluna, corte_topo=0):
    """Retângulo de uma miniatura da grade. corte_topo tira o ícone do app."""
    x0, x1 = COLUNAS[coluna]
    y0, y1 = linhas[linha]
    return (x0, y0 + corte_topo, x1, y1)


# (arquivo de saída, print de entrada, retângulo)
RECORTES = [
    # --- Artes inteiras (telas de fase) ---
    ("titulo_avatar.png", "avatar-livro-notebook.jpg", (0, 634, 1080, 1612)),   # sem a estrelinha do app
    ("fase_lago_operacoes.png", "fase-lago-baus-operacoes.jpg", (0, 812, 1080, 1526)),
    ("fase_lacos_for_while.png", "for-vs-while.jpg", (0, 364, 1080, 1976)),
    ("fase_castelo_final.png", "fase-castelo-noite-barco.jpg", (182, 632, 898, 1706)),
    # --- Miniaturas da grade 1 ---
    ("mini_castelo_por_do_sol.png", "grade-insta-1.jpg", celula(LINHAS_GRADE_1, 0, 0, corte_topo=80)),
    ("mini_lago_loop.png", "grade-insta-1.jpg", celula(LINHAS_GRADE_1, 1, 1)),
    ("pergaminho_boolean.png", "grade-insta-1.jpg", celula(LINHAS_GRADE_1, 1, 2)),
    ("pergaminho_float.png", "grade-insta-1.jpg", celula(LINHAS_GRADE_1, 2, 0)),
    ("pergaminho_string.png", "grade-insta-1.jpg", celula(LINHAS_GRADE_1, 2, 1)),
    ("pergaminho_int.png", "grade-insta-1.jpg", celula(LINHAS_GRADE_1, 2, 2)),
    ("mini_vila_das_variaveis.png", "grade-insta-1.jpg", celula(LINHAS_GRADE_1, 3, 0)),
    ("mini_for_vs_while.png", "grade-insta-1.jpg", celula(LINHAS_GRADE_1, 3, 1)),
    # --- Miniaturas da grade 2 ---
    ("mini_portao.png", "grade-insta-2.jpg", celula(LINHAS_GRADE_2, 2, 0, corte_topo=80)),
    ("pergaminho_algoritmo.png", "grade-insta-2.jpg", celula(LINHAS_GRADE_2, 2, 1)),
    ("mini_inicio_jornada_algoritmo.png", "grade-insta-2.jpg", celula(LINHAS_GRADE_2, 2, 2)),
]


def main() -> None:
    SAIDA.mkdir(parents=True, exist_ok=True)
    for nome, origem, caixa in RECORTES:
        arte = Image.open(ENTRADA / origem).convert("RGB").crop(caixa)
        arte.save(SAIDA / nome, optimize=True)
        print(f"{nome:36s} {arte.size[0]}x{arte.size[1]}")


if __name__ == "__main__":
    main()
