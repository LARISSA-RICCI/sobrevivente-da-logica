#!/usr/bin/env python3
# ---------------------------------------------------------------------------
# FERRAMENTA: pixel art da VILA NOVA (reforma da fase 1, 30/11/2026), feita
# a partir da imagem de referência da Larissa (vila ao pôr do sol com praça
# redonda de pedra, barracas listradas, casas enxaimel, árvores floridas,
# campos de flores e dois computadorzinhos retrô no gramado).
#
# Usa os mesmos "pincéis" e a mesma paleta de gerar_pixel_art.py (importa de
# lá), então o estilo continua igual ao da Lex e do resto do jogo.
#
# Saídas (assets/sprites/cenario/ e assets/texturas/):
#   casa_vermelha / casa_larga_*   casas enxaimel maiores, com floreiras
#   barraca_*.png                  barracas com toldo listrado de BRANCO
#   computador_retro.png           computador com terminal ">_" (2 quadros)
#   brilho_verde / brilho_quente   halos (tela do computador e lampiões)
#   caixotes_empilhados, poco, banco, lupinos, margaridas, tulipas,
#   flores_campo_*, grama_alta_*   detalhes da praça e campos de flores
#   texturas/ceu/montanhas_roxas.png  montanhas roxas com neve no horizonte
#   texturas/chao/mapa_chao.png    NOVO mapa do chão (192 m x 192 m)
#
# Como rodar (na pasta do projeto; precisa de Pillow e numpy):
#   python3 scripts/ferramentas/gerar_vila_nova.py
# ---------------------------------------------------------------------------
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
import gerar_pixel_art as g  # noqa: E402
from gerar_pixel_art import (BEGE, CONTORNO, FOLHA, FOLHA_CLARA, MADEIRA, METAL, PEDRA,  # noqa: E402
                             REBOCO, TELHA, TELHA_VINHO, VIDRO, contornar, cor, nova,
                             rampa, retangulo, salvar, texto_pixel, com_sombra, bayer)

C = ("assets", "sprites", "cenario")
TELHA_VERMELHA = rampa("#4e1010", "#8a1c1c", "#c43028", "#e85a3a", "#ff9466")

# Metros que o mapa do chão cobre (o mesmo valor vai no shader, arena.tscn).
METROS_MAPA = 192.0
# Medidas da vila (as MESMAS de scripts/mundo/mapa_vila.gd e zona_segura.gd).
PRACA = (0.0, -16.0, 6.5)            # centro x, z e raio da praça redonda
MERCADO = (0.0, -23.0, 16.0, 3.4)    # faixa de pedra na frente das barracas
LAGO = (34.0, 26.0, 17.0, 12.0)      # centro x, z e raios do lago


# ============================ TOLDO LISTRADO DE BRANCO ============================

