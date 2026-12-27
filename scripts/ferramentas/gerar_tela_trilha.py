#!/usr/bin/env python3
# ---------------------------------------------------------------------------
# FERRAMENTA: monta a arte da TELA DE FASE da "Trilha até o Lago"
# (assets/telas_de_fase/fase_trilha_ate_o_lago.png) juntando as próprias
# imagens da fase de plataforma: céu, montanhas, colinas, árvores, chão,
# blocos { }, gemas, joaninha, portal e a personagem.
# Rode DEPOIS do gerar_plataforma.py:
#   python3 scripts/ferramentas/gerar_tela_trilha.py
# ---------------------------------------------------------------------------
import os
from PIL import Image

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
P = os.path.join(RAIZ, "assets", "sprites", "plataforma")


def abrir(nome):
    return Image.open(os.path.join(P, nome + ".png")).convert("RGBA")


def main():
    w, h, chao = 640, 360, 280
    img = abrir("ceu").copy()
    for nome, base, tom in (("nuvens", 120, None), ("montanhas", 240, (235, 240, 255)),
                            ("colinas", 262, (230, 242, 255)), ("arvores", 286, (214, 230, 255))):
        camada = abrir(nome)
        if tom:
            r, g, b, a = camada.split()
            r = r.point(lambda v: v * tom[0] // 255); g = g.point(lambda v: v * tom[1] // 255)
            b = b.point(lambda v: v * tom[2] // 255)
            camada = Image.merge("RGBA", (r, g, b, a))
        img.alpha_composite(camada, (0, base - camada.height))
    tiles = abrir("tiles")
    for x in range(0, w, 32):
        for y in range(chao, h, 32):
            linha = 0 if y == chao else 1
            img.alpha_composite(tiles.crop((32 * (1 + (x // 32) % 2), 32 * linha, 32 * (2 + (x // 32) % 2), 32 * (linha + 1))), (x, y))
    for x in range(400, 528, 32):
        img.alpha_composite(tiles.crop((32 * (0 if x == 400 else 2 if x == 496 else 1), 64, 32 * (1 if x == 400 else 3 if x == 496 else 2), 96)), (x, 170))
    bloco = abrir("bloco_codigo").crop((0, 0, 32, 32)); tijolo = tiles.crop((96, 64, 128, 96))
    for i, b in enumerate((bloco, tijolo, bloco)):
        img.alpha_composite(b, (180 + i * 32, 150))
    gema = Image.open(os.path.join(RAIZ, "assets", "sprites", "itens", "gema_xp.png")).convert("RGBA").crop((0, 0, 18, 24))
    for i in range(4):
        img.alpha_composite(gema, (420 + i * 26, 130 - (8 if i in (1, 2) else 0)))
    for nome, x in (("arbusto", 40), ("flores_1", 130), ("flores_2", 300), ("arbusto_flores", 350)):
        s = abrir(nome); img.alpha_composite(s, (x, chao - s.height + 1))
    img.alpha_composite(abrir("portal"), (540, chao - 120 + 1))
    img.alpha_composite(abrir("joaninha").crop((0, 0, 36, 26)), (380, chao - 26 + 1))
    img.alpha_composite(abrir("jogadora").crop((200, 0, 240, 76)), (210, 184))   # pulando, batendo no bloco
    img.alpha_composite(abrir("chave").crop((28, 0, 56, 20)), (460, 150))
    destino = os.path.join(RAIZ, "assets", "telas_de_fase", "fase_trilha_ate_o_lago.png")
    img.convert("RGB").save(destino)
    print("  ", os.path.relpath(destino, RAIZ), img.size)


if __name__ == "__main__":
    main()
