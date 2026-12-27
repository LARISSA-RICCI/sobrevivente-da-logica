#!/usr/bin/env python3
# ---------------------------------------------------------------------------
# FERRAMENTA: gera a pixel art da fase "Nave dos Arrays" (estilo Atari /
# Space Invaders) e a arte da tela de fase.
#
# Saídas:
#   assets/sprites/nave/nave_lex.png          nave com a Lex no cockpit (2 quadros)
#   assets/sprites/nave/invasor_a.png         invasor pequeno (2 quadros)
#   assets/sprites/nave/invasor_b.png         invasor médio (2 quadros)
#   assets/sprites/nave/invasor_c.png         invasor grande (2 quadros)
#   assets/sprites/nave/ufo_bonus.png         bug bônus (disco)
#   assets/sprites/nave/tiro_nave.png         tiro da Lex
#   assets/sprites/nave/tiro_bug.png          tiro dos bugs
#   assets/sprites/nave/bloco_barreira.png    tijolinho das barreiras { }
#   assets/sprites/nave/botao_atirar.png      botão de toque "Atirar"
#   assets/telas_de_fase/fase_nave_dos_arrays.png
#
# Como rodar (na pasta do projeto; precisa de Pillow e numpy):
#   python3 scripts/ferramentas/gerar_nave.py
# Depois abra o Godot (ou rode "godot --headless --import").
# ---------------------------------------------------------------------------
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PASTA = os.path.join(RAIZ, "assets", "sprites", "nave")
TELA = os.path.join(RAIZ, "assets", "telas_de_fase")
FONTE_TITULO = os.path.join(RAIZ, "assets", "fontes", "PressStart2P-Regular.ttf")
FONTE_CORPO = os.path.join(RAIZ, "assets", "fontes", "PixelOperator.ttf")
FONTE_CORPO_8 = os.path.join(RAIZ, "assets", "fontes", "PixelOperator8.ttf")
FRENTE = os.path.join(RAIZ, "assets", "sprites", "personagem", "frente.png")

CONTORNO = (0x26, 0x16, 0x1F, 255)


