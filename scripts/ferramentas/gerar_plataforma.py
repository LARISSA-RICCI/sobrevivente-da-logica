#!/usr/bin/env python3
# ---------------------------------------------------------------------------
# FERRAMENTA: gera a pixel art das FASES DE PLATAFORMA 2D (visão de lado),
# como a "Trilha até o Lago".
#
# Usa as mesmas cores e ajudantes do gerar_pixel_art.py (contorno escuro,
# luz de cima/esquerda, paleta quente). Tudo é desenho PRÓPRIO: nada copiado
# de outros jogos.
#
# Escala: a fase 2D usa tiles de 32x32 e a câmera com zoom 2 (cada pixel da
# arte vira 2x2 na tela). A personagem é a arte da Larissa reduzida 3 vezes
# (fica com ~72 px de altura) com um contorno novo para continuar nítida.
#
# Saídas (assets/sprites/plataforma/):
#   tiles.png          grama, terra, plataformas e tijolos (32x32 cada)
#   jogadora.png       8 quadros: parada, andando (4), pulo, queda, de frente
#   joaninha.png       3 quadros: andando (2) e amassada
#   bloco_codigo.png   2 quadros: bloco { } e bloco já usado
#   chave.png, checkpoint.png (2 quadros), portal.png, botoes de toque
#   decoração: arbustos, flores, tufos, pedras, placa "Lago"
#   parallax: ceu.png, montanhas.png, colinas.png, arvores.png, nuvens.png
#
# Como rodar:  python3 scripts/ferramentas/gerar_plataforma.py
# ---------------------------------------------------------------------------
import collections
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gerar_pixel_art import (BAYER, CONTORNO, FOLHA, FOLHA_CLARA, MADEIRA, OUTONO, PEDRA,  # noqa: E402
                             PINHEIRO, RAIZ, ROSA, arbusto, arvore_redonda, bayer, contornar,
                             cor, faixa_colinas, flores, nova, pedra, pinheiro, placa_codigo,
                             rampa, rampa_de, retangulo, salvar, texto_pixel, tufo)

T = 32                                    # tamanho do tile
P = ("assets", "sprites", "plataforma")
TERRA = rampa("#3e2118", "#6a3a22", "#93582f", "#b8773f", "#d89a58")
GRAMA = rampa("#1d5a2c", "#2f8a36", "#4cb340", "#7ed650", "#c2f070")
CIRCUITO = rampa("#123a4a", "#1d6a78", "#2aa1a8", "#5ed6c8", "#b0f4e4")
TIJOLO = rampa("#5a1e2a", "#93323a", "#cf5440", "#f08850", "#ffc08a")
ROXO = rampa("#2a1450", "#4b2a8a", "#7446c8", "#a47af0", "#d6c0ff")


# ============================ PERSONAGEM ============================

def reduzir(img, k=3, limiar=9):
    """Diminui a arte k vezes escolhendo, em cada bloco kxk, a cor que mais
    aparece (sem misturar cores = continua pixel art). Depois põe contorno."""
    a = np.array(img.convert("RGBA")); h, w = a.shape[:2]
    H, W = h // k, w // k
    out = np.zeros((H, W, 4), np.uint8)
    for y in range(H):
        for x in range(W):
            b = a[y * k:(y + 1) * k, x * k:(x + 1) * k].reshape(-1, 4)
            op = b[b[:, 3] > 127]
            if len(op) < 4:
                continue
            esc = op[op[:, :3].astype(int).sum(1) < 110]
            if len(esc) >= limiar:
                op = esc
            out[y, x] = collections.Counter(map(tuple, op)).most_common(1)[0][0]
    return contornar(Image.fromarray(out), diagonais=False)


