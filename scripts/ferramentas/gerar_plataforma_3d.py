#!/usr/bin/env python3
# ---------------------------------------------------------------------------
# Gera assets/sprites/plataforma/tiles_3d.png: o atlas dos BLOCOS 3D da fase
# de plataforma vista de lado (2.5D).
#
# As 3 primeiras linhas são o tiles.png original (frente dos blocos: grama,
# terra, plataforma e tijolo). A 4ª linha é nova: os TOPOS que aparecem
# quando a câmera olha um pouquinho de cima:
#   coluna 0 e 1 -> topo de grama (duas variações)
#   coluna 2     -> topo da plataforma flutuante (azul-piscina com luzinhas)
#   coluna 3     -> topo do tijolo de bits
#   coluna 4     -> terra pura (lado de baixo / laterais escuras)
#
# Uso: python3 scripts/ferramentas/gerar_plataforma_3d.py
# ---------------------------------------------------------------------------
import os
import random
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PASTA = os.path.join(RAIZ, "assets", "sprites", "plataforma")
T = 32

# Paleta tirada do próprio tiles.png
GRAMA = [(76, 179, 64), (126, 214, 80), (194, 240, 112), (58, 150, 56)]
PLAT = [(94, 214, 200), (42, 161, 168), (176, 244, 228), (255, 230, 140), (29, 106, 120)]


def topo_grama(sorteio):
    img = Image.new("RGBA", (T, T), GRAMA[0] + (255,))
    px = img.load()
    for _ in range(70):                      # tufinhos claros (2x1 ou 1x2)
        x, y = sorteio.randrange(T), sorteio.randrange(T)
        cor = GRAMA[1] if sorteio.random() < 0.7 else GRAMA[2]
        px[x, y] = cor + (255,)
        if sorteio.random() < 0.5:
            px[(x + 1) % T, y] = cor + (255,)
        else:
            px[x, (y + 1) % T] = cor + (255,)
    for _ in range(26):                      # pontinhos escuros (profundidade)
        x, y = sorteio.randrange(T), sorteio.randrange(T)
        px[x, y] = GRAMA[3] + (255,)
    for _ in range(3):                       # florzinhas
        x, y = sorteio.randrange(1, T - 1), sorteio.randrange(1, T - 1)
        cor = sorteio.choice([(255, 236, 140), (255, 160, 200), (255, 255, 255)])
        px[x, y] = cor + (255,)
    return img


def topo_plataforma():
    img = Image.new("RGBA", (T, T), PLAT[0] + (255,))
    px = img.load()
    for x in range(T):
        for y in range(T):
            if x in (0, T - 1):
                px[x, y] = PLAT[4] + (255,)
            elif x in (1, T - 2):
                px[x, y] = PLAT[2] + (255,)
            elif y % 8 == 0:
                px[x, y] = PLAT[1] + (255,)
    for y in range(4, T, 8):                 # luzinhas amarelas
        px[T // 2, y] = PLAT[3] + (255,)
        px[T // 2 - 1, y] = PLAT[3] + (255,)
    return img


def main():
    sorteio = random.Random(32)
    base = Image.open(os.path.join(PASTA, "tiles.png")).convert("RGBA")
    atlas = Image.new("RGBA", (base.width, base.height + T), (0, 0, 0, 0))
    atlas.paste(base, (0, 0))
    atlas.paste(topo_grama(sorteio), (0, 3 * T))
    atlas.paste(topo_grama(sorteio), (T, 3 * T))
    atlas.paste(topo_plataforma(), (2 * T, 3 * T))
    atlas.paste(base.crop((3 * T, 2 * T, 4 * T, 3 * T)), (3 * T, 3 * T))   # tijolo
    atlas.paste(base.crop((1 * T, 1 * T, 2 * T, 2 * T)), (4 * T, 3 * T))   # terra
    destino = os.path.join(PASTA, "tiles_3d.png")
    atlas.save(destino)
    print("salvo:", destino, atlas.size)


if __name__ == "__main__":
    main()
