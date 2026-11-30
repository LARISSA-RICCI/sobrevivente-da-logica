#!/usr/bin/env python3
# ---------------------------------------------------------------------------
# Gera a pixel art dos PERGAMINHOS coletáveis da Vila das Variáveis
# (sprite do mundo, brilho, ícone da HUD, seta e faísca).
#
#   python3 scripts/ferramentas/gerar_pergaminhos.py
# ---------------------------------------------------------------------------
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from gerar_pixel_art import (  # noqa: E402
    BEGE, CONTORNO, MADEIRA, colar, com_sombra, contornar, cor, nova,
    retangulo, salvar, texto_pixel,
)

ITENS = ("assets", "sprites", "itens")
UI = ("assets", "sprites", "ui")
CENARIO = ("assets", "sprites", "cenario")

TIPOS = {
    "int":     {"nome": "INT",     "selo": cor("#d8403a"), "selo_claro": cor("#ff8a4a"), "fita": cor("#a8282a")},
    "float":   {"nome": "FLOAT",   "selo": cor("#2e8ad8"), "selo_claro": cor("#7ad7f0"), "fita": cor("#1e5aa8")},
    "string":  {"nome": "STRING",  "selo": cor("#3ea84a"), "selo_claro": cor("#8ce06a"), "fita": cor("#227a36")},
    "boolean": {"nome": "BOOL",    "selo": cor("#f08a24"), "selo_claro": cor("#ffd166"), "fita": cor("#b85a10")},
    "constante": {"nome": "CONST", "selo": cor("#8a4ec8"), "selo_claro": cor("#c77dff"), "fita": cor("#5a2a8a")},
}

PERGAMINHO = [
    cor("#6e4a28"), cor("#a07a48"), cor("#d4b07a"), cor("#f0dcac"), cor("#fff6d8"),
]