def jogadora():
    pasta = os.path.join(RAIZ, "assets", "sprites", "personagem")
    nomes = ["lado_direita", "andar_lado_direita_0", "andar_lado_direita_1",
             "andar_lado_direita_2", "andar_lado_direita_3",
             "andar_lado_direita_1", "andar_lado_direita_3", "frente"]
    quadros = []
    for i, n in enumerate(nomes):
        im = Image.open(os.path.join(pasta, n + ".png")).convert("RGBA")
        pad = nova(120, 228); pad.alpha_composite(im, (6, 6))
        q = reduzir(pad)
        if i == 5:      # pulo: braços/pernas "encolhidos" (sobe 1 px a parte de baixo)
            a = np.array(q); a[50:-1] = a[51:]; a[-1] = 0; q = Image.fromarray(a)
        quadros.append(q)
    folha = nova(40 * len(quadros), 76)
    for i, q in enumerate(quadros):
        folha.alpha_composite(q, (i * 40, 0))
    return folha


# ============================ TILES ============================

def _terra(a, rng, x0, y0, w, h):
    b = bayer(h, w)
    for y in range(h):
        for x in range(w):
            n = 2 if b[y, x] > 0.15 else 1
            a[y0 + y, x0 + x] = (*TERRA[n], 255)
    # manchas e pedrinhas (seguem uma grade de 8 px para emendar bem)
    for _ in range(5):
        cx = rng.randrange(2, w - 4); cy = rng.randrange(2, h - 3)
        for dx, dy in [(0, 0), (1, 0), (0, 1), (1, 1), (2, 0)]:
            a[y0 + cy + dy, x0 + cx + dx] = (*TERRA[1], 255)
    for _ in range(2):
        cx = rng.randrange(2, w - 5); cy = rng.randrange(3, h - 4)
        for dy in range(3):
            for dx in range(4):
                if (dx, dy) not in [(0, 0), (3, 0), (0, 2), (3, 2)]:
                    a[y0 + cy + dy, x0 + cx + dx] = (*PEDRA[3 if dy == 0 else 2], 255)
        a[y0 + cy + 3, x0 + cx + 1:x0 + cx + 3] = (*TERRA[0], 255)
    for _ in range(3):
        x = rng.randrange(1, w - 1); y = rng.randrange(1, h - 1)
        a[y0 + y, x0 + x] = (*TERRA[3], 255)


