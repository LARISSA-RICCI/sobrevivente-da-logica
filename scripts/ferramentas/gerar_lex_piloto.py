#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Gera o sprite da Lex SENTADA no cockpit, vista de costas.

Reaproveita a cabeça, o cabelo, o fone e a paleta de
assets/sprites/personagem/costas.png (mesma densidade de pixel).
Os braços são redesenhados para a frente, no manche; o recorte
termina no tronco (as pernas não aparecem — o encosto do assento
3D cobre o restante).

Saída: assets/sprites/nave/lex_piloto.png

Uso:
  python3 scripts/ferramentas/gerar_lex_piloto.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parents[2]
COSTAS = RAIZ / "assets" / "sprites" / "personagem" / "costas.png"
SAIDA = RAIZ / "assets" / "sprites" / "nave" / "lex_piloto.png"

# Paleta extraída da arte oficial (costas.png)
CONTORNO = (15, 15, 13, 255)
PELE = (188, 83, 5, 255)
PELE_S = (210, 110, 30, 255)      # luz
PELE_O = (150, 62, 4, 255)        # sombra
BLUSA = (129, 63, 150, 255)
BLUSA_S = (150, 80, 170, 255)
BLUSA_O = (96, 42, 115, 255)


def pega(im: Image.Image, x: int, y: int):
    if 0 <= x < im.width and 0 <= y < im.height:
        return im.getpixel((x, y))
    return (0, 0, 0, 0)


def poe(im: Image.Image, x: int, y: int, c):
    if 0 <= x < im.width and 0 <= y < im.height and c[3] > 0:
        im.putpixel((x, y), c)


def eh_pele(c) -> bool:
    r, g, b, a = c
    return a > 200 and r > 150 and 50 < g < 140 and b < 90


def eh_blusa(c) -> bool:
    r, g, b, a = c
    return a > 200 and r > 80 and b > r * 0.8 and r > g + 15 and b > 80


def eh_opaco(c) -> bool:
    return c[3] > 200


def misturar(a, b, t: float):
    return tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3)) + (255,)


def disco(im, cx, cy, rx, ry, cor, cor_luz=None, cor_sombra=None):
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            nx = (x - cx) / max(rx, 0.001)
            ny = (y - cy) / max(ry, 0.001)
            r2 = nx * nx + ny * ny
            if r2 <= 1.0:
                c = cor
                if cor_luz and nx + ny < -0.25:
                    c = cor_luz
                elif cor_sombra and nx + ny > 0.45:
                    c = cor_sombra
                poe(im, x, y, c)


def anel_contorno(im, cx, cy, rx, ry, cor=CONTORNO):
    for y in range(int(cy - ry) - 2, int(cy + ry) + 3):
        for x in range(int(cx - rx) - 2, int(cx + rx) + 3):
            nx = (x - cx) / max(rx, 0.001)
            ny = (y - cy) / max(ry, 0.001)
            r2 = nx * nx + ny * ny
            if 0.72 <= r2 <= 1.18:
                # só desenha se estiver na borda externa (vizinho vazio ou já nosso)
                poe(im, x, y, cor)


def gerar() -> Image.Image:
    src = Image.open(COSTAS).convert("RGBA")
    # Recorte: só o que interessa para uma piloto sentada.
    # Cabeça+cabelo até ~y 96, ombros e tronco até ~y 128 (antes das calças).
    W, H = 108, 128
    dst = Image.new("RGBA", (W, H), (0, 0, 0, 0))

    # 1) Copia cabeça, cabelo, fone e o começo da blusa (sem os braços pendurados).
    #    y_src 0..118 cabe em 0..118 do destino.
    for y in range(0, 118):
        for x in range(0, 108):
            c = pega(src, x, y)
            if not eh_opaco(c):
                continue
            # remove os braços que caem ao longo do corpo (pele nas laterais, y>=108)
            if y >= 108 and eh_pele(c):
                continue
            # na altura das mangas (y 100-118), a pele do braço pendurado também some
            if y >= 100 and eh_pele(c) and (x <= 32 or x >= 75):
                continue
            poe(dst, x, y, c)

    # 2) Completa a blusa no centro (vai até o assento) e apaga restos
    #    laterais dos braços antigos.
    for y in range(110, 124):
        for x in range(34, 74):
            c = pega(src, x, min(y, 126))
            if eh_blusa(c) or (eh_opaco(c) and not eh_pele(c) and x >= 36 and x <= 71):
                # se o destino está vazio, preenche com a blusa original
                if not eh_opaco(pega(dst, x, y)):
                    poe(dst, x, y, c if eh_blusa(c) else BLUSA)
    for y in range(114, 128):
        for x in range(0, 108):
            if x < 30 or x > 77:
                poe(dst, x, y, (0, 0, 0, 0))
    # barra arredondada da blusa (entra no assento)
    for y in range(120, 126):
        margem = 34 + (y - 120) * 3
        for x in range(0, 108):
            if x < margem or x > 107 - margem:
                if eh_blusa(pega(dst, x, y)):
                    poe(dst, x, y, (0, 0, 0, 0))

    # 3) Braços para a FRENTE, no manche: a partir dos ombros, vão para
    #    baixo-dentro e se encontram no centro-baixo (foreshortening).
    # Ombros / mangas originais ficam por volta de y=100-110, x≈22-36 e 72-86.
    # Braço esquerdo (nossa esquerda = esquerda dela, x menor)
    _braco(dst, lado="esq")
    _braco(dst, lado="dir")

    # 4) Contorno dos braços novos (onde encostam no vazio)
    _contornar(dst)
    # 5) Remove ganchinhos laterais que sobraram dos braços antigos
    for y in range(108, 128):
        for x in range(0, 26):
            poe(dst, x, y, (0, 0, 0, 0))
        for x in range(82, 108):
            poe(dst, x, y, (0, 0, 0, 0))
    return dst