def pergaminho_mundo(tipo, w=52, h=52):
    """Pergaminho aberto, visto de frente, com selo colorido e o nome do tipo."""
    info = TIPOS[tipo]
    img = nova(w, h)
    # rolinhos de cima e de baixo
    for y, tomos in ((1, (2, 3, 4, 3, 2)), (h - 7, (2, 3, 4, 3, 2))):
        for i, t in enumerate(tomos):
            retangulo_img(img, 4, y + i, w - 5, y + i, PERGAMINHO[t])
        retangulo_img(img, 2, y + 1, 4, y + 3, PERGAMINHO[1])
        retangulo_img(img, w - 5, y + 1, w - 3, y + 3, PERGAMINHO[1])
        retangulo_img(img, 1, y + 2, 2, y + 3, PERGAMINHO[2])
        retangulo_img(img, w - 2, y + 2, w - 1, y + 3, PERGAMINHO[2])
    # folha do meio
    for y in range(7, h - 7):
        onda = 1 if (y // 3) % 2 == 0 else 0
        x0, x1 = 5 + onda, w - 6 - onda
        tom = 3 if 9 <= y <= h - 11 else 2
        retangulo_img(img, x0, y, x1, y, PERGAMINHO[tom])
        retangulo_img(img, x0, y, x0, y, PERGAMINHO[4])
        retangulo_img(img, x1, y, x1, y, PERGAMINHO[1])
    # linhas de "texto" decorativas (abaixo do selo, acima do nome)
    for i, y in enumerate((22, 25)):
        x1 = w - 14 - (i % 2) * 3
        retangulo_img(img, 12, y, x1, y, PERGAMINHO[1])
    # fita
    fx = w // 2
    for y in range(h - 8, h - 1):
        retangulo_img(img, fx - 2, y, fx + 2, y, info["fita"])
    # selo (círculo)
    cx, cy, r = w // 2, 14, 6
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            dx, dy = x - cx, y - cy
            if 0 <= x < w and 0 <= y < h and dx * dx + dy * dy <= r * r:
                claro = dx + dy < -1
                img.putpixel((x, y), (*(info["selo_claro"] if claro else info["selo"]), 255))
    # nome do tipo: Pixel Operator 8 (cabe inteiro, pixels nítidos)
    t = com_sombra(texto_pixel(info["nome"], 8, CONTORNO, estilo="corpo"), PERGAMINHO[4])
    x = max(2, (w - t.width) // 2)
    y = 30
    img.alpha_composite(t, (x, y))
    return contornar(img)


def retangulo_img(img, x0, y0, x1, y1, c):
    d = ImageDraw_safe()
    # use putpixel loop for 1-pixel rows to stay in bounds
    w, h = img.size
    xa, xb = sorted((int(x0), int(x1)))
    ya, yb = sorted((int(y0), int(y1)))
    for y in range(ya, yb + 1):
        for x in range(xa, xb + 1):
            if 0 <= x < w and 0 <= y < h:
                img.putpixel((x, y), (*c, 255) if len(c) == 3 else c)


def ImageDraw_safe():
    return None


def brilho(w=28, h=28):
    """Halo dourado macio (fica atrás do pergaminho, com blend additivo)."""
    img = nova(w, h)
    cx, cy = (w - 1) / 2.0, (h - 1) / 2.0
    for y in range(h):
        for x in range(w):
            dx = (x - cx) / (w * 0.48)
            dy = (y - cy) / (h * 0.48)
            d = (dx * dx + dy * dy) ** 0.5
            if d >= 1:
                continue
            a = int((1.0 - d) ** 1.35 * 180)
            img.putpixel((x, y), (255, 220, 120, a))
    return img


def faisca(w=8, h=8):
    """Estrelinha de 4 pontas (faísca da pista do pergaminho escondido)."""
    img = nova(w, h)
    c = (255, 236, 140, 255)
    b = (255, 180, 60, 255)
    cx, cy = w // 2, h // 2
    for i in range(w):
        img.putpixel((i, cy), c if i in (cx - 1, cx, cx + 1) else b)
        img.putpixel((cx, i), c if i in (cy - 1, cy, cy + 1) else b)
    img.putpixel((cx, cy), (255, 255, 230, 255))
    return img


def icone_hud(w=18, h=22):
    """Ícone pequeno do pergaminho, para a HUD."""
    img = nova(w, h)
    for y in range(2, 4):
        retangulo_img(img, 2, y, w - 3, y, PERGAMINHO[4 if y == 2 else 3])
    for y in range(4, h - 4):
        retangulo_img(img, 3, y, w - 4, y, PERGAMINHO[3])
        retangulo_img(img, 3, y, 3, y, PERGAMINHO[4])
        retangulo_img(img, w - 4, y, w - 4, y, PERGAMINHO[1])
    for y in range(h - 4, h - 2):
        retangulo_img(img, 2, y, w - 3, y, PERGAMINHO[3])
    # selo vermelho (identifica "pergaminho" de longe)
    retangulo_img(img, 7, 6, 11, 10, cor("#d8403a"))
    retangulo_img(img, 8, 7, 10, 8, cor("#ff8a4a"))
    return contornar(img)


def seta(w=16, h=16):
    """Setinha dourada apontando para CIMA (a HUD gira conforme o alvo)."""
    img = nova(w, h)
    # triângulo
    pontos = [
        (8, 1), (14, 9), (10, 9), (10, 14), (6, 14), (6, 9), (2, 9),
    ]
    # rasterização simples por scanline do polígono
    from PIL import ImageDraw
    d = ImageDraw.Draw(img)
    d.polygon(pontos, fill=(*cor("#ffd45a"), 255))
    # luz à esquerda
    d.line([(8, 2), (3, 9)], fill=(*cor("#fff2a0"), 255))
    return contornar(img)


def placa_dica(linhas, w=140, h=70):
    """Plaquinha de madeira com 1 ou 2 linhas de dica (Pixel Operator 8)."""
    from PIL import ImageDraw
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    # poste
    retangulo(d, w // 2 - 3, 28, w // 2 + 2, h - 2, MADEIRA[2])
    retangulo(d, w // 2 - 3, 28, w // 2 - 2, h - 2, MADEIRA[4])
    # placa
    retangulo(d, 4, 2, w - 5, 36, MADEIRA[3])
    retangulo(d, 4, 2, w - 5, 3, MADEIRA[4])
    retangulo(d, 4, 35, w - 5, 36, MADEIRA[1])
    # preguinhos
    retangulo(d, 8, 5, 10, 7, MADEIRA[0])
    retangulo(d, w - 11, 5, w - 9, 7, MADEIRA[0])
    y = 6 if len(linhas) == 1 else 4
    for linha in linhas:
        t = com_sombra(texto_pixel(linha, 8, cor("#fff2c8"), estilo="corpo"), MADEIRA[0])
        x = max(6, (w - t.width) // 2)
        img.alpha_composite(t, (x, y))
        y += 14
    return contornar(img)


def main():
    print("Gerando pixel art dos pergaminhos...")
    for tipo in TIPOS:
        salvar(pergaminho_mundo(tipo), *ITENS, "pergaminho_mundo_%s.png" % tipo)
    salvar(brilho(), *ITENS, "brilho_pergaminho.png")
    salvar(faisca(), *ITENS, "faisca_pergaminho.png")
    salvar(icone_hud(), *ITENS, "icone_pergaminho.png")
    salvar(seta(), *UI, "seta_pergaminho.png")
    salvar(placa_dica(["Variável guarda", "um valor"]), *CENARIO, "placa_dica_variavel.png")
    salvar(placa_dica(["Explore a vila!"]), *CENARIO, "placa_dica_explore.png")
    salvar(placa_dica(["INT  FLOAT", "STRING  BOOL"]), *CENARIO, "placa_dica_tipos.png")
    print("Pronto!")


if __name__ == "__main__":
    main()