def tile_grama(rng, esq, dir_):
    a = np.zeros((T, T, 4), np.uint8)
    _terra(a, rng, 0, 0, T, T)
    for x in range(T):
        fundo = 10 + int(round(1.6 * math.sin((x + rng.random()) / T * math.tau * 2)))
        for y in range(0, fundo + 1):
            n = 4 if y <= 2 else 3 if y <= 5 else 2
            if y == fundo:
                n = 1
            if n == 3 and (x // 4 + y // 3) % 3 == 0:
                n = 2
            a[y, x] = (*GRAMA[n], 255)
        a[0, x] = (*CONTORNO, 255)
        a[fundo + 1, x] = (*TERRA[0], 255)
    _bordas(a, esq, dir_, grama=True)
    return Image.fromarray(a)


def tile_terra(rng, esq, dir_):
    a = np.zeros((T, T, 4), np.uint8)
    _terra(a, rng, 0, 0, T, T)
    _bordas(a, esq, dir_, grama=False)
    return Image.fromarray(a)


def _bordas(a, esq, dir_, grama):
    for lado, x_borda, x_sombra in ((esq, 0, 1), (dir_, T - 1, T - 2)):
        if not lado:
            continue
        a[:, x_borda] = (*CONTORNO, 255)
        for y in range(T):
            if a[y, x_sombra, 3]:
                c = a[y, x_sombra, :3].astype(int)
                fator = 1.15 if x_borda == 0 else 0.75
                a[y, x_sombra, :3] = np.clip(c * fator, 0, 255)
        if grama:   # canto arredondado
            a[0:2, x_borda] = 0
            a[0, x_sombra] = 0
            a[1, x_sombra] = (*CONTORNO, 255)
            a[2, x_borda] = (*CONTORNO, 255)


def tile_plataforma(parte):
    """Plataforma flutuante 'placa de circuito' (dá para subir por baixo)."""
    img = nova(T, T)
    d = ImageDraw.Draw(img)
    x0 = 2 if parte == 0 else 0
    x1 = T - 3 if parte == 2 else T - 1
    retangulo(d, x0, 1, x1, 12, CIRCUITO[2])
    retangulo(d, x0, 1, x1, 2, CIRCUITO[4])
    retangulo(d, x0, 3, x1, 3, CIRCUITO[3])
    retangulo(d, x0, 10, x1, 12, CIRCUITO[1])
    # trilhas douradas e "chips"
    retangulo(d, x0, 6, x1, 6, (255, 200, 80))
    for x in range(x0 + 4, x1 - 2, 10):
        retangulo(d, x, 5, x + 2, 7, (255, 230, 140))
    if parte == 1:
        retangulo(d, 12, 8, 19, 11, CIRCUITO[0])
        for x in (13, 15, 17):
            d.point((x, 12), fill=(*CIRCUITO[3], 255))
    a = np.array(img)
    a[0, x0:x1 + 1] = (*CONTORNO, 255)
    a[13, x0:x1 + 1] = (*CONTORNO, 255)
    if parte == 0:
        a[1:13, x0 - 1] = (*CONTORNO, 255)
    if parte == 2:
        a[1:13, x1 + 1] = (*CONTORNO, 255)
    return Image.fromarray(a)


def tile_tijolo():
    """Tijolo de 'bits' (sólido): blocos coral com 0 e 1 gravados."""
    img = nova(T, T)
    d = ImageDraw.Draw(img)
    retangulo(d, 0, 0, T - 1, T - 1, TIJOLO[2])
    for y0, desloc in ((0, 0), (16, 8)):
        for x in range(-desloc, T, 16):
            retangulo(d, max(0, x) + 1, y0 + 1, min(T - 1, x + 15) - 1, y0 + 2, TIJOLO[3])
            retangulo(d, max(0, x) + 1, y0 + 13, min(T - 1, x + 15) - 1, y0 + 14, TIJOLO[1])
            retangulo(d, x + 15, y0, x + 15, y0 + 15, TIJOLO[0])
        retangulo(d, 0, y0 + 15, T - 1, y0 + 15, TIJOLO[0])
    for (x, y, t) in ((4, 4, "0"), (20, 4, "1"), (12, 20, "1"), (27, 20, "0")):
        letra = texto_pixel(t, 10, TIJOLO[1])
        img.alpha_composite(letra, (min(x, T - letra.width), y))
    a = np.array(img)
    a[0, :] = a[-1, :] = a[:, 0] = a[:, -1] = (*CONTORNO, 255)
    return Image.fromarray(a)


def atlas_tiles():
    """Linha 0: grama (esq, meio A, meio B, dir, sozinha)
       Linha 1: terra  (esq, meio A, meio B, dir, sozinha)
       Linha 2: plataforma (esq, meio, dir), tijolo de bits"""
    rng = random.Random(7)
    img = nova(T * 5, T * 3)
    for i, (e, d_) in enumerate([(1, 0), (0, 0), (0, 0), (0, 1), (1, 1)]):
        img.alpha_composite(tile_grama(rng, e, d_), (i * T, 0))
        img.alpha_composite(tile_terra(rng, e, d_), (i * T, T))
    for i in range(3):
        img.alpha_composite(tile_plataforma(i), (i * T, 2 * T))
    img.alpha_composite(tile_tijolo(), (3 * T, 2 * T))
    return img


# ============================ OBJETOS ============================

def bloco_codigo():
    """Bloco { } (bata nele por baixo = XP). Quadro 2: já usado."""
    folha = nova(T * 2, T)
    for q in range(2):
        img = nova(T, T)
        d = ImageDraw.Draw(img)
        r = ROXO if q == 0 else rampa("#2a2236", "#4a4058", "#6a6078", "#8a8098", "#a8a0b4")
        retangulo(d, 0, 0, T - 1, T - 1, r[2])
        retangulo(d, 1, 1, T - 2, 3, r[4]); retangulo(d, 1, 1, 3, T - 2, r[3])
        retangulo(d, 1, T - 4, T - 2, T - 2, r[0]); retangulo(d, T - 4, 1, T - 2, T - 2, r[1])
        for (x, y) in ((4, 4), (T - 6, 4), (4, T - 6), (T - 6, T - 6)):
            retangulo(d, x, y, x + 1, y + 1, r[1] if q else (255, 214, 100))
        texto = texto_pixel("{ }" if q == 0 else ";", 16, (255, 255, 255) if q == 0 else r[3])
        sombra = texto_pixel("{ }" if q == 0 else ";", 16, r[0])
        x = (T - texto.width) // 2; y = (T - texto.height) // 2
        img.alpha_composite(sombra, (x + 1, y + 1)); img.alpha_composite(texto, (x, y))
        a = np.array(img); a[0, :] = a[-1, :] = a[:, 0] = a[:, -1] = (*CONTORNO, 255)
        folha.alpha_composite(Image.fromarray(a), (q * T, 0))
    return folha


def joaninha(quadro, w=36, h=26):
    """Joaninha vista de lado: casco vermelho com pintas, cabeça preta, olho
    branco. Quadros 0 e 1 = andando (perninhas trocam); 2 = amassada."""
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    vermelho = rampa("#5a0e18", "#a01e28", "#e0343a", "#ff6a5a", "#ffb0a0")
    if quadro == 2:
        d.ellipse([3, h - 9, w - 4, h - 2], fill=(*vermelho[2], 255))
        d.ellipse([6, h - 9, w - 12, h - 6], fill=(*vermelho[3], 255))
        for x in (10, 18, 25):
            retangulo(d, x, h - 6, x + 2, h - 5, CONTORNO)
        retangulo(d, w - 7, h - 6, w - 3, h - 2, (40, 30, 40))
        return contornar(img)
    # perninhas
    for i, x in enumerate((9, 16, 23)):
        dx = (1 if (i + quadro) % 2 else -1)
        d.line([(x, h - 6), (x + dx, h - 2)], fill=(*CONTORNO, 255), width=2)
    # casco (meia elipse) com luz em cima/esquerda
    d.pieslice([2, 2, w - 8, h + 8], 180, 360, fill=(*vermelho[2], 255))
    d.rectangle([2, (h + 10) // 2 - 1, w - 8, h - 5], fill=(*vermelho[1], 255))
    d.pieslice([6, 4, w - 16, h + 2], 180, 290, fill=(*vermelho[3], 255))
    retangulo(d, 9, 6, 11, 7, vermelho[4])
    for (x, y) in ((8, 12), (16, 8), (22, 13), (14, 15)):
        d.ellipse([x, y, x + 4, y + 3], fill=(*CONTORNO, 255))
    d.line([(17, 3), (17, h - 6)], fill=(*CONTORNO, 255))
    # cabeça
    d.ellipse([w - 12, 8, w - 2, h - 4], fill=(45, 32, 48, 255))
    retangulo(d, w - 6, 11, w - 4, 14, (255, 255, 255))
    retangulo(d, w - 5, 12, w - 4, 13, CONTORNO)
    d.line([(w - 8, 8), (w - 6, 3)], fill=(*CONTORNO, 255))       # antena
    retangulo(d, w - 7, 2, w - 5, 3, (255, 214, 100))
    return contornar(img)


def chave():
    """Chave de código: chave dourada com </> na cabeça. 2 quadros (brilho)."""
    folha = nova(28 * 2, 20)
    ouro = rampa("#6a3c10", "#b87420", "#f0b030", "#ffdc6a", "#fff6c0")
    for q in range(2):
        img = nova(28, 20)
        d = ImageDraw.Draw(img)
        d.ellipse([1, 1, 17, 17], fill=(*ouro[2], 255))
        d.ellipse([2, 2, 12, 12], fill=(*ouro[3], 255))
        d.ellipse([5, 5, 13, 13], fill=(*ouro[0], 255))
        t = texto_pixel("</>", 10, ouro[4])
        img.alpha_composite(t.resize((max(1, t.width * 8 // 10), t.height)), (4, 5))
        retangulo(d, 16, 7, 26, 10, ouro[2]); retangulo(d, 16, 7, 26, 7, ouro[4])
        retangulo(d, 21, 11, 22, 14, ouro[1]); retangulo(d, 25, 11, 26, 15, ouro[1])
        if q == 1:
            for (x, y) in ((4, 3), (3, 4), (5, 4), (4, 5)):
                d.point((x, y), fill=(255, 255, 255, 255))
        folha.alpha_composite(contornar(img), (q * 28, 0))
    return folha


def checkpoint():
    """Bandeirinha de checkpoint: cinza (ainda não) e azul com ✓ (salvo)."""
    folha = nova(40 * 2, 72)
    for q in range(2):
        img = nova(40, 72)
        d = ImageDraw.Draw(img)
        retangulo(d, 6, 4, 8, 70, PEDRA[3]); retangulo(d, 6, 4, 6, 70, PEDRA[4])
        d.ellipse([4, 0, 10, 6], fill=(255, 214, 100, 255))
        r = CIRCUITO if q else rampa("#4a4058", "#6a6078", "#8a8098", "#b0a8bc", "#d0c8d8")
        d.polygon([(9, 7), (37, 13), (9, 27)], fill=(*r[2], 255))
        d.polygon([(9, 7), (37, 13), (9, 15)], fill=(*r[3], 255))
        if q:
            d.line([(15, 16), (18, 20), (25, 12)], fill=(255, 255, 255, 255), width=2)
        retangulo(d, 2, 66, 13, 70, PEDRA[2])
        folha.alpha_composite(contornar(img), (q * 40, 0))
    return folha


def portal(w=96, h=120):
    """Portal do fim da fase: arco de pedra com redemoinho ciano e a placa
    'return;' (em programação, return = 'terminei, volta')."""
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    d.rectangle([4, 30, w - 5, h - 1], fill=(*PEDRA[2], 255))
    d.ellipse([4, 6, w - 5, 70], fill=(*PEDRA[2], 255))
    d.ellipse([16, 18, w - 17, 74], fill=(*CIRCUITO[1], 255))
    d.rectangle([16, 46, w - 17, h - 1], fill=(*CIRCUITO[1], 255))
    for i, raio in enumerate((26, 19, 12, 6)):
        cx, cy = w // 2, 70
        d.arc([cx - raio, cy - raio, cx + raio, cy + raio], 200 + i * 40, 520 + i * 40,
              fill=(*CIRCUITO[2 + i % 3], 255), width=3)
    # pedras do arco
    for k in range(9):
        ang = math.pi * (k / 8)
        x = w / 2 - math.cos(ang) * 38; y = 40 - math.sin(ang) * 30
        d.line([(x, y), (w / 2 - math.cos(ang) * 30, 40 - math.sin(ang) * 22)], fill=(*PEDRA[0], 255))
    for y in range(48, h, 14):
        d.line([(4, y), (15, y)], fill=(*PEDRA[0], 255)); d.line([(w - 16, y), (w - 5, y)], fill=(*PEDRA[0], 255))
    retangulo(d, 6, 32, 8, h - 2, PEDRA[4])
    # placa
    retangulo(d, 22, 0, w - 23, 15, MADEIRA[3]); retangulo(d, 22, 0, w - 23, 1, MADEIRA[4])
    t = texto_pixel("return;", 16, (255, 242, 200), estilo="corpo")
    img.alpha_composite(t, ((w - t.width) // 2, 3))
    return contornar(img)


def botao(tipo, tam=64):
    img = nova(tam, tam)
    d = ImageDraw.Draw(img)
    d.ellipse([2, 2, tam - 3, tam - 3], fill=(58, 34, 56, 255))
    d.ellipse([5, 5, tam - 6, tam - 6], fill=(*ROXO[2], 255))
    d.ellipse([7, 6, tam - 14, tam - 16], fill=(*ROXO[3], 255))
    c = tam // 2
    branco = (255, 255, 255, 255)
    if tipo == "esquerda":
        d.polygon([(c - 14, c), (c + 8, c - 14), (c + 8, c + 14)], fill=branco)
    elif tipo == "direita":
        d.polygon([(c + 14, c), (c - 8, c - 14), (c - 8, c + 14)], fill=branco)
    elif tipo == "chutar":
        # botinha branca chutando + 3 risquinhos de "impacto" e a palavra Chutar
        d.polygon([(c - 12, c - 16), (c - 4, c - 16), (c - 4, c - 4), (c + 10, c - 4),
                   (c + 12, c + 2), (c - 12, c + 2)], fill=branco)
        retangulo(d, c - 12, c + 2, c + 12, c + 4, (200, 190, 255))
        for dy in (-10, -4, 2):
            d.line([(c + 15, c + dy - 3), (c + 20, c + dy - 5)], fill=branco, width=2)
        t = texto_pixel("Chutar", 8, (255, 255, 255), estilo="corpo")
        img.alpha_composite(t, (c - t.width // 2, c + 7))
    elif tipo == "pular_arena":
        # setinha para cima + a palavra Pular (botão da arena 3D, ao lado do Chutar)
        d.polygon([(c, c - 18), (c - 14, c - 2), (c + 14, c - 2)], fill=branco)
        retangulo(d, c - 6, c - 2, c + 6, c + 8, branco)
        t = texto_pixel("Pular", 8, (255, 255, 255), estilo="corpo")
        img.alpha_composite(t, (c - t.width // 2, c + 10))
    else:
        d.polygon([(c, c - 16), (c - 14, c + 2), (c + 14, c + 2)], fill=branco)
        retangulo(d, c - 6, c + 2, c + 6, c + 14, (255, 255, 255))
    return contornar(img)


# ============================ PARALLAX ============================

def ceu(w=640, h=360):
    a = np.zeros((h, w, 4), np.uint8); a[..., 3] = 255
    cores = [cor("#3c6fd8"), cor("#4f8de8"), cor("#6aaef2"), cor("#8fcdf6"), cor("#bfe6fa"), cor("#ffe6c4")]
    b = bayer(h, w)
    for y in range(h):
        t = y / (h - 1) * (len(cores) - 1)
        i = int(t); f = t - i
        for x in range(w):
            k = min(len(cores) - 1, i + (1 if b[y, x] < f else 0))
            a[y, x, :3] = cores[k]
    return Image.fromarray(a)


def nuvens(w=640, h=110):
    """Nuvens fofas brancas com sombra azulada (camada que anda sozinha)."""
    rng = random.Random(5)
    img = nova(w, h)
    for _ in range(6):
        cx = rng.randrange(w); cy = rng.randrange(40, h - 20)
        bolhas = [(cx + dx, cy - abs(dx) // 3 - rng.randrange(0, 8), rng.randrange(12, 22))
                  for dx in range(-40, 41, 16)]
        a = np.array(img)
        yy, xx = np.mgrid[0:h, 0:w]
        for (bx, by, r) in bolhas:
            for desloc in (-w, 0, w):
                dentro = (xx - bx - desloc) ** 2 + (yy - by) ** 2 < r * r
                claro = dentro & (yy < by + r * 0.2)
                a[dentro] = (*cor("#d6ecff"), 255)
                a[claro] = (255, 255, 255, 255)
        a[(yy > cy + 4) & (a[..., 3] > 0)] = (*cor("#d6ecff"), 255)
        img = Image.fromarray(a)
    return contornar(img, cor("#7aa6d8"), diagonais=False)


def arvores_fundo(w=640, h=150):
    """Fileira de árvores coloridas (camada mais perto do fundo)."""
    rng = random.Random(11)
    img = nova(w, h)
    paletas = [FOLHA, FOLHA_CLARA, OUTONO, ROSA, FOLHA, FOLHA_CLARA]
    pos = list(range(0, w, 40))
    sprites = []
    for i, x in enumerate(pos):
        if i % 4 == 3:
            s = pinheiro(100 + i)
        else:
            s = arvore_redonda(paletas[i % len(paletas)], 200 + i)
        escala = rng.uniform(0.5, 0.68)
        s = s.resize((int(s.width * escala), int(s.height * escala)), Image.NEAREST)
        sprites.append((x + rng.randrange(-8, 8), s))
    # mato escuro atrás dos troncos (não deixa "buraco" de céu entre eles)
    a = np.array(img)
    for x in range(w):
        topo = h - 52 + int(5 * math.sin(x / w * math.tau * 7))
        a[topo:, x] = (*FOLHA[1], 255)
        a[topo, x] = (*FOLHA[0], 255)
    img = Image.fromarray(a)
    for x, s in sprites:
        for desloc in (-w, 0, w):
            img.alpha_composite(s, (x + desloc - s.width // 2, h - s.height - 10)) if -s.width < x + desloc - s.width // 2 < w else None
    # faixa de arbustos embaixo (emenda as árvores com o chão)
    a = np.array(img)
    for x in range(w):
        topo = h - 16 + int(4 * math.sin(x / w * math.tau * 9)) + int(2 * math.sin(x / w * math.tau * 23))
        for y in range(topo, h):
            n = 3 if y - topo < 2 else 2 if y - topo < 8 else 1
            a[y, x] = (*FOLHA[n], 255)
        a[topo, x] = (*CONTORNO, 255)
    return Image.fromarray(a)


def main():
    print("Gerando pixel art da fase de plataforma...")
    salvar(atlas_tiles(), *P, "tiles.png")
    salvar(jogadora(), *P, "jogadora.png")
    folha = nova(36 * 3, 26)
    for q in range(3):
        folha.alpha_composite(joaninha(q), (q * 36, 0))
    salvar(folha, *P, "joaninha.png")
    salvar(bloco_codigo(), *P, "bloco_codigo.png")
    salvar(chave(), *P, "chave.png")
    salvar(checkpoint(), *P, "checkpoint.png")
    salvar(portal(), *P, "portal.png")
    for t in ("esquerda", "direita", "pular"):
        salvar(botao(t), *P, "botao_%s.png" % t)
    # botão de chute da arena 3D (mesmo estilo dos botões da plataforma)
    salvar(botao("chutar"), "assets", "sprites", "ui", "botao_chutar.png")
    salvar(botao("pular_arena"), "assets", "sprites", "ui", "botao_pular.png")
    # decoração (tamanhos menores, na escala da fase 2D)
    salvar(arbusto(FOLHA, 31), *P, "arbusto.png")
    salvar(arbusto(FOLHA_CLARA, 32, enfeite=(cor("#ff5a8a"), cor("#ffd0e0"))), *P, "arbusto_flores.png")
    salvar(flores(41, [cor("#ff5a8a"), cor("#ffd166"), cor("#ffffff")]), *P, "flores_1.png")
    salvar(flores(42, [cor("#c77dff"), cor("#7ad7f0"), cor("#ff8a4a")]), *P, "flores_2.png")
    salvar(tufo(43), *P, "tufo.png")
    salvar(pedra(44, 34, 22), *P, "pedra.png")
    salvar(placa_codigo("Lago", seta=True), *P, "placa_lago.png")
    salvar(arvore_redonda(FOLHA, 51), *P, "arvore_verde.png")
    salvar(arvore_redonda(ROSA, 52), *P, "arvore_rosa.png")
    salvar(arvore_redonda(OUTONO, 53), *P, "arvore_outono.png")
    salvar(pinheiro(54), *P, "pinheiro.png")
    # parallax
    salvar(ceu(), *P, "ceu.png")
    salvar(nuvens(), *P, "nuvens.png")
    salvar(faixa_colinas(61, 640, 200, rampa("#4a4a8a", "#6262a8", "#8484c8", "#b4b4e8"), 4,
                         flores=False, montanha=True), *P, "montanhas.png")
    salvar(faixa_colinas(62, 640, 170, rampa("#2a7a48", "#3fa050", "#66c45a", "#a6e47a"), 5), *P, "colinas.png")
    salvar(arvores_fundo(), *P, "arvores.png")


if __name__ == "__main__":
    main()