def cor(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def nova(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def deslocar(m, dy, dx, vazio=0):
    out = np.full_like(m, vazio)
    h, w = m.shape[:2]
    ys = slice(max(0, dy), min(h, h + dy))
    yo = slice(max(0, -dy), min(h, h - dy))
    xs = slice(max(0, dx), min(w, w + dx))
    xo = slice(max(0, -dx), min(w, w - dx))
    out[ys, xs] = m[yo, xo]
    return out


def contornar(img, cor_contorno=CONTORNO, diagonais=True):
    a = np.array(img)
    m = a[..., 3] > 0
    d = m.copy()
    vizinhos = [(0, 1), (0, -1), (1, 0), (-1, 0)]
    if diagonais:
        vizinhos += [(1, 1), (1, -1), (-1, 1), (-1, -1)]
    for dy, dx in vizinhos:
        d |= deslocar(m, dy, dx, False)
    borda = d & ~m
    a[borda] = cor_contorno
    return Image.fromarray(a)


def px(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((int(x), int(y)), c)


def fill(img, pontos, c):
    for x, y in pontos:
        px(img, x, y, c)


def retangulo(img, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px(img, x, y, c)


def salvar(img, nome):
    os.makedirs(PASTA, exist_ok=True)
    caminho = os.path.join(PASTA, nome)
    img.save(caminho)
    print("  ", os.path.relpath(caminho, RAIZ), img.size)


# Paleta limitada (Atari + cores da Lex)
PRETO = cor("#0A0618")
NAVY = cor("#120B28")
NAVY2 = cor("#1C1040")
ROXO_ESC = cor("#2A1458")
METAL0 = cor("#1B1B2F")
METAL1 = cor("#2B2D48")
METAL2 = cor("#43466A")
METAL3 = cor("#646A94")
METAL4 = cor("#9AA0C8")
METAL5 = cor("#D0D4EE")
CIANO = cor("#3CE8FF")
CIANO2 = cor("#9AFFFF")
AMARELO = cor("#FFC83C")
AMARELO2 = cor("#FFF09A")
VERDE = cor("#3CFF6E")
VERDE2 = cor("#A8FFB4")
MAGENTA = cor("#FF4AA2")
MAGENTA2 = cor("#FFA0D0")
VERMELHO = cor("#D8343A")
VERMELHO2 = cor("#FF6A4A")
LARANJA = cor("#F08038")
# Lex
CABELO0 = cor("#4A2408")
CABELO1 = cor("#8A4010")
CABELO2 = cor("#C86820")
PELE0 = cor("#8A4820")
PELE1 = cor("#C06C38")
PELE2 = cor("#E09058")
FONE0 = cor("#1A4AA8")
FONE1 = cor("#3D6AD0")
FONE2 = cor("#6A9AEE")
BLUSA0 = cor("#5A2870")
BLUSA1 = cor("#7A3C96")
BLUSA2 = cor("#A060B8")
BLUSA3 = cor("#E8C8F0")
BRANCO = cor("#F8F0E8")
# Bugs
BUG0 = cor("#4A0E1C")
BUG1 = cor("#8E1C2C")
BUG2 = cor("#D8343A")
BUG3 = cor("#FF6A4A")
BUG4 = cor("#FFB27A")
OLHO = cor("#FFF2A0")


# ======================== LEX MINI (busto no cockpit) ========================
def lex_mini(w=22, h=24):
    """Busto da Lex bem legível no cockpit: cabelo cacheado, fone azul,
    óculos, sorriso e blusa roxa com </>, no estilo da arte oficial."""
    img = nova(w, h)
    # --- volume do cabelo (cachos em volta) ---
    # camada escura (contorno interno dos cachos)
    for x, y in [
        (7,0),(8,0),(9,0),(10,0),(11,0),(12,0),(13,0),(14,0),
        (5,1),(6,1),(15,1),(16,1),
        (4,2),(17,2),(3,3),(18,3),(3,4),(18,4),
        (2,5),(19,5),(2,6),(19,6),(2,7),(19,7),
        (2,8),(19,8),(3,9),(18,9),(3,10),(18,10),
        (4,11),(17,11),(5,12),(16,12),
        (4,13),(17,13),(3,14),(18,14),
    ]:
        px(img, x, y, CABELO0)
    # meio
    for x, y in [
        (7,1),(8,1),(9,1),(10,1),(11,1),(12,1),(13,1),(14,1),
        (6,2),(7,2),(14,2),(15,2),
        (5,3),(16,3),(4,4),(5,4),(16,4),(17,4),
        (4,5),(17,5),(3,6),(4,6),(17,6),(18,6),
        (3,7),(18,7),(3,8),(18,8),
        (4,9),(17,9),(4,10),(5,10),(16,10),(17,10),
        (5,11),(6,11),(15,11),(16,11),
        (6,12),(15,12),
        (5,13),(16,13),(4,14),(5,14),(16,14),(17,14),
    ]:
        px(img, x, y, CABELO1)
    # luz nos cachos de cima
    for x, y in [
        (8,2),(9,2),(10,2),(11,2),(12,2),(13,2),
        (7,3),(8,3),(13,3),(14,3),
        (6,4),(15,4),
    ]:
        px(img, x, y, CABELO2)
    # --- fone azul (arco + shells laterais) ---
    for x in range(6, 16):
        px(img, x, 4, FONE0)
        px(img, x, 5, FONE1)
    retangulo(img, 3, 6, 5, 12, FONE0)
    retangulo(img, 16, 6, 18, 12, FONE0)
    retangulo(img, 4, 7, 5, 11, FONE1)
    retangulo(img, 16, 7, 17, 11, FONE1)
    px(img, 4, 7, FONE2)
    px(img, 17, 7, FONE2)
    px(img, 5, 6, FONE2)
    px(img, 16, 6, FONE2)
    # --- rosto ---
    retangulo(img, 6, 6, 15, 15, PELE1)
    retangulo(img, 7, 6, 14, 8, PELE2)
    # testa um pouco visível abaixo do arco do fone
    retangulo(img, 8, 6, 13, 7, PELE2)
    # óculos + olhos
    # aros
    retangulo(img, 6, 8, 9, 11, CONTORNO)
    retangulo(img, 12, 8, 15, 11, CONTORNO)
    retangulo(img, 7, 9, 8, 10, BRANCO)
    retangulo(img, 13, 9, 14, 10, BRANCO)
    px(img, 8, 9, CONTORNO)   # pupila
    px(img, 14, 9, CONTORNO)
    # ponte do óculos
    px(img, 10, 9, CONTORNO)
    px(img, 11, 9, CONTORNO)
    # nariz / bochecha
    px(img, 10, 11, PELE0)
    px(img, 11, 11, PELE0)
    # sorriso
    px(img, 8, 13, PELE0)
    px(img, 9, 14, CONTORNO)
    px(img, 10, 14, CONTORNO)
    px(img, 11, 14, CONTORNO)
    px(img, 12, 13, PELE0)
    # --- pescoço + blusa ---
    retangulo(img, 9, 16, 12, 17, PELE1)
    retangulo(img, 5, 18, 16, 23, BLUSA1)
    retangulo(img, 6, 18, 15, 19, BLUSA2)
    # </ >
    px(img, 8, 20, BLUSA3)
    px(img, 7, 21, BLUSA3)
    px(img, 8, 22, BLUSA3)
    px(img, 10, 20, BLUSA0)
    px(img, 10, 22, BLUSA0)
    px(img, 13, 20, BLUSA3)
    px(img, 14, 21, BLUSA3)
    px(img, 13, 22, BLUSA3)
    return img  # o contorno vem na nave / no uso


def _colar_lex_da_arte(destino, dx, dy, tw=16, th=18):
    return  # desligado: o recorte ficava sujo no tamanho do cockpit


# ======================== NAVE (2 quadros: reta / recuo do tiro) ========================
def desenhar_nave(recuo=False):
    w, h = 56, 40
    img = nova(w, h)
    # asas
    for y, x0, x1 in [
        (24, 2, 18), (25, 1, 19), (26, 0, 20), (27, 0, 20),
        (28, 1, 18), (29, 3, 16), (30, 5, 14),
    ]:
        retangulo(img, x0, y, x1, y, METAL2)
    for y, x0, x1 in [
        (24, 37, 53), (25, 36, 54), (26, 35, 55), (27, 35, 55),
        (28, 37, 54), (29, 39, 52), (30, 41, 50),
    ]:
        retangulo(img, x0, y, x1, y, METAL2)
    retangulo(img, 3, 25, 16, 26, METAL3)
    retangulo(img, 39, 25, 52, 26, METAL3)
    retangulo(img, 6, 27, 11, 27, CIANO)
    retangulo(img, 44, 27, 49, 27, CIANO)
    # corpo central (maior, para a janela mostrar a Lex)
    retangulo(img, 16, 12, 39, 33, METAL2)
    retangulo(img, 17, 11, 38, 11, METAL3)
    retangulo(img, 18, 10, 37, 10, METAL3)
    retangulo(img, 20, 32, 35, 34, METAL1)
    retangulo(img, 18, 13, 37, 31, METAL3)
    # canhão / nariz
    nariz_y = 3 if not recuo else 5
    retangulo(img, 26, nariz_y, 29, 12, METAL4)
    retangulo(img, 27, nariz_y - 2, 28, nariz_y - 1, CIANO2 if not recuo else AMARELO)
    retangulo(img, 27, nariz_y, 28, 10, CIANO)
    # cockpit (janela maior)
    retangulo(img, 18, 13, 37, 31, CIANO)
    retangulo(img, 19, 14, 36, 30, cor("#102048"))
    busto = lex_mini(22, 24)
    # recorta o busto na janela
    cockpit = nova(w, h)
    cockpit.alpha_composite(busto, (17, 13))
    mascara = nova(w, h)
    retangulo(mascara, 19, 14, 36, 30, (255, 255, 255, 255))
    ca = np.array(cockpit)
    ma = np.array(mascara)
    ca[..., 3] = np.minimum(ca[..., 3], ma[..., 3])
    img.alpha_composite(Image.fromarray(ca))
    # reflexo leve à esquerda (não tapa o rosto)
    for y in range(14, 22):
        px(img, 19, y, cor("#8AE0FF", 70))
    # borda da janela
    for x in range(18, 38):
        px(img, x, 13, METAL5)
        px(img, x, 31, METAL1)
    for y in range(13, 32):
        px(img, 18, y, METAL4)
        px(img, 37, y, METAL1)
    # motores
    chama = AMARELO2 if not recuo else VERMELHO2
    chama2 = AMARELO if not recuo else LARANJA
    retangulo(img, 22, 35, 25, 36, chama2)
    retangulo(img, 30, 35, 33, 36, chama2)
    px(img, 23, 37, chama)
    px(img, 24, 37, chama)
    px(img, 31, 37, chama)
    px(img, 32, 37, chama)
    return contornar(img)


def folha_nave():
    a = desenhar_nave(False)
    b = desenhar_nave(True)
    folha = nova(a.width * 2, a.height)
    folha.paste(a, (0, 0))
    folha.paste(b, (a.width, 0))
    return folha


# ======================== INVASORES (2 quadros cada) ========================
def _quadros(fn, w, h):
    a = contornar(fn(w, h, 0))
    b = contornar(fn(w, h, 1))
    folha = nova(w * 2, h)
    folha.paste(a, (0, 0))
    folha.paste(b, (w, 0))
    return folha


def invasor_a(w, h, quadro):
    """Pequeno, tipo 'lula' — linha de cima, mais pontos."""
    img = nova(w, h)
    # corpo
    retangulo(img, 4, 4, 11, 10, VERDE)
    retangulo(img, 5, 3, 10, 3, VERDE2)
    retangulo(img, 3, 6, 12, 9, VERDE)
    # olhos
    px(img, 6, 6, CONTORNO)
    px(img, 9, 6, CONTORNO)
    px(img, 6, 7, OLHO)
    px(img, 9, 7, OLHO)
    # antenas
    px(img, 5, 2, VERDE2)
    px(img, 4, 1, VERDE)
    px(img, 10, 2, VERDE2)
    px(img, 11, 1, VERDE)
    # patas (alternam)
    if quadro == 0:
        for x in (3, 5, 8, 10):
            px(img, x, 11, VERDE)
            px(img, x - 1 if x < 8 else x + 1, 12, VERDE2)
    else:
        for x in (4, 6, 9, 11):
            px(img, x, 11, VERDE)
            px(img, x + 1 if x < 9 else x - 1, 12, VERDE2)
    return img


def invasor_b(w, h, quadro):
    """Médio, tipo caranguejo / bug clássico."""
    img = nova(w, h)
    retangulo(img, 3, 5, 16, 11, CIANO)
    retangulo(img, 5, 3, 14, 5, CIANO2)
    retangulo(img, 2, 7, 17, 10, CIANO)
    # olhos
    retangulo(img, 6, 6, 8, 8, OLHO)
    retangulo(img, 11, 6, 13, 8, OLHO)
    px(img, 7, 7, CONTORNO)
    px(img, 12, 7, CONTORNO)
    # garras / asas
    if quadro == 0:
        retangulo(img, 0, 6, 2, 8, CIANO2)
        retangulo(img, 17, 6, 19, 8, CIANO2)
        px(img, 0, 5, CIANO)
        px(img, 19, 5, CIANO)
        for x in (4, 7, 12, 15):
            px(img, x, 12, CIANO)
            px(img, x, 13, CIANO2)
    else:
        retangulo(img, 0, 8, 2, 10, CIANO2)
        retangulo(img, 17, 8, 19, 10, CIANO2)
        px(img, 0, 11, CIANO)
        px(img, 19, 11, CIANO)
        for x in (5, 8, 11, 14):
            px(img, x, 12, CIANO)
            px(img, x + 1, 13, CIANO2)
    return img


def invasor_c(w, h, quadro):
    """Grande, no visual do Bug da Vila (vermelho)."""
    img = nova(w, h)
    retangulo(img, 4, 5, 19, 13, BUG2)
    retangulo(img, 6, 3, 17, 6, BUG3)
    retangulo(img, 8, 2, 15, 3, BUG4)
    retangulo(img, 3, 8, 20, 12, BUG2)
    # olhos grandes
    retangulo(img, 7, 6, 10, 9, OLHO)
    retangulo(img, 13, 6, 16, 9, OLHO)
    retangulo(img, 8, 7, 9, 8, CONTORNO)
    retangulo(img, 14, 7, 15, 8, CONTORNO)
    # antenas
    px(img, 7, 1, BUG3)
    px(img, 16, 1, BUG3)
    px(img, 6, 0, BUG4)
    px(img, 17, 0, BUG4)
    # patinhas
    if quadro == 0:
        for x in (4, 8, 12, 16, 19):
            retangulo(img, x, 14, x + 1, 15, BUG1)
            px(img, x - 1, 16, BUG0)
    else:
        for x in (5, 9, 13, 17, 18):
            retangulo(img, x, 14, x + 1, 15, BUG1)
            px(img, x + 1, 16, BUG0)
    return img


def ufo_bonus():
    w, h = 28, 14
    img = nova(w, h)
    # disco
    retangulo(img, 6, 4, 21, 6, MAGENTA2)
    retangulo(img, 3, 6, 24, 8, MAGENTA)
    retangulo(img, 1, 8, 26, 10, METAL3)
    retangulo(img, 4, 10, 23, 11, METAL2)
    # cúpula com carinha de bug
    retangulo(img, 10, 1, 17, 5, CIANO2)
    retangulo(img, 11, 2, 16, 5, cor("#143060"))
    px(img, 12, 3, OLHO)
    px(img, 15, 3, OLHO)
    px(img, 12, 3, CONTORNO)
    px(img, 15, 3, CONTORNO)
    # luzes
    for x, c in ((4, AMARELO), (9, CIANO), (14, AMARELO), (19, CIANO), (23, AMARELO)):
        px(img, x, 9, c)
    return contornar(img)


def tiro_nave():
    img = nova(5, 12)
    retangulo(img, 2, 0, 2, 11, CIANO2)
    retangulo(img, 1, 2, 3, 9, CIANO)
    retangulo(img, 2, 0, 2, 2, AMARELO2)
    return img


def tiro_bug():
    img = nova(6, 10)
    # zigue-zague clássico, compacto
    px(img, 2, 0, MAGENTA2)
    px(img, 3, 1, MAGENTA)
    px(img, 1, 2, MAGENTA2)
    px(img, 2, 3, MAGENTA)
    px(img, 3, 4, MAGENTA2)
    px(img, 1, 5, MAGENTA)
    px(img, 2, 6, MAGENTA2)
    px(img, 3, 7, MAGENTA)
    px(img, 2, 8, MAGENTA2)
    px(img, 3, 9, VERMELHO2)
    return img


def bloco_barreira():
    """Tijolinho 8x8 com um pedacinho de '{ }'."""
    img = nova(8, 8)
    retangulo(img, 0, 0, 7, 7, cor("#3A6A2A"))
    retangulo(img, 1, 1, 6, 6, cor("#6CC644"))
    retangulo(img, 1, 1, 6, 2, cor("#B4E65A"))
    # mini chave
    px(img, 2, 3, cor("#173F2C"))
    px(img, 2, 4, cor("#173F2C"))
    px(img, 3, 3, cor("#173F2C"))
    px(img, 3, 5, cor("#173F2C"))
    px(img, 5, 3, cor("#173F2C"))
    px(img, 5, 4, cor("#173F2C"))
    px(img, 4, 3, cor("#173F2C"))
    px(img, 4, 5, cor("#173F2C"))
    return contornar(img, diagonais=False)


def botao_atirar():
    """Botão 64x64 no mesmo estilo dos outros (Chutar / Pular)."""
    img = nova(64, 64)
    # fundo circular / octógono pixel
    cx, cy, r = 32, 32, 28
    yy, xx = np.mgrid[0:64, 0:64]
    d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    a = np.array(img)
    corpo = d <= r
    borda = (d <= r) & (d > r - 3)
    a[corpo] = (0x5A, 0x28, 0x70, 255)
    a[(d <= r - 3)] = (0x7A, 0x3C, 0x96, 255)
    a[(d <= r - 8) & (yy < 30)] = (0xA0, 0x60, 0xB8, 255)
    a[borda] = CONTORNO
    img = Image.fromarray(a)
    draw = ImageDraw.Draw(img)
    # ícone: navezinha + raio
    # raio
    retangulo(img, 30, 10, 33, 26, CIANO2)
    retangulo(img, 31, 8, 32, 12, AMARELO2)
    # nave ícone
    retangulo(img, 24, 28, 39, 40, METAL4)
    retangulo(img, 20, 34, 43, 40, METAL3)
    retangulo(img, 28, 30, 35, 36, CIANO)
    # texto ATIRAR (fonte 8)
    try:
        fonte = ImageFont.truetype(FONTE_CORPO_8, 8)
    except OSError:
        fonte = ImageFont.load_default()
    texto = "ATIRAR"
    # centraliza
    bbox = draw.textbbox((0, 0), texto, font=fonte)
    tw = bbox[2] - bbox[0]
    draw.text(((64 - tw) // 2, 46), texto, font=fonte, fill=BRANCO, stroke_width=1, stroke_fill=CONTORNO)
    return img


# ======================== TELA DE FASE ========================
def estrela_fundo(w, h, semente=11):
    rng = random.Random(semente)
    img = Image.new("RGBA", (w, h), PRETO)
    draw = ImageDraw.Draw(img)
    # degradê vertical bem sutil (faixas, sem suavizar)
    a = np.array(img)
    for y in range(h):
        t = y / max(h - 1, 1)
        if t < 0.5:
            c = NAVY
        elif t < 0.8:
            c = NAVY2
        else:
            c = ROXO_ESC
        a[y, :, :] = c
    img = Image.fromarray(a)
    draw = ImageDraw.Draw(img)
    for _ in range(220):
        x = rng.randrange(w)
        y = rng.randrange(h)
        brilho = rng.choice([BRANCO, AMARELO2, CIANO2, METAL4, cor("#FFFFFF", 180)])
        img.putpixel((x, y), brilho)
        if rng.random() < 0.12:
            # estrelinha de 4 pontas
            if x > 0:
                img.putpixel((x - 1, y), cor("#FFFFFF", 80))
            if x < w - 1:
                img.putpixel((x + 1, y), cor("#FFFFFF", 80))
            if y > 0:
                img.putpixel((x, y - 1), cor("#FFFFFF", 80))
            if y < h - 1:
                img.putpixel((x, y + 1), cor("#FFFFFF", 80))
    return img


def fonte(path, tam):
    try:
        return ImageFont.truetype(path, tam)
    except OSError:
        return ImageFont.load_default()


def texto_pixel(img, xy, s, font, fill, sombra=True):
    draw = ImageDraw.Draw(img)
    x, y = xy
    if sombra:
        draw.text((x + 1, y + 1), s, font=font, fill=CONTORNO)
    draw.text((x, y), s, font=font, fill=fill)


def tela_de_fase(nave, inv_a, inv_b, inv_c, ufo, tiro_n, tiro_b, bloco):
    w, h = 640, 360
    img = estrela_fundo(w, h)
    # planeta / lua no canto
    cx, cy, r = 560, 70, 36
    yy, xx = np.mgrid[0:h, 0:w]
    a = np.array(img)
    d2 = (xx - cx) ** 2 + (yy - cy) ** 2
    a[d2 <= r * r] = (0x4A, 0x2A, 0x70, 255)
    a[d2 <= (r - 6) ** 2] = (0x7A, 0x4A, 0xA0, 255)
    # sombra do planeta
    a[(d2 <= (r - 2) ** 2) & (xx > cx + 6)] = (0x2A, 0x14, 0x48, 255)
    img = Image.fromarray(a)

    def colar(sprite, x, y, quadro=0, qw=None, escala=3):
        if qw is None:
            qw = sprite.width
        rec = sprite.crop((quadro * qw, 0, quadro * qw + qw, sprite.height))
        rec = rec.resize((rec.width * escala, rec.height * escala), Image.Resampling.NEAREST)
        img.alpha_composite(rec, (int(x), int(y)))
        return rec.size

    # grade de invasores 8x5 (ilustração) com rótulos
    f8 = fonte(FONTE_CORPO_8, 8)
    ox, oy = 120, 70
    esp_x, esp_y = 52, 36
    tipos = [inv_a, inv_a, inv_b, inv_b, inv_c]
    qws = [inv_a.width // 2, inv_a.width // 2, inv_b.width // 2, inv_b.width // 2, inv_c.width // 2]
    for linha in range(5):
        for col in range(8):
            spr = tipos[linha]
            qw = qws[linha]
            quadro = (linha + col) % 2
            sw, sh = colar(spr, ox + col * esp_x, oy + linha * esp_y, quadro, qw, escala=2)
            rotulo = f"[{linha}][{col}]"
            tx = ox + col * esp_x + max(0, (sw - 32) // 2)
            ty = oy + linha * esp_y + sh - 2
            texto_pixel(img, (tx, ty), rotulo, f8, AMARELO, sombra=True)

    # UFO no topo
    colar(ufo, 40, 28, 0, ufo.width, escala=3)
    texto_pixel(img, (40, 16), "BUG BONUS", f8, MAGENTA2)

    # barreiras { }
    for i, bx in enumerate((150, 280, 410)):
        for cy_ in range(4):
            for cx_ in range(8):
                # formato de arco { }
                if cy_ == 0 and cx_ in (0, 7):
                    continue
                if cy_ == 3 and 2 <= cx_ <= 5:
                    continue
                colar(bloco, bx + cx_ * 16, 260 + cy_ * 16, escala=2)

    # tiros
    colar(tiro_n, 318, 200, escala=3)
    colar(tiro_b, 200, 230, escala=3)
    colar(tiro_b, 455, 210, escala=3)

    # nave da Lex
    colar(nave, 280, 292, 0, nave.width // 2, escala=2)

    # faixinha de "código" no rodapé esquerdo
    texto_pixel(img, (16, 338), "bugs[linha][coluna]", f8, CIANO2)
    return img.convert("RGB")


def main():
    os.makedirs(PASTA, exist_ok=True)
    os.makedirs(TELA, exist_ok=True)
    nave = folha_nave()
    inv_a = _quadros(invasor_a, 16, 14)
    inv_b = _quadros(invasor_b, 20, 16)
    inv_c = _quadros(invasor_c, 24, 18)
    ufo = ufo_bonus()
    tn = tiro_nave()
    tb = tiro_bug()
    bloco = bloco_barreira()
    botao = botao_atirar()
    salvar(nave, "nave_lex.png")
    salvar(inv_a, "invasor_a.png")
    salvar(inv_b, "invasor_b.png")
    salvar(inv_c, "invasor_c.png")
    salvar(ufo, "ufo_bonus.png")
    salvar(tn, "tiro_nave.png")
    salvar(tb, "tiro_bug.png")
    salvar(bloco, "bloco_barreira.png")
    salvar(botao, "botao_atirar.png")
    tela = tela_de_fase(nave, inv_a, inv_b, inv_c, ufo, tn, tb, bloco)
    caminho = os.path.join(TELA, "fase_nave_dos_arrays.png")
    tela.save(caminho)
    print("  ", os.path.relpath(caminho, RAIZ), tela.size)
    # também um recorte da nave (quadro 0) em tamanho maior, pra conferir a Lex
    preview = nave.crop((0, 0, nave.width // 2, nave.height))
    preview = preview.resize((preview.width * 8, preview.height * 8), Image.Resampling.NEAREST)
    preview.save("/tmp/nave_lex_preview.png")
    print("  preview /tmp/nave_lex_preview.png")


if __name__ == "__main__":
    main()