def toldo_branco(a, x0, x1, y0, y1, cor_base, listra=12):
    """Como o toldo de gerar_pixel_art, mas as listras alternam com BRANCO
    (igual às barracas da referência: vermelho/branco, verde/branco...)."""
    h, w = a.shape[:2]
    branco = (250, 242, 228)
    branco_sombra = (222, 206, 196)
    escura = tuple(int(v * 0.7) for v in cor_base)
    muito_escura = tuple(int(v * 0.45) for v in cor_base)
    for y in range(y0, y1 + 1):
        f = (y - y0) / (y1 - y0)
        recuo = int((1 - f) * 8)
        for x in range(x0 + recuo, x1 - recuo + 1):
            faixa = ((x - x0) // listra) % 2
            c = cor_base if faixa == 0 else branco
            if f > 0.55 and faixa == 1:
                c = branco_sombra
            if f > 0.85:
                c = escura if faixa == 0 else branco_sombra
            if (x - x0) % listra == 0:
                c = tuple(int(v * 0.85) for v in c)
            a[y, x] = (*c, 255)
    for i, xc in enumerate(range(x0 + listra // 2, x1, listra)):
        for dy in range(0, listra // 2 + 1):
            for dx in range(-listra // 2, listra // 2 + 1):
                if dx * dx + dy * dy * 2.2 <= (listra / 2) ** 2:
                    x, y = xc + dx, y1 + dy
                    if 0 <= x < w and y < h:
                        c = cor_base if i % 2 == 0 else branco
                        if dy > listra / 2 - 3:
                            c = escura if i % 2 == 0 else branco_sombra
                        a[y, x] = (*c, 255)
    return muito_escura


# ============================ CASAS ============================

def casa_larga(semente, paleta_telhado, w=236):
    """Casa enxaimel mais larga (3 janelas em cima, floreiras e lampião)."""
    img = g.casa(semente, paleta_telhado, w=w, h=262)
    d = ImageDraw.Draw(img)
    # janela do meio no andar de cima, com floreira
    g.janela(d, w // 2 - 11, 108, 22, 26)
    # lampiãozinho ao lado da porta
    x = w // 2 + 24
    retangulo(d, x, 186, x + 5, 196, VIDRO[2])
    retangulo(d, x + 1, 187, x + 2, 194, VIDRO[3])
    retangulo(d, x - 1, 184, x + 6, 185, METAL[1])
    retangulo(d, x - 1, 197, x + 6, 198, METAL[1])
    # vasinhos de flor no pé da parede
    for vx in (30, w - 44):
        retangulo(d, vx, 244, vx + 13, 254, MADEIRA[2])
        retangulo(d, vx, 244, vx + 13, 245, MADEIRA[4])
        for i in range(0, 14, 2):
            c = [cor("#ff5a8a"), cor("#ffd166"), cor("#ffffff"), cor("#c77dff")][i % 4]
            d.point([(vx + i, 241), (vx + i + 1, 242)], fill=(*c, 255))
            d.point((vx + i, 243), fill=(*FOLHA[3], 255))
    return contornar(img)


# ============================ BARRACAS ============================

def barraca_listrada(nome, valor, cor_toldo, cor_titulo):
    original = g.toldo
    g.toldo = toldo_branco
    try:
        return g.barraca(nome, valor, cor_toldo, cor_titulo)
    finally:
        g.toldo = original


# ============================ TECNOLOGIA ============================

def computador_retro(quadro, w=84, h=84):
    """Computador bege dos anos 80 com terminal '>_' (cursor pisca)."""
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    retangulo(d, 8, 4, w - 9, 58, BEGE[2])
    retangulo(d, 8, 4, w - 9, 6, BEGE[3])
    retangulo(d, 8, 4, 10, 58, BEGE[3])
    retangulo(d, w - 12, 6, w - 9, 58, BEGE[1])
    retangulo(d, 8, 56, w - 9, 58, BEGE[1])
    retangulo(d, 14, 9, w - 17, 47, cor("#0e2a1c"))
    retangulo(d, 15, 10, w - 18, 46, cor("#14462c"))
    # brilho de tubo (cantos mais escuros)
    for (x, y) in [(15, 10), (w - 18, 10), (15, 46), (w - 18, 46)]:
        d.point((x, y), fill=(*cor("#0e2a1c"), 255))
    verde = cor("#8affb0")
    t = texto_pixel(">", 16, verde)
    img.alpha_composite(t, (19, 13))
    if quadro == 0:
        retangulo(d, 30, 26, 38, 27, verde)          # cursor "_"
    # linhas de "código" pequenas
    for i, (x0, comp) in enumerate([(19, 26), (19, 18), (25, 22)]):
        y = 33 + i * 4
        for x in range(x0, x0 + comp, 2):
            d.point((x, y), fill=(*cor("#4ec880"), 255))
    d.point([(16, 11), (17, 11), (16, 12)], fill=(*cor("#d8ffe8"), 255))
    retangulo(d, 16, 50, 30, 52, BEGE[1])            # entrada de disquete
    retangulo(d, w - 18, 51, w - 16, 52, cor("#ff9f1c") if quadro == 0 else cor("#ffd166"))
    retangulo(d, 30, 59, w - 31, 63, BEGE[1])
    retangulo(d, 6, 65, w - 7, 78, BEGE[2])
    retangulo(d, 6, 65, w - 7, 65, BEGE[3])
    retangulo(d, 6, 78, w - 7, 78, BEGE[0])
    for fy in (67, 70, 73, 76):
        for fx in range(9, w - 10, 4):
            retangulo(d, fx, fy, fx + 2, fy + 1, BEGE[0] if (fx + fy) % 3 else cor("#8a7a64"))
    return contornar(img)


def halo(cor_halo, tam=64, aneis=5):
    """Halo de luz em anéis (pixel art, sem borrar). Usado com mistura ADD."""
    a = np.zeros((tam, tam, 4), np.uint8)
    yy, xx = np.mgrid[0:tam, 0:tam] + 0.5
    r = np.hypot(xx - tam / 2, yy - tam / 2) / (tam / 2)
    b = bayer(tam, tam)
    nivel = np.floor((1 - r) * aneis + (b - 0.5) * 0.6)
    nivel = np.clip(nivel, 0, aneis)
    for k in range(1, aneis + 1):
        m = nivel >= k
        intens = k / aneis
        a[m, 0] = int(cor_halo[0] * intens)
        a[m, 1] = int(cor_halo[1] * intens)
        a[m, 2] = int(cor_halo[2] * intens)
        a[m, 3] = 255
    return Image.fromarray(a)


# ============================ PRAÇA ============================

def caixotes_empilhados():
    base = g.caixote()
    w, h = base.size
    img = nova(w * 2 + 2, h * 2)
    img.alpha_composite(base, (0, h - 2))
    img.alpha_composite(base, (w - 2, h - 2))
    img.alpha_composite(base, (w // 2, 2))
    return img


def poco(w=96, h=100):
    """Poço de pedra com telhadinho (centro da praça)."""
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    # base de pedra (cilindro visto de frente)
    retangulo(d, 10, 62, w - 11, h - 4, PEDRA[2])
    for yy in range(62, h - 4, 7):
        off = 0 if (yy // 7) % 2 else 6
        for xx in range(10 + off, w - 11, 12):
            d.line([(xx, yy), (xx, yy + 6)], fill=(*PEDRA[1], 255))
        d.line([(10, yy), (w - 11, yy)], fill=(*PEDRA[1], 255))
    retangulo(d, 10, 62, 18, h - 4, PEDRA[3])
    retangulo(d, w - 20, 62, w - 11, h - 4, PEDRA[1])
    d.ellipse([6, 54, w - 7, 70], fill=(*PEDRA[3], 255))
    d.ellipse([14, 57, w - 15, 67], fill=(*cor("#1c3a5a"), 255))
    d.ellipse([20, 59, 40, 63], fill=(*cor("#5ab0e0"), 255))
    # postes e telhado
    for x in (16, w - 23):
        retangulo(d, x, 22, x + 6, 62, MADEIRA[2])
        retangulo(d, x, 22, x + 1, 62, MADEIRA[3])
    retangulo(d, 16, 34, w - 17, 36, MADEIRA[1])     # rolo da corda
    retangulo(d, w // 2 - 1, 36, w // 2, 52, cor("#c8a070"))
    retangulo(d, w // 2 - 5, 52, w // 2 + 4, 58, MADEIRA[2])   # balde
    a = np.array(img)
    g.telhado_triangulo(a, 4, w - 5, 26, 2, TELHA_VERMELHA, espessura=10)
    img = Image.fromarray(a)
    # floreira em volta
    d = ImageDraw.Draw(img)
    for i in range(12, w - 12, 3):
        c = [cor("#ff5a8a"), cor("#ffd166"), cor("#ffffff")][(i // 3) % 3]
        d.point([(i, h - 3), (i + 1, h - 4)], fill=(*c, 255))
        d.point((i + 1, h - 2), fill=(*FOLHA[3], 255))
    return contornar(img)


def banco(w=64, h=34):
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    g.tabuas_horizontais(d, 2, 4, w - 3, 13, MADEIRA, alt=5)
    g.tabuas_horizontais(d, 2, 16, w - 3, 22, MADEIRA, alt=4)
    for x in (6, w - 11):
        retangulo(d, x, 22, x + 4, h - 2, METAL[1])
        retangulo(d, x, 14, x + 4, 16, METAL[1])
    return contornar(img)


# ============================ FLORES E GRAMA ============================

def lupinos(semente, cores, w=44, h=52):
    """Flores altas em espiga (os 'tremoços' rosa da referência)."""
    rng = random.Random(semente)
    img = nova(w, h)
    a = np.array(img)
    for k in range(5):
        x = 5 + k * 8 + rng.randrange(-1, 2)
        topo = rng.randrange(4, 18)
        c = cores[k % len(cores)]
        claro = tuple(min(255, int(v * 1.2 + 40)) for v in c)
        escuro = tuple(int(v * 0.65) for v in c)
        for y in range(topo + 18, h - 1):
            a[y, x] = (*FOLHA[2], 255)
        for y in range(topo, topo + 20):
            meia = 1 + int((y - topo) / 20 * 2.5)
            for dx in range(-meia, meia + 1):
                if 0 <= x + dx < w:
                    cc = claro if dx < 0 else escuro if dx > 0 and y % 3 == 0 else c
                    if (y + dx) % 3 == 0:
                        cc = escuro
                    a[y, x + dx] = (*cc, 255)
    # folhas na base
    for x0 in range(1, w - 6, 6):
        for i in range(8):
            yy = h - 1 - i
            for dx in range(-(3 - i // 3), 4 - i // 3):
                xx = x0 + 3 + dx + (i // 2) * (1 if x0 % 12 else -1)
                if 0 <= xx < w:
                    a[yy, xx] = (*FOLHA[3 if dx < 0 else 2], 255)
    return contornar(Image.fromarray(a))


def margaridas(semente, centro_cor, petala, w=44, h=30, n=10):
    rng = random.Random(semente)
    img = nova(w, h)
    a = np.array(img)
    for x0 in range(0, w, 4):
        alt = rng.randrange(4, 9)
        for i in range(alt):
            a[h - 1 - i, min(w - 1, x0 + i % 2)] = (*FOLHA[2 + (i > alt // 2)], 255)
    for _ in range(n):
        x = rng.randrange(4, w - 4); y = rng.randrange(4, h - 8)
        for yy in range(y + 2, h - 2):
            a[yy, x] = (*FOLHA[1], 255)
        for dx, dy in [(-2, 0), (2, 0), (0, -2), (0, 2), (-1, -1), (1, -1), (-1, 1), (1, 1),
                       (-1, 0), (1, 0), (0, -1), (0, 1)]:
            a[y + dy, x + dx] = (*petala, 255)
        a[y, x] = (*centro_cor, 255)
    return contornar(Image.fromarray(a))


def flores_campo(semente, cores, w=72, h=40, n=46):
    """Moita larga e cheia de flores (os campos coloridos da referência)."""
    rng = random.Random(semente)
    img = g.arbusto(FOLHA_CLARA, semente, w=64, h=44)
    base = nova(w, h)
    folhas = img.resize((w, h - 6), Image.NEAREST)
    base.alpha_composite(folhas, (0, 6))
    a = np.array(base)
    a[h - 2:, :, 3] = 0
    cheio = np.argwhere(a[2:h - 4, 2:w - 2, 3] > 0) + 2
    for _ in range(n):
        y, x = cheio[rng.randrange(len(cheio))]
        c = rng.choice(cores)
        claro = tuple(min(255, int(v * 1.2 + 40)) for v in c)
        escuro = tuple(int(v * 0.7) for v in c)
        for dx, dy in [(0, -1), (-1, 0), (1, 0), (0, 1), (-1, -1), (1, -1), (-1, 1), (1, 1)]:
            if 0 <= y + dy < h and 0 <= x + dx < w:
                cc = claro if dy < 0 else escuro if (dy > 0 and dx > 0) else c
                a[y + dy, x + dx] = (*cc, 255)
        a[y, x] = (255, 214, 64, 255)
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    return contornar(Image.fromarray(a))


def grama_alta(semente, w=30, h=28, paleta=FOLHA):
    rng = random.Random(semente)
    a = np.zeros((h, w, 4), np.uint8)
    for k in range(13):
        x = 2 + k * 2 + rng.randrange(0, 2)
        alt = rng.randrange(10, h - 1)
        inclina = rng.choice([-2, -1, 1, 2])
        for i in range(alt):
            y = h - 1 - i
            xx = int(x + inclina * (i / alt) ** 2 * 4)
            if 0 <= xx < w:
                n = 1 if i < alt * 0.35 else 2 if i < alt * 0.7 else 3
                a[y, xx] = (*paleta[min(4, n + (1 if k % 4 == 0 else 0))], 255)
    return contornar(Image.fromarray(a))


# ============================ HORIZONTE ============================

def montanhas_roxas(w=1024, h=150):
    """Montanhas roxas com pico nevado (fundo da referência)."""
    img = g.faixa_colinas(51, w, h, rampa("#3e2a5e", "#563c7e", "#7656a0", "#a080c8"), 7,
                          flores=False, montanha=True)
    a = np.array(img)
    neve = [cor("#e8d8f0"), cor("#ffffff"), cor("#c8b0e0")]
    for x in range(w):
        col = np.where(a[:, x, 3] > 0)[0]
        if not len(col):
            continue
        topo = col[0]
        if topo < h * 0.42:           # só os picos altos ganham neve
            prof = int((h * 0.42 - topo) * 0.5) + 2
            for y in range(topo + 1, min(h, topo + prof)):
                a[y, x, :3] = neve[1] if x % 23 < 11 else neve[2]
                if y == topo + prof - 1 and (x // 3) % 2:
                    a[y, x, :3] = neve[0]
    return Image.fromarray(a)


# ============================ CHÃO ============================

def _dist_polilinha(X, Z, pontos):
    d = np.full(X.shape, 1e9)
    for (x0, z0), (x1, z1) in zip(pontos[:-1], pontos[1:]):
        vx, vz = x1 - x0, z1 - z0
        L2 = vx * vx + vz * vz
        t = np.clip(((X - x0) * vx + (Z - z0) * vz) / L2, 0, 1)
        px = x0 + t * vx; pz = z0 + t * vz
        d = np.minimum(d, np.hypot(X - px, Z - pz))
    return d


def _suave(pontos, passos=8):
    """Curva suave (Catmull-Rom) passando pelos pontos."""
    out = []
    P = [pontos[0]] + pontos + [pontos[-1]]
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = map(np.array, P[i - 1:i + 3])
        for k in range(passos):
            t = k / passos
            out.append(tuple(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                                     + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3)))
    out.append(pontos[-1])
    return out


# Caminhos de terra (centro em metros, x e z). O 1º sai da praça para o sul
# (entrada, onde a Lex começa); os outros se ramificam como na referência.
TRILHAS = [
    ([(0, -9), (0.5, 4), (-1.5, 22), (1, 42), (0, 75)], 1.7),        # entrada (sul)
    ([(-6, -15), (-16, -12), (-30, -8), (-48, -10), (-75, -6)], 1.6),  # oeste
    ([(6, -15), (14, -12), (30, -8), (50, -12), (75, -10)], 1.6),      # leste
    ([(4.5, -11.5), (11, -4), (17, 7), (24, 15)], 1.5),                   # sudeste -> lago
    ([(-4.5, -11.5), (-11, -2), (-24, 14), (-44, 34), (-60, 60)], 1.5),     # sudoeste
    ([(-15, -27), (-16.2, -32), (-21, -40), (-30, -55)], 1.3),         # trilha atrás das casas
]


def mapa_vila_nova(tam=384, metros=METROS_MAPA):
    """R = paralelepípedo, G = terra, B = grama clara, A = grama escura/alta."""
    yy, xx = np.mgrid[0:tam, 0:tam] + 0.5
    X = (xx / tam - 0.5) * metros
    Z = (yy / tam - 0.5) * metros
    rng = np.random.default_rng(11)
    ond = (g.ruido_ciclico(tam, 48, rng) - 0.5)
    ond2 = (g.ruido_ciclico(tam, 96, np.random.default_rng(12)) - 0.5)
    # praça redonda com bordinha irregular + faixa do mercado
    px, pz, pr = PRACA
    praca = np.hypot(X - px, Z - pz) - pr + ond2 * 0.9
    mx, mz, mrx, mrz = MERCADO
    merc = np.hypot((X - mx) / mrx, (Z - mz) / mrz) - 1.0 + ond2 * 0.12
    estrada = (np.abs(X + ond2 * 0.6) < 2.4) & (Z < -16) & (Z > -23)
    pedra_ = np.clip(0.5 - praca * 1.2, 0, 1)
    pedra_ = np.maximum(pedra_, np.clip(0.5 - merc * 6.0, 0, 1))
    pedra_ = np.maximum(pedra_, estrada.astype(float))
    terra_ = np.zeros((tam, tam))
    for pontos, larg in TRILHAS:
        d = _dist_polilinha(X, Z, _suave(pontos))
        terra_ = np.maximum(terra_, np.clip(0.5 + (larg + ond * 1.3 - d) * 0.9, 0, 1))
    # terra pisada em volta da praça (mistura suave)
    terra_ = np.maximum(terra_, np.clip(0.5 - (praca - 1.2) * 0.6, 0, 1) * 0.9)
    lx, lz, lrx, lrz = LAGO
    lago = np.hypot((X - lx) / lrx, (Z - lz) / lrz)
    terra_ = np.where(lago < 1.12, 0, terra_)
    pedra_ = np.where(lago < 1.12, 0, pedra_)
    clara = g.ruido_ciclico(tam, 14, np.random.default_rng(3))
    clara = np.clip((clara - 0.5) * 4.0 + 0.5, 0, 1)
    escura = g.ruido_ciclico(tam, 20, np.random.default_rng(5))
    escura = np.clip((escura - 0.55) * 4.0 + 0.5, 0, 1)
    a = np.zeros((tam, tam, 4), np.uint8)
    a[..., 0] = (np.clip(pedra_, 0, 1) * 255).astype(np.uint8)
    a[..., 1] = (np.clip(terra_, 0, 1) * 255).astype(np.uint8)
    a[..., 2] = (clara * 255).astype(np.uint8)
    a[..., 3] = (escura * 255).astype(np.uint8)
    img = Image.fromarray(a, "RGBA")
    r, gg, b, al = img.split()
    r = r.filter(ImageFilter.GaussianBlur(0.8))
    gg = gg.filter(ImageFilter.GaussianBlur(1.0))
    b = b.filter(ImageFilter.GaussianBlur(1.2))
    al = al.filter(ImageFilter.GaussianBlur(1.2))
    return Image.merge("RGBA", (r, gg, b, al))


def textura_terra_vila(semente, tam=128):
    """Terra batida mais quente (laranja-avermelhada, como na referência)."""
    img = g.terra(semente, tam)
    a = np.array(img).astype(float)
    a[..., 0] *= 1.08
    a[..., 1] *= 0.92
    a[..., 2] *= 0.84
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def main():
    print("Gerando a Vila nova...")
    salvar(casa_larga(60, TELHA_VERMELHA), *C, "casa_larga_vermelha.png")
    salvar(casa_larga(61, TELHA), *C, "casa_larga_laranja.png")
    salvar(contornar(g.casa(62, TELHA_VERMELHA)), *C, "casa_vermelha.png")
    salvar(casa_larga(63, TELHA_VINHO), *C, "casa_larga_vinho.png")
    salvar(barraca_listrada("INT", "vidas = 3", cor("#d8403a"), cor("#a8282a")), *C, "barraca_int.png")
    salvar(barraca_listrada("STRING", 'nome = "Larissa"', cor("#3ea84a"), cor("#227a36")), *C, "barraca_string.png")
    salvar(barraca_listrada("FLOAT", "pi = 3.14", cor("#2e8ad8"), cor("#1e5aa8")), *C, "barraca_float.png")
    salvar(barraca_listrada("BOOLEAN", "feliz = true", cor("#f08a24"), cor("#b85a10")), *C, "barraca_boolean.png")
    salvar(g.folha_de_quadros([computador_retro(0), computador_retro(1)]), *C, "computador_retro.png")
    salvar(halo((90, 255, 150)), *C, "brilho_verde.png")
    salvar(halo((255, 190, 90)), *C, "brilho_quente.png")
    salvar(caixotes_empilhados(), *C, "caixotes_empilhados.png")
    salvar(poco(), *C, "poco.png")
    salvar(banco(), *C, "banco.png")
    salvar(lupinos(70, [cor("#ff6aa8"), cor("#ff8ac0"), cor("#e04a8a")]), *C, "lupinos_rosa.png")
    salvar(lupinos(71, [cor("#a070ff"), cor("#c79bff"), cor("#7a50d8")]), *C, "lupinos_roxo.png")
    salvar(margaridas(72, cor("#ffd166"), cor("#ffffff")), *C, "margaridas.png")
    salvar(margaridas(73, cor("#a8282a"), cor("#ffd166")), *C, "margaridas_amarelas.png")
    salvar(flores_campo(74, [cor("#ff5a8a"), cor("#ffd166"), cor("#c77dff"), cor("#ffffff")]), *C, "flores_campo_1.png")
    salvar(flores_campo(75, [cor("#ff8a4a"), cor("#ff6aa8"), cor("#7ad7f0"), cor("#ffffff")]), *C, "flores_campo_2.png")
    salvar(grama_alta(76), *C, "grama_alta_1.png")
    salvar(grama_alta(77, paleta=FOLHA_CLARA), *C, "grama_alta_2.png")
    salvar(montanhas_roxas(), "assets", "texturas", "ceu", "montanhas_roxas.png")
    T = ("assets", "texturas", "chao")
    salvar(textura_terra_vila(23), *T, "terra.png", mipmaps=True)
    salvar(mapa_vila_nova(), *T, "mapa_chao.png")
    print("Pronto!")


if __name__ == "__main__":
    main()