def _braco(im: Image.Image, lado: str):
    """Desenha um braço foreshortened, da manga até a mão no manche."""
    if lado == "esq":
        # manga (continua a blusa original)
        ombro = (28, 106)
        cotovelo = (38, 116)   # um pouco para dentro e para baixo
        mao = (49, 122)        # centro-baixo, no manche
        sinal = 1
    else:
        ombro = (79, 106)
        cotovelo = (69, 116)
        mao = (58, 122)
        sinal = -1

    # manga curta, um capuz de blusa saindo do ombro rumo ao cotovelo
    for t in range(0, 8):
        cx = ombro[0] + (cotovelo[0] - ombro[0]) * t / 14
        cy = ombro[1] + (cotovelo[1] - ombro[1]) * t / 14
        rx, ry = 7 - t * 0.25, 6 - t * 0.15
        disco(im, cx, cy, rx, ry, BLUSA, BLUSA_S, BLUSA_O)

    # braço (pele) — curto, porque vai para a frente
    for t in range(4, 16):
        u = (t - 4) / 12
        cx = ombro[0] + (cotovelo[0] - ombro[0]) * (0.3 + 0.7 * u)
        cy = ombro[1] + (cotovelo[1] - ombro[1]) * (0.3 + 0.7 * u)
        rx = 6.2 - u * 1.2
        ry = 5.5 - u * 0.8
        disco(im, cx, cy, rx, ry, PELE, PELE_S, PELE_O)

    # antebraço ainda mais curto (foreshortening forte) até a mão
    for t in range(0, 10):
        u = t / 9
        cx = cotovelo[0] + (mao[0] - cotovelo[0]) * u
        cy = cotovelo[1] + (mao[1] - cotovelo[1]) * u
        rx = 5.0 - u * 0.8
        ry = 4.2 - u * 0.5
        disco(im, cx, cy, rx, ry, PELE, PELE_S, PELE_O)

    # mão (punho visto de trás, pequeno, no manche)
    disco(im, mao[0], mao[1], 5.0, 4.0, PELE, PELE_S, PELE_O)
    # dedos levemente indicados
    disco(im, mao[0] + sinal * 1, mao[1] + 2, 3.2, 2.2, PELE_O)


def _contornar(im: Image.Image):
    w, h = im.size
    orig = im.copy()
    for y in range(h):
        for x in range(w):
            c = pega(orig, x, y)
            if not eh_opaco(c):
                continue
            # só reforça o contorno nos braços novos (y>=100) para não sujar o cabelo oficial
            if y < 100:
                continue
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                xx, yy = x + dx, y + dy
                n = pega(orig, xx, yy)
                if not eh_opaco(n):
                    poe(im, xx, yy, CONTORNO)


def main():
    SAIDA.parent.mkdir(parents=True, exist_ok=True)
    img = gerar()
    img.save(SAIDA)
    preview = img.resize((img.width * 4, img.height * 4), Image.Resampling.NEAREST)
    preview_path = Path("/tmp/lex_piloto_4x.png")
    preview.save(preview_path)
    print(f"escreveu {SAIDA} ({img.size[0]}x{img.size[1]})")
    print(f"preview {preview_path}")


if __name__ == "__main__":
    main()
