#!/usr/bin/env python3
# ---------------------------------------------------------------------------
# FERRAMENTA: gera TODA a pixel art do cenário por código (pixel a pixel).
#
# Por que gerar por código e não desenhar à mão? Porque assim é fácil mudar
# uma cor da paleta ou o tamanho de uma árvore e gerar tudo de novo, sempre
# igual (o sorteio usa uma "semente" fixa).
#
# O estilo segue a personagem e as artes da Larissa: pixel art 16-bit,
# cores saturadas e quentes, CONTORNO ESCURO em volta de tudo e luz vindo
# de cima/esquerda (lado esquerdo mais claro, direito mais escuro).
#
# ESCALA: no jogo, 1 pixel destas imagens = 0,02 m (PIXEL_NO_MUNDO). A
# personagem usa 0,0095 m por pixel, mas cada "pixel da arte" dela tem ~2
# pixels da imagem, então os pixels aparecem do mesmo tamanho na tela.
#
# Saídas:
#   assets/sprites/cenario/*.png   árvores, arbustos, flores, pedras, casas,
#                                  barracas, placa, chaves { }, monitor...
#   assets/sprites/inimigos/bug.png       Bug (4 quadros lado a lado)
#   assets/sprites/itens/*.png            projétil, gema de XP, ícones da HUD
#   assets/texturas/chao/*.png            grama, paralelepípedo, terra e o
#                                         "mapa" que diz onde fica cada um
#   assets/texturas/ceu/ceu_por_do_sol.png  céu (panorama 360°) com silhueta
#
# Como rodar (na pasta do projeto; precisa de Pillow e numpy):
#   pip install pillow numpy
#   python3 scripts/ferramentas/gerar_pixel_art.py
# Depois abra o Godot (ou rode "godot --headless --import").
# ---------------------------------------------------------------------------
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
# Fontes pixel (sempre em tamanho nativo ou múltiplo da grade, sem suavização):
#   Press Start 2P  -> títulos curtos, grade de 8 px (tamanhos 8, 16, 24...)
#   Pixel Operator  -> textos corridos, grade de 16 px (16, 32...)
#   Pixel Operator 8 -> textos miúdos nas placas, grade de 8 px
FONTE_TITULO = os.path.join(RAIZ, "assets", "fontes", "PressStart2P-Regular.ttf")
FONTE_CORPO = os.path.join(RAIZ, "assets", "fontes", "PixelOperator.ttf")
FONTE_CORPO_8 = os.path.join(RAIZ, "assets", "fontes", "PixelOperator8.ttf")

# ============================ PALETA ============================
# Cores tiradas "de olho" das artes dela (Vila das Variáveis, Lago Loop,
# castelo no pôr do sol). Cada "rampa" vai do mais escuro ao mais claro.


def cor(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rampa(*hexas):
    return [cor(h) for h in hexas]


CONTORNO = cor("#26161f")            # marrom quase preto (igual ao da personagem)
FOLHA = rampa("#173f2c", "#22663a", "#3c9a3c", "#6cc644", "#b4e65a")
FOLHA_CLARA = rampa("#2d5220", "#4d8a26", "#80bb2e", "#b4dc44", "#ecf47a")
OUTONO = rampa("#6a2418", "#a63a22", "#e0662a", "#ffa040", "#ffd878")
ROSA = rampa("#6e2448", "#ae3f74", "#e06c9e", "#ffa0c4", "#ffd8e8")
PINHEIRO = rampa("#123632", "#1a5844", "#277e50", "#47a85a", "#86d672")
TRONCO = rampa("#33190f", "#5a321c", "#87532b", "#b07a3e")
PEDRA = rampa("#3a2e44", "#5e5070", "#86789a", "#b0a2b8", "#d8ccd6")
MADEIRA = rampa("#3a1e12", "#6b3a1e", "#9a5c2c", "#c8873e", "#e8b060")
REBOCO = rampa("#8a6a52", "#c9a47e", "#ecd2a4", "#fbecc8")
TELHA = rampa("#5e1c12", "#9a3018", "#d2522a", "#f08038", "#ffb060")
TELHA_VINHO = rampa("#4a1424", "#80243a", "#b63a4a", "#e2605a", "#ff9a7a")
VIDRO = rampa("#a05a1a", "#e8a030", "#ffd45a", "#fff2a0")    # janela acesa (quente)
METAL = rampa("#1b1b2f", "#2b2d48", "#43466a", "#646a94", "#9aa0c8")
BEGE = rampa("#6e6252", "#a89a80", "#d8ccb0", "#f4ecd6")
BUG = rampa("#4a0e1c", "#8e1c2c", "#d8343a", "#ff6a4a", "#ffb27a")

# Matriz de Bayer 4x4: deixa a passagem entre duas cores "quadriculada"
# (dithering), o truque clássico dos jogos 16-bit.
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def bayer(h, w):
    return np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]


# ============================ AJUDANTES ============================

def deslocar(m, dy, dx, vazio=0):
    """Igual ao np.roll, mas sem 'dar a volta': o que sai de um lado não
    aparece do outro (senão surgem riscos nas bordas da imagem)."""
    out = np.full_like(m, vazio)
    h, w = m.shape[:2]
    ys = slice(max(0, dy), min(h, h + dy)); yo = slice(max(0, -dy), min(h, h - dy))
    xs = slice(max(0, dx), min(w, w + dx)); xo = slice(max(0, -dx), min(w, w - dx))
    out[ys, xs] = m[yo, xo]
    return out


def nova(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def contornar(img, cor_contorno=CONTORNO, diagonais=True):
    """Pinta 1 pixel de contorno escuro em volta de tudo que não é transparente."""
    a = np.array(img)
    m = a[..., 3] > 0
    d = m.copy()
    vizinhos = [(0, 1), (0, -1), (1, 0), (-1, 0)]
    if diagonais:
        vizinhos += [(1, 1), (1, -1), (-1, 1), (-1, -1)]
    for dy, dx in vizinhos:
        d |= deslocar(m, dy, dx, False)
    borda = d & ~m
    a[borda] = (*cor_contorno, 255)
    return Image.fromarray(a)


def pintar_rampa(nivel, paleta):
    """Transforma uma matriz de 'níveis' (0..n-1) nas cores da rampa."""
    p = np.array(paleta, dtype=np.uint8)
    return p[np.clip(nivel, 0, len(paleta) - 1)]


def esferas(w, h, lista, paleta, ruido=0.0, semente=0, luz=(-0.6, -0.6, 0.55),
            linhas_cachos=True, oclusao=0.3):
    """Desenha um monte de 'bolhas' sombreadas (copa de árvore, arbusto, pedra).

    Cada bolha é uma esfera (cx, cy, raio). Para cada pixel o script descobre
    qual esfera está mais "na frente", calcula a luz nela e escolhe a cor da
    rampa (com dithering). Onde uma bolha encosta na de baixo, desenha uma
    linha mais escura: é isso que dá o visual de "cachos de folhas".
    """
    yy, xx = np.mgrid[0:h, 0:w] + 0.5
    melhor = np.full((h, w), -1e9)
    dona = np.full((h, w), -1)
    nx = np.zeros((h, w)); ny = np.zeros((h, w)); nz = np.zeros((h, w))
    for k, (cx, cy, r) in enumerate(lista):
        dx = (xx - cx) / r
        dy = (yy - cy) / r
        d2 = dx * dx + dy * dy
        dentro = d2 < 1.0
        alt = np.sqrt(np.clip(1.0 - d2, 0, 1))
        z = cy * 0.6 + alt * r          # bolhas mais baixas ficam na frente
        ganha = dentro & (z > melhor)
        melhor[ganha] = z[ganha]
        dona[ganha] = k
        nx[ganha] = dx[ganha]; ny[ganha] = dy[ganha]; nz[ganha] = alt[ganha]
    L = np.array(luz) / np.linalg.norm(luz)
    i = nx * L[0] + ny * L[1] + nz * L[2]
    t = np.clip(i * 0.55 + 0.42, 0, 1)
    # oclusão: quanto mais para baixo da forma, mais escuro
    linhas = np.where((dona >= 0).any(1))[0]
    if len(linhas):
        topo, fundo = linhas.min(), linhas.max()
        t = t - np.clip((yy - topo) / max(1, fundo - topo), 0, 1) ** 1.5 * oclusao
    rng = np.random.default_rng(semente)
    if ruido > 0:
        t = t + (rng.random((h, w)) - 0.5) * ruido
    n = len(paleta)
    nivel = np.floor(t * n + (bayer(h, w) - 0.5) * 0.5).astype(int)
    if linhas_cachos:
        # linha escura em cima da bolha que está NA FRENTE (embaixo dela)
        abaixo = deslocar(dona, -1, 0, -1)
        z_abaixo = deslocar(melhor, -1, 0, -1e9)
        corte = (dona >= 0) & (abaixo >= 0) & (abaixo != dona) & (z_abaixo > melhor)
        nivel[corte] -= 2
        abaixo2 = deslocar(dona, -2, 0, -1)
        corte2 = (dona >= 0) & (abaixo2 >= 0) & (abaixo2 != dona) & (deslocar(melhor, -2, 0, -1e9) > melhor)
        nivel[corte2 & ~corte] -= 1
    rgb = pintar_rampa(nivel, paleta)
    a = np.zeros((h, w, 4), np.uint8)
    a[..., :3] = rgb
    a[..., 3] = np.where(dona >= 0, 255, 0)
    return Image.fromarray(a), dona


def colar(base, por_cima, x=0, y=0):
    base.alpha_composite(por_cima, (x, y))
    return base


def salvar(img, *caminho, mipmaps=False):
    destino = os.path.join(RAIZ, *caminho)
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    img.save(destino)
    escrever_import(destino, mipmaps)
    print("  ", os.path.relpath(destino, RAIZ), img.size)


def escrever_import(destino, mipmaps):
    """Cria o .import (configuração de importação do Godot) se ainda não existir.

    compress/mode=0 (Lossless) e detect_3d/compress_to=0: a imagem NUNCA é
    comprimida para a placa de vídeo. Isso deixaria a pixel art borrada e
    não funcionaria em todo navegador de celular.
    mipmaps: só no chão (versões menores da textura para longe não 'chiar').
    """
    arquivo = destino + ".import"
    if os.path.exists(arquivo):
        return
    with open(arquivo, "w") as f:
        f.write("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n"
                "[params]\n\ncompress/mode=0\n"
                "mipmaps/generate=%s\nprocess/fix_alpha_border=true\n"
                "detect_3d/compress_to=0\n" % ("true" if mipmaps else "false"))


def fonte(tamanho=16, estilo="corpo"):
    """Carrega a fonte pixel no tamanho da grade (sem fração).

    estilo="titulo" usa Press Start 2P (grade 8). estilo="corpo" usa
    Pixel Operator (grade 16); se o tamanho for 8, usa a variante
    Pixel Operator 8, desenhada exatamente nessa grade.
    """
    if estilo == "titulo":
        caminho = FONTE_TITULO
    elif tamanho <= 8:
        caminho = FONTE_CORPO_8
        tamanho = 8
    else:
        caminho = FONTE_CORPO
    return ImageFont.truetype(caminho, tamanho)


def texto_pixel(texto, tamanho=16, cor_texto=(255, 255, 255), estilo="corpo"):
    """Escreve um texto SEM suavização (cada pixel é aceso ou apagado)."""
    f = fonte(tamanho, estilo)
    caixa = f.getbbox(texto)
    w, h = caixa[2] - caixa[0] + 2, caixa[3] - caixa[1] + 2
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    d.fontmode = "1"
    d.text((1 - caixa[0], 1 - caixa[1]), texto, font=f, fill=(*cor_texto, 255))
    return img


def com_sombra(img, cor_sombra=CONTORNO):
    """Texto com 1 pixel de 'sombra' embaixo e à direita (fica legível)."""
    w, h = img.size
    out = nova(w + 1, h + 1)
    a = np.array(img)
    s = np.zeros_like(a)
    s[a[..., 3] > 0] = (*cor_sombra, 255)
    out.alpha_composite(Image.fromarray(s), (1, 1))
    out.alpha_composite(img, (0, 0))
    return out


def tronco(img, cx, y_topo, y_base, larg_base, larg_topo, raizes=True):
    """Tronco afinando para cima, com casca listrada e luz da esquerda."""
    a = np.array(img)
    for y in range(y_topo, y_base + 1):
        f = (y - y_topo) / max(1, (y_base - y_topo))
        larg = larg_topo + (larg_base - larg_topo) * f ** 2
        if raizes and y > y_base - 5:
            larg += (y - (y_base - 5)) * 2.2
        x0 = int(round(cx - larg / 2)); x1 = int(round(cx + larg / 2))
        for x in range(x0, x1 + 1):
            u = (x - x0) / max(1, x1 - x0)       # 0 = esquerda (claro), 1 = direita
            n = 3 if u < 0.25 else 2 if u < 0.6 else 1 if u < 0.85 else 0
            if (x * 7 + y // 3 * 5) % 11 == 0 and n > 0:   # risquinhos da casca
                n -= 1
            a[y, x] = (*TRONCO[n], 255)
    return Image.fromarray(a)


def sombra_sob_copa(img, mascara_copa, linhas=6):
    """Escurece o tronco logo abaixo da copa (a copa faz sombra nele)."""
    a = np.array(img)
    h, w = mascara_copa.shape
    b = bayer(h, w)
    for x in range(w):
        col = np.where(mascara_copa[:, x])[0]
        if len(col) == 0:
            continue
        fim = col.max()
        for k in range(1, linhas + 1):
            y = fim + k
            if y < h and a[y, x, 3] > 0 and not mascara_copa[y, x]:
                if b[y, x] < 1.0 - k / (linhas + 1):
                    a[y, x, :3] = (a[y, x, :3] * 0.55).astype(np.uint8)
    return Image.fromarray(a)


# ============================ NATUREZA ============================

def textura_folhas(img, paleta, rng, quantidade, area=None):
    """Espalha 'folhinhas' (3x2 pixels: claro em cima, escuro embaixo) por cima
    da copa. É o que tira a cara de 'bolha lisa' e deixa com cara de folhagem."""
    a = np.array(img)
    indice = {tuple(c): i for i, c in enumerate(paleta)}
    h, w = a.shape[:2]
    for _ in range(quantidade):
        x = rng.randrange(1, w - 2); y = rng.randrange(1, h - 2)
        if area is not None and not area[y, x]:
            continue
        k = indice.get(tuple(a[y, x, :3]))
        if k is None or a[y, x, 3] == 0:
            continue
        claro = paleta[min(len(paleta) - 1, k + 1)]
        escuro = paleta[max(0, k - 1)]
        for dx, dy, c in [(0, 0, claro), (1, 0, claro), (-1, 1, claro), (0, 1, paleta[k]),
                          (1, 1, escuro), (0, 2, escuro)]:
            xx, yy = x + dx, y + dy
            if 0 <= xx < w and 0 <= yy < h and a[yy, xx, 3] and tuple(a[yy, xx, :3]) in indice:
                a[yy, xx, :3] = c
    return Image.fromarray(a)


def arvore_redonda(paleta, semente, w=132, h=184, flores=None):
    rng = random.Random(semente)
    img = nova(w, h)
    cx = w / 2
    img = tronco(img, cx, 96, h - 4, 18, 11)
    # galhinhos saindo do tronco
    d = ImageDraw.Draw(img)
    d.line([(cx - 2, 124), (cx - 16, 108)], fill=(*TRONCO[1], 255), width=4)
    d.line([(cx + 2, 116), (cx + 15, 102)], fill=(*TRONCO[1], 255), width=4)
    bolhas = []
    # bolhas grandes no miolo...
    centros = [(0, -56, 24), (-24, -40, 24), (24, -40, 24), (-36, -12, 22), (36, -12, 22),
               (-14, -18, 26), (14, -18, 26), (0, -34, 26), (0, 2, 22), (-26, 8, 18),
               (26, 8, 18)]
    for dx, dy, r in centros:
        bolhas.append((cx + dx + rng.uniform(-4, 4), 98 + dy + rng.uniform(-4, 4),
                       r * rng.uniform(0.85, 1.05)))
    # ...e várias bolhinhas na beirada, para o contorno ficar "rendado"
    for k in range(22):
        ang = math.pi * (1.05 + 0.9 * k / 21) if k < 22 else 0
        ang = -math.pi + k / 21 * math.pi * 1.25 - 0.12
        rx, ry = 54, 58
        bx = cx + math.cos(ang) * rx * rng.uniform(0.9, 1.0)
        by = 74 + math.sin(ang) * ry * rng.uniform(0.85, 1.0)
        if by > 112:
            by = 112
        bolhas.append((bx, by, rng.uniform(8, 12)))
    copa, dona = esferas(w, h, bolhas, paleta, ruido=0.12, semente=semente, oclusao=0.35)
    copa = textura_folhas(copa, paleta, rng, 420)
    copa_arr = np.array(copa)
    if flores:
        for _ in range(30):
            x = rng.randrange(8, w - 8); y = rng.randrange(16, 120)
            if copa_arr[y, x, 3] and copa_arr[y + 1, x + 1, 3] and copa_arr[y - 1, x, 3]:
                c1, c2 = flores
                for ddx, ddy, c in [(0, -1, c2), (-1, 0, c1), (0, 0, c2), (1, 0, c1), (0, 1, c1)]:
                    copa_arr[y + ddy, x + ddx, :3] = c
    copa = Image.fromarray(copa_arr)
    img = sombra_sob_copa(img, dona >= 0)
    img.alpha_composite(copa)
    return contornar(img)


def pinheiro(semente, w=104, h=200):
    rng = random.Random(semente)
    img = nova(w, h)
    cx = w / 2
    img = tronco(img, cx, h - 34, h - 4, 14, 10)
    a = np.array(img)
    b = bayer(h, w)
    camadas = 5
    topo = 6
    base_copa = h - 26
    altura_camada = (base_copa - topo) / (camadas - 0.8)
    copa = np.zeros((h, w), bool)
    nivel = np.zeros((h, w), int)
    for c in range(camadas):
        y0 = topo + c * altura_camada * 0.8
        y1 = y0 + altura_camada * 1.25
        meia_base = 14 + c * 9 + rng.uniform(-1, 1)
        for y in range(int(y0), min(int(y1) + 1, h)):
            f = (y - y0) / (y1 - y0)
            meia = 2 + meia_base * f
            # franjinha irregular na borda de baixo de cada camada
            for x in range(int(cx - meia) - 1, int(cx + meia) + 2):
                if x < 0 or x >= w:
                    continue
                dentro = abs(x + 0.5 - cx) <= meia
                if y > y1 - 4:
                    dentro = dentro and ((x * 3 + c) % 5 < 3 or y < y1 - 2)
                if not dentro:
                    continue
                u = (x + 0.5 - cx) / max(1, meia)    # -1 esquerda, +1 direita
                t = 0.62 - u * 0.42 - f * 0.18
                if y > y1 - 5:
                    t -= 0.15
                n = int(np.floor(t * len(PINHEIRO) + (b[y, x] - 0.5) * 0.9))
                if copa[y, x] and nivel[y, x] < n - 9:
                    pass
                copa[y, x] = True
                # a camada de cima faz sombra nos primeiros pixels da de baixo
                nivel[y, x] = n - (1 if (c > 0 and f < 0.12) else 0)
    rgb = pintar_rampa(nivel, PINHEIRO)
    a[copa, :3] = rgb[copa]
    a[copa, 3] = 255
    img = Image.fromarray(a)
    # brilhos
    for _ in range(40):
        x = rng.randrange(2, w - 2); y = rng.randrange(6, base_copa)
        if a[y, x, 3] and x < cx:
            a[y, x, :3] = PINHEIRO[-1]
    img = Image.fromarray(a)
    return contornar(img)


def arbusto(paleta, semente, w=64, h=44, enfeite=None):
    rng = random.Random(semente)
    bolhas = [(16, 28, 14), (32, 22, 17), (48, 28, 14), (24, 32, 12), (42, 33, 12)]
    bolhas = [(x + rng.uniform(-2, 2), y + rng.uniform(-2, 2), r) for x, y, r in bolhas]
    img, _ = esferas(w, h, bolhas, paleta, ruido=0.2, semente=semente)
    a = np.array(img)
    a[h - 3:, :, 3] = 0            # base reta
    if enfeite:
        for _ in range(9):
            x = rng.randrange(8, w - 9); y = rng.randrange(10, h - 10)
            if a[y, x, 3] and a[y + 1, x + 1, 3]:
                for ddx, ddy in [(0, 0), (1, 0), (0, 1), (1, 1)]:
                    a[y + ddy, x + ddx, :3] = enfeite[0]
                a[y, x, :3] = enfeite[1]
    return contornar(Image.fromarray(a))


def flores(semente, cores, w=36, h=34):
    rng = random.Random(semente)
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    # folhas compridas na base
    for x0, incl in ((3, -2), (11, 1), (20, -1), (27, 2)):
        d.polygon([(x0, h - 1), (x0 + 3 + incl, h - 13), (x0 + 6, h - 1)], fill=(*FOLHA[3], 255))
        d.line([(x0 + 3, h - 11), (x0 + 3, h - 2)], fill=(*FOLHA[1], 255))
        d.point((x0 + 2, h - 6), fill=(*FOLHA[4], 255))
    a = np.array(img)
    pontos = [(7, 10), (17, 6), (27, 11), (12, 17), (23, 18)]
    for i, (x, y) in enumerate(pontos):
        x += rng.randrange(-1, 2); y += rng.randrange(-1, 2)
        for yy in range(y + 3, h - 4):        # caule
            a[yy, x] = (*FOLHA[2], 255)
        c = cores[i % len(cores)]
        claro = tuple(min(255, int(v * 1.2 + 40)) for v in c)
        escuro = tuple(int(v * 0.65) for v in c)
        # flor de 5x5: pétalas em cruz com miolo amarelo
        for dx in range(-2, 3):
            for dy in range(-2, 3):
                if abs(dx) + abs(dy) <= 2 and not (abs(dx) == 2 and dy != 0) and not (abs(dy) == 2 and dx != 0):
                    cc = claro if (dx < 0 or dy < 0) else escuro if (dx > 0 and dy > 0) else c
                    a[y + dy, x + dx] = (*cc, 255)
        for dx, dy in [(-1, -1), (1, -1), (-1, 1), (1, 1)]:
            a[y + dy, x + dx] = (*c, 255)
        a[y, x] = (255, 214, 64, 255)
    return contornar(Image.fromarray(a))


def tufo(semente, w=24, h=18):
    rng = random.Random(semente)
    a = np.zeros((h, w, 4), np.uint8)
    for k in range(9):
        x = 3 + k * 2 + rng.randrange(0, 2)
        alt = rng.randrange(6, h - 2)
        inclina = rng.choice([-1, 0, 1])
        for i in range(alt):
            y = h - 1 - i
            xx = int(x + inclina * i / alt * 3)
            n = 1 if i < alt * 0.4 else 2 if i < alt * 0.8 else 3
            a[y, xx] = (*FOLHA[n + (1 if k % 3 == 0 else 0)], 255)
    return contornar(Image.fromarray(a))


def pedra(semente, w=46, h=32, musgo=True):
    rng = random.Random(semente)
    bolhas = [(w * 0.36, h * 0.62, h * 0.48), (w * 0.62, h * 0.66, h * 0.42),
              (w * 0.5, h * 0.5, h * 0.4)]
    bolhas = [(x + rng.uniform(-2, 2), y, r * rng.uniform(0.9, 1.1)) for x, y, r in bolhas]
    img, dona = esferas(w, h, bolhas, PEDRA, ruido=0.08, semente=semente, linhas_cachos=False)
    a = np.array(img)
    a[h - 2:, :, 3] = 0
    if musgo:
        # musguinho verde em cima
        for x in range(w):
            col = np.where(a[:, x, 3] > 0)[0]
            if len(col) and rng.random() < 0.7:
                y = col.min()
                a[y:y + rng.randrange(1, 3), x, :3] = FOLHA[3 if x < w / 2 else 2]
    # rachadura
    x = int(w * 0.55); y = int(h * 0.45)
    for i in range(5):
        if a[y + i, x + (i // 2), 3]:
            a[y + i, x + (i // 2), :3] = PEDRA[0]
    return contornar(Image.fromarray(a))


# ============================ VILA ============================

def retangulo(d, x0, y0, x1, y1, c):
    d.rectangle([x0, y0, x1, y1], fill=(*c, 255))


def tabuas_verticais(d, x0, y0, x1, y1, paleta, larg=6):
    """Madeira em tábuas: cada tábua com luz à esquerda e risco escuro."""
    x = x0
    i = 0
    while x <= x1:
        xf = min(x1, x + larg - 1)
        retangulo(d, x, y0, xf, y1, paleta[2 + (i % 2)])
        retangulo(d, x, y0, x, y1, paleta[3])
        retangulo(d, xf, y0, xf, y1, paleta[1])
        x += larg
        i += 1


def tabuas_horizontais(d, x0, y0, x1, y1, paleta, alt=7):
    y = y0
    i = 0
    while y <= y1:
        yf = min(y1, y + alt - 1)
        retangulo(d, x0, y, x1, yf, paleta[2 + (i % 2)])
        retangulo(d, x0, y, x1, y, paleta[3])
        retangulo(d, x0, yf, x1, yf, paleta[1])
        # pregos
        d.point([(x0 + 3, y + 3), (x1 - 3, y + 3)], fill=(*CONTORNO, 255))
        y += alt
        i += 1


def janela(d, x0, y0, w, h, acesa=True, floreira=True):
    retangulo(d, x0 - 2, y0 - 2, x0 + w + 1, y0 + h + 1, MADEIRA[1])
    vidro = VIDRO if acesa else rampa("#2a3a5a", "#3e5a80", "#6a8ab0", "#a8c8e0")
    for yy in range(h):
        for xx in range(w):
            t = 1.0 - (yy / h) * 0.7 - (xx / w) * 0.3
            n = 3 if t > 0.75 else 2 if t > 0.45 else 1
            d.point((x0 + xx, y0 + yy), fill=(*vidro[n], 255))
    retangulo(d, x0 + w // 2 - 1, y0, x0 + w // 2, y0 + h - 1, MADEIRA[1])
    retangulo(d, x0, y0 + h // 2 - 1, x0 + w - 1, y0 + h // 2, MADEIRA[1])
    if floreira:
        retangulo(d, x0 - 3, y0 + h + 2, x0 + w + 2, y0 + h + 6, MADEIRA[2])
        retangulo(d, x0 - 3, y0 + h + 6, x0 + w + 2, y0 + h + 6, MADEIRA[0])
        for i in range(0, w + 4, 3):
            c = [cor("#ff5a6a"), cor("#ffd166"), cor("#ff8ac0")][i % 3]
            d.point([(x0 - 2 + i, y0 + h + 1), (x0 - 1 + i, y0 + h)], fill=(*c, 255))
            d.point((x0 - 1 + i, y0 + h + 1), fill=(*FOLHA[3], 255))


def telhado_triangulo(a, x_esq, x_dir, y_base, y_topo, paleta, espessura=16):
    """Duas 'faixas' de telhas inclinadas formando um bico (frente da casa)."""
    h, w = a.shape[:2]
    cx = (x_esq + x_dir) / 2
    meia = (x_dir - x_esq) / 2
    b = bayer(h, w)
    for y in range(int(y_topo), int(y_base) + 1):
        f = (y - y_topo) / (y_base - y_topo)
        borda = meia * f
        for x in range(int(cx - borda) - 1, int(cx + borda) + 2):
            if x < 0 or x >= w:
                continue
            dist_lado = borda - abs(x + 0.5 - cx)
            if dist_lado < 0:
                continue
            if dist_lado * (y_base - y_topo) / max(1, meia) > espessura * 1.4 and y < y_base - 4:
                continue      # miolo do triângulo: fica para a parede
            esquerda = x < cx
            # fileiras de telhas: risco escuro a cada 6 pixels na diagonal
            linha = int((y + (abs(x - cx) * 0.5)) / 6)
            n = 3 if esquerda else 2
            if int(y + abs(x - cx) * 0.5) % 6 == 0:
                n -= 2
            elif (int(x) + linha * 3) % 9 == 0:
                n -= 1
            if y > y_base - 3:
                n = 0
            if b[y, x] > 0.85 and n < len(paleta) - 1 and esquerda:
                n += 1
            a[y, x] = (*paleta[max(0, n)], 255)


def casa(semente, paleta_telhado, w=204, h=262):
    rng = random.Random(semente)
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    viga = MADEIRA[1]
    # térreo (parede e vigas)
    retangulo(d, 22, 150, w - 23, h - 4, REBOCO[2])
    # andar de cima (um pouco mais largo, "balanço" das casas antigas)
    retangulo(d, 14, 96, w - 15, 150, REBOCO[2])
    # sombreado da parede (direita mais escura)
    a = np.array(img)
    b = bayer(h, w)
    for y in range(96, h - 3):
        for x in range(14, w - 14):
            if a[y, x, 3]:
                u = (x - 14) / (w - 28)
                if u > 0.72 and b[y, x] < (u - 0.72) * 4:
                    a[y, x, :3] = REBOCO[1]
                if u < 0.15 and b[y, x] < (0.15 - u) * 5:
                    a[y, x, :3] = REBOCO[3]
    img = Image.fromarray(a)
    d = ImageDraw.Draw(img)
    # vigas de madeira (enxaimel)
    for x0, y0, x1, y1 in [(14, 96, w - 15, 100), (14, 146, w - 15, 152), (22, h - 8, w - 23, h - 4)]:
        retangulo(d, x0, y0, x1, y1, viga)
    for x in [14, 58, w // 2 - 2, w - 62, w - 19]:
        retangulo(d, x, 96, x + 4, 150, viga)
    for x in [22, w - 27]:
        retangulo(d, x, 150, x + 4, h - 4, viga)
    d.line([(18, 148), (56, 100)], fill=(*viga, 255), width=4)
    d.line([(w - 19, 148), (w - 60, 100)], fill=(*viga, 255), width=4)
    # janelas de cima e de baixo
    janela(d, 70, 108, 22, 26)
    janela(d, w - 92, 108, 22, 26)
    janela(d, 38, 176, 22, 24)
    janela(d, w - 60, 176, 22, 24)
    # porta em arco
    px0, px1 = w // 2 - 15, w // 2 + 14
    retangulo(d, px0 - 3, 172, px1 + 3, h - 5, MADEIRA[0])
    tabuas_verticais(d, px0, 176, px1, h - 6, MADEIRA, larg=6)
    d.ellipse([px0 - 3, 162, px1 + 3, 190], fill=(*MADEIRA[0], 255))
    d.ellipse([px0, 165, px1, 190], fill=(*MADEIRA[2], 255))
    tabuas_verticais(d, px0, 178, px1, h - 6, MADEIRA, larg=6)
    d.point([(px1 - 5, 215), (px1 - 5, 216)], fill=(*VIDRO[2], 255))   # maçaneta
    # telhado
    a = np.array(img)
    # parede do triângulo (empena) com viga e janelinha redonda
    tri = Image.new("RGBA", (w, h))
    td = ImageDraw.Draw(tri)
    td.polygon([(w / 2, 14), (12, 100), (w - 13, 100)], fill=(*REBOCO[2], 255))
    td.line([(w / 2, 20), (w / 2, 98)], fill=(*viga, 255), width=4)
    td.line([(40, 96), (w / 2, 54)], fill=(*viga, 255), width=3)
    td.line([(w - 41, 96), (w / 2, 54)], fill=(*viga, 255), width=3)
    td.ellipse([w / 2 - 11, 58, w / 2 + 11, 80], fill=(*viga, 255))
    td.ellipse([w / 2 - 8, 61, w / 2 + 8, 77], fill=(*VIDRO[2], 255))
    td.ellipse([w / 2 - 8, 61, w / 2 + 2, 70], fill=(*VIDRO[3], 255))
    a2 = np.array(tri)
    m = a2[..., 3] > 0
    a[m] = a2[m]
    telhado_triangulo(a, 0, w - 1, 104, 2, paleta_telhado, espessura=17)
    img = Image.fromarray(a)
    d = ImageDraw.Draw(img)
    # chaminé de pedra (à direita, saindo do telhado)
    cx0 = w - 58
    retangulo(d, cx0, 14, cx0 + 16, 48, PEDRA[2])
    for yy in range(14, 48, 5):
        off = 0 if (yy // 5) % 2 else 4
        for xx in range(cx0 + off, cx0 + 16, 8):
            d.line([(xx, yy), (xx, yy + 4)], fill=(*PEDRA[1], 255))
        d.line([(cx0, yy), (cx0 + 16, yy)], fill=(*PEDRA[1], 255))
    retangulo(d, cx0 - 2, 10, cx0 + 18, 14, PEDRA[3])
    retangulo(d, cx0 + 11, 15, cx0 + 16, 47, PEDRA[0])
    # base de pedra no chão
    for x in range(22, w - 22, 9):
        retangulo(d, x, h - 9, x + 7, h - 5, PEDRA[2 if (x // 9) % 2 else 1])
    return contornar(img)


ITENS_BARRACA = {
    "INT": "jarros",       # potes com números
    "STRING": "pergaminhos",
    "FLOAT": "pocoes",
    "BOOLEAN": "lampadas",
}


def toldo(a, x0, x1, y0, y1, cor_base, listra=12):
    """Toldo listrado com a borda de baixo em 'ondinhas' (como nas artes)."""
    h, w = a.shape[:2]
    clara = tuple(min(255, int(v * 1.15 + 25)) for v in cor_base)
    escura = tuple(int(v * 0.7) for v in cor_base)
    muito_escura = tuple(int(v * 0.45) for v in cor_base)
    for y in range(y0, y1 + 1):
        f = (y - y0) / (y1 - y0)
        recuo = int((1 - f) * 8)
        for x in range(x0 + recuo, x1 - recuo + 1):
            faixa = ((x - x0) // listra) % 2
            c = cor_base if faixa == 0 else clara
            if f < 0.18:
                c = clara if faixa == 0 else (255, 240, 220)
            if f > 0.85:
                c = escura
            a[y, x] = (*c, 255)
    # ondinhas (meio círculo embaixo de cada listra)
    for i, xc in enumerate(range(x0 + listra // 2, x1, listra)):
        for dy in range(0, listra // 2 + 1):
            for dx in range(-listra // 2, listra // 2 + 1):
                if dx * dx + dy * dy * 2.2 <= (listra / 2) ** 2:
                    x, y = xc + dx, y1 + dy
                    if 0 <= x < w and y < h:
                        c = cor_base if i % 2 == 0 else clara
                        if dy > listra / 2 - 3:
                            c = escura
                        a[y, x] = (*c, 255)
    # sombra do toldo dentro da barraca
    return muito_escura


def barraca(nome, valor, cor_toldo, cor_titulo, w=176, h=170):
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    # fundo escuro (dentro da barraca) com prateleiras
    retangulo(d, 14, 54, w - 15, 118, cor("#3a2218"))
    for yy in (74, 96):
        retangulo(d, 14, yy, w - 15, yy + 2, MADEIRA[2])
        retangulo(d, 14, yy + 3, w - 15, yy + 3, MADEIRA[0])
    rng = random.Random(hash(nome) % 1000)
    cores_pote = [cor("#ff6a4a"), cor("#ffd166"), cor("#7ad7f0"), cor("#9b6bff"), cor("#6cc644")]
    for yy in (74, 96):
        x = 18
        while x < w - 24:
            c = rng.choice(cores_pote)
            alt = rng.randrange(8, 14)
            larg = rng.randrange(6, 10)
            retangulo(d, x, yy - alt, x + larg, yy - 1, c)
            retangulo(d, x, yy - alt, x, yy - 1, tuple(min(255, v + 60) for v in c))
            retangulo(d, x + 1, yy - alt - 2, x + larg - 1, yy - alt - 1, MADEIRA[1])
            x += larg + rng.randrange(3, 7)
    # postes
    for x in (8, w - 15):
        retangulo(d, x, 36, x + 6, h - 3, MADEIRA[2])
        retangulo(d, x, 36, x + 1, h - 3, MADEIRA[3])
        retangulo(d, x + 5, 36, x + 6, h - 3, MADEIRA[1])
    # balcão de tábuas
    retangulo(d, 4, 118, w - 5, 124, MADEIRA[4])
    retangulo(d, 4, 124, w - 5, 125, MADEIRA[1])
    tabuas_horizontais(d, 8, 126, w - 9, h - 3, MADEIRA, alt=8)
    # coisas em cima do balcão, conforme o tipo
    tipo = ITENS_BARRACA.get(nome, "jarros")
    for i, x in enumerate(range(16, w - 20, 22)):
        c = cores_pote[(i + len(nome)) % len(cores_pote)]
        claro = tuple(min(255, v + 70) for v in c)
        escuro = tuple(int(v * 0.6) for v in c)
        if tipo == "pocoes":     # garrafinha redonda com gargalo
            d.ellipse([x, 104, x + 12, 117], fill=(*c, 255))
            retangulo(d, x + 4, 98, x + 8, 104, cor("#cfe8f0"))
            retangulo(d, x + 4, 96, x + 8, 97, MADEIRA[2])
            d.point([(x + 3, 107), (x + 3, 108), (x + 4, 107)], fill=(*claro, 255))
            retangulo(d, x + 9, 110, x + 10, 114, escuro)
        elif tipo == "pergaminhos":
            retangulo(d, x, 108, x + 14, 117, cor("#f3e0b5"))
            retangulo(d, x, 108, x + 2, 117, cor("#d8b880"))
            retangulo(d, x + 12, 108, x + 14, 117, cor("#d8b880"))
            retangulo(d, x + 4, 111, x + 10, 111, cor("#9a7a50"))
            retangulo(d, x + 4, 114, x + 9, 114, cor("#9a7a50"))
        elif tipo == "lampadas":  # verdadeiro/falso: lâmpada acesa e apagada
            acesa = i % 2 == 0
            cc = cor("#ffe066") if acesa else cor("#8a8aa0")
            d.ellipse([x + 1, 100, x + 12, 111], fill=(*cc, 255))
            retangulo(d, x + 4, 111, x + 9, 117, cor("#9aa0b0"))
            if acesa:
                d.point([(x + 4, 103), (x + 4, 104), (x + 5, 103)], fill=(255, 255, 230, 255))
        else:                    # jarros com tampa
            retangulo(d, x + 1, 103, x + 13, 117, c)
            retangulo(d, x, 100, x + 14, 103, MADEIRA[2])
            retangulo(d, x + 2, 106, x + 3, 114, claro)
            retangulo(d, x + 11, 105, x + 12, 116, escuro)
    a = np.array(img)
    # toldo por cima de tudo
    toldo(a, 2, w - 3, 14, 46, cor_toldo)
    img = Image.fromarray(a)
    d = ImageDraw.Draw(img)
    # placa pendurada embaixo do toldo (pergaminho com o tipo e o valor)
    pl_x0, pl_x1, pl_y0, pl_y1 = 26, w - 27, 58, 92
    d.line([(pl_x0 + 10, 50), (pl_x0 + 10, pl_y0)], fill=(*CONTORNO, 255))
    d.line([(pl_x1 - 10, 50), (pl_x1 - 10, pl_y0)], fill=(*CONTORNO, 255))
    retangulo(d, pl_x0 - 1, pl_y0 - 1, pl_x1 + 1, pl_y1 + 1, MADEIRA[1])
    retangulo(d, pl_x0, pl_y0, pl_x1, pl_y1, cor("#f6e4bc"))
    retangulo(d, pl_x0, pl_y1 - 2, pl_x1, pl_y1, cor("#dcc08a"))
    retangulo(d, pl_x0, pl_y0, pl_x1, pl_y0, cor("#fff6dc"))
    t1 = com_sombra(texto_pixel(nome, 16, cor_titulo, estilo="titulo"), cor("#c8a070"))
    img.alpha_composite(t1, ((w - t1.width) // 2, pl_y0 + 3))
    t2 = texto_pixel(valor, 16, cor("#5a3420"), estilo="corpo")
    img.alpha_composite(t2, ((w - t2.width) // 2, pl_y0 + 4 + t1.height))
    return contornar(img)


def placa_vila(w=196, h=98):
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    for x in (24, w - 30):
        retangulo(d, x, 30, x + 6, h - 2, MADEIRA[2])
        retangulo(d, x, 30, x + 1, h - 2, MADEIRA[3])
        retangulo(d, x + 5, 30, x + 6, h - 2, MADEIRA[1])
    retangulo(d, 3, 6, w - 4, 58, MADEIRA[1])
    tabuas_horizontais(d, 5, 8, w - 6, 56, MADEIRA, alt=10)
    t1 = com_sombra(texto_pixel("Vila das", 16, cor("#fff2c8"), estilo="titulo"))
    t2 = com_sombra(texto_pixel("Variáveis", 16, cor("#fff2c8"), estilo="titulo"))
    img.alpha_composite(t1, ((w - t1.width) // 2, 11))
    img.alpha_composite(t2, ((w - t2.width) // 2, 13 + t1.height))
    # graminha no pé dos postes
    for x0 in (18, w - 36):
        for i in range(0, 18, 2):
            d.line([(x0 + i, h - 1), (x0 + i + (i % 3) - 1, h - 6 - (i * 7) % 5)], fill=(*FOLHA[3], 255))
    return contornar(img)


def barril(w=32, h=40):
    img = nova(w, h)
    a = np.array(img)
    for y in range(4, h - 1):
        bojo = 1.5 * math.sin(math.pi * (y - 4) / (h - 5))
        x0 = int(4 - bojo); x1 = int(w - 5 + bojo)
        for x in range(x0, x1 + 1):
            u = (x - x0) / (x1 - x0)
            n = 4 if u < 0.2 else 3 if u < 0.45 else 2 if u < 0.75 else 1
            if (x - x0) % 6 == 0:
                n = max(0, n - 1)
            a[y, x] = (*MADEIRA[n], 255)
    img = Image.fromarray(a)
    d = ImageDraw.Draw(img)
    for y in (9, h - 9):
        retangulo(d, 3, y, w - 4, y + 2, METAL[2])
        retangulo(d, 3, y, 10, y, METAL[4])
    d.ellipse([4, 1, w - 5, 8], fill=(*MADEIRA[3], 255))
    d.ellipse([7, 3, w - 8, 7], fill=(*MADEIRA[2], 255))
    return contornar(img)


def caixote(w=36, h=32):
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    tabuas_horizontais(d, 2, 2, w - 3, h - 2, MADEIRA, alt=7)
    retangulo(d, 2, 2, 5, h - 2, MADEIRA[1])
    retangulo(d, w - 6, 2, w - 3, h - 2, MADEIRA[1])
    d.line([(6, h - 3), (w - 7, 3)], fill=(*MADEIRA[1], 255), width=3)
    # maçãs em cima
    for x in (8, 15, 22):
        d.ellipse([x, -1, x + 7, 6], fill=(*cor("#e8342c"), 255))
        d.point((x + 2, 1), fill=(255, 170, 150, 255))
    img2 = nova(w, h + 5)
    img2.alpha_composite(img, (0, 5))
    return contornar(img2)


def lampiao(w=24, h=112):
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    retangulo(d, 10, 26, 13, h - 3, METAL[1])
    retangulo(d, 10, 26, 10, h - 3, METAL[3])
    retangulo(d, 6, h - 6, 17, h - 2, METAL[1])
    retangulo(d, 4, 4, 19, 6, METAL[1])
    retangulo(d, 6, 7, 17, 24, VIDRO[2])
    retangulo(d, 7, 8, 10, 20, VIDRO[3])
    retangulo(d, 14, 8, 16, 23, VIDRO[1])
    retangulo(d, 11, 7, 12, 24, METAL[1])
    retangulo(d, 5, 24, 18, 26, METAL[1])
    d.polygon([(4, 4), (12, 0), (19, 4)], fill=(*METAL[2], 255))
    return contornar(img)


# ============================ TECNOLOGIA ============================

def rampa_de(c):
    return [tuple(int(v * 0.35) for v in c), tuple(int(v * 0.65) for v in c), c,
            tuple(min(255, int(v * 0.6 + 110)) for v in c), tuple(min(255, int(v * 0.3 + 190)) for v in c)]


def simbolo(texto, cor_base, escala=4):
    """Símbolos de código gigantes ({ }, </>, ...) com brilho e contorno grosso."""
    base = texto_pixel(texto, 16, estilo="corpo")
    m = np.array(base)[..., 3] > 0
    m = np.kron(m, np.ones((escala, escala), bool))
    h, w = m.shape
    pad = 4
    M = np.zeros((h + pad * 2, w + pad * 2), bool)
    M[pad:pad + h, pad:pad + w] = m
    H, W = M.shape
    r = rampa_de(cor_base)
    nivel = np.zeros((H, W), int)
    ys = np.arange(H)[:, None] * np.ones((1, W))
    t = 1.0 - (ys - pad) / h
    nivel[:] = np.floor(1 + t * 2.2 + (bayer(H, W) - 0.5) * 0.9).astype(int)
    cima = ~deslocar(M, 1, 0, False) & M
    esq = ~deslocar(M, 0, 1, False) & M
    baixo = ~deslocar(M, -1, 0, False) & M
    dirt = ~deslocar(M, 0, -1, False) & M
    nivel[cima | esq] = 4
    nivel[(baixo | dirt) & ~(cima | esq)] = 0
    a = np.zeros((H, W, 4), np.uint8)
    a[..., :3] = pintar_rampa(nivel, r)
    a[..., 3] = np.where(M, 255, 0)
    img = Image.fromarray(a)
    img = contornar(img)
    return contornar(img)          # contorno duplo = bem grosso


def monitor(quadro, w=72, h=70):
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    # gabinete bege
    retangulo(d, 6, 4, w - 7, 50, BEGE[2])
    retangulo(d, 6, 4, w - 7, 6, BEGE[3])
    retangulo(d, 6, 4, 8, 50, BEGE[3])
    retangulo(d, w - 10, 6, w - 7, 50, BEGE[1])
    retangulo(d, 6, 48, w - 7, 50, BEGE[1])
    # tela verde
    retangulo(d, 12, 9, w - 15, 41, cor("#123a26"))
    retangulo(d, 13, 10, w - 16, 40, cor("#1c5a38"))
    linhas = [(16, 14, 30), (16, 20, 22), (22, 26, 34), (16, 32, 18)]
    for x0, y0, comp in linhas:
        for x in range(x0, x0 + comp, 2):
            d.point([(x, y0), (x + 1, y0)], fill=(*cor("#8affb0"), 255))
        d.point((x0 - 2, y0), fill=(*cor("#ffd166"), 255))
    if quadro == 0:
        retangulo(d, 36, 31, 40, 34, cor("#c8ffd8"))   # cursor piscando
    d.point([(14, 11), (15, 11), (14, 12)], fill=(*cor("#d8ffe8"), 255))  # reflexo
    # luzinha de ligado
    retangulo(d, w - 14, 44, w - 12, 45, cor("#ff9f1c") if quadro == 0 else cor("#ffd166"))
    # pezinho e teclado
    retangulo(d, 26, 51, w - 27, 54, BEGE[1])
    retangulo(d, 6, 56, w - 7, 66, BEGE[2])
    retangulo(d, 6, 56, w - 7, 56, BEGE[3])
    retangulo(d, 6, 66, w - 7, 66, BEGE[0])
    for fy in (58, 61, 64):
        for fx in range(9, w - 10, 4):
            retangulo(d, fx, fy, fx + 2, fy + 1, BEGE[0] if (fx + fy) % 3 else cor("#8a7a64"))
    return contornar(img)


def servidor(quadro, andares, w=60):
    h = andares * 26 + 22
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    luzes = [cor("#ff9f1c"), cor("#3a86ff"), cor("#38d36b"), cor("#ff4f6a")]
    rng = random.Random(andares * 7)
    for k in range(andares):
        y0 = 18 + k * 26
        retangulo(d, 4, y0, w - 5, y0 + 23, METAL[1])
        retangulo(d, 4, y0, w - 5, y0, METAL[3])
        retangulo(d, 4, y0, 5, y0 + 23, METAL[3])
        retangulo(d, w - 7, y0, w - 5, y0 + 23, METAL[0])
        retangulo(d, 9, y0 + 15, w - 14, y0 + 16, METAL[0])
        retangulo(d, 9, y0 + 18, w - 14, y0 + 19, METAL[0])
        for i in range(6):
            acesa = rng.random() < 0.6 if quadro == 0 else rng.random() < 0.5
            c = luzes[(i + k) % 4]
            if not acesa:
                c = tuple(int(v * 0.3) for v in c)
            retangulo(d, 9 + i * 7, y0 + 5, 11 + i * 7, y0 + 7, c)
            if acesa:
                d.point((9 + i * 7, y0 + 5), fill=(255, 255, 255, 255))
    # chip em cima, com perninhas prateadas
    retangulo(d, 14, 6, w - 15, 16, cor("#1b1b2f"))
    retangulo(d, 14, 6, w - 15, 6, METAL[2])
    for x in range(16, w - 16, 5):
        retangulo(d, x, 3, x + 1, 5, METAL[4])
        retangulo(d, x, 17, x + 1, 17, METAL[4])
    d.point([(17, 9), (18, 9)], fill=(*cor("#ffd166"), 255))
    return contornar(img)


# ============================ MAIS DECORAÇÃO (cenário cheio) ============================

def cerca(w=66, h=36):
    """Pedaço de cerca de madeira (2 postes e 2 travessas). Fica 'de lado' no
    mundo (não gira para a câmera), formando cercas compridas."""
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    for y0 in (10, 22):
        retangulo(d, 1, y0, w - 2, y0 + 4, MADEIRA[3])
        retangulo(d, 1, y0, w - 2, y0, MADEIRA[4])
        retangulo(d, 1, y0 + 4, w - 2, y0 + 4, MADEIRA[1])
    for x0 in (3, w - 11):
        retangulo(d, x0, 4, x0 + 7, h - 2, MADEIRA[2])
        retangulo(d, x0, 4, x0 + 1, h - 2, MADEIRA[4])
        retangulo(d, x0 + 6, 4, x0 + 7, h - 2, MADEIRA[1])
        d.polygon([(x0, 4), (x0 + 3.5, 0), (x0 + 7, 4)], fill=(*MADEIRA[3], 255))
    return contornar(img)


def canteiro(semente, w=100, h=34):
    """Canteiro de flores com bordinha de madeira (cheio de cor)."""
    rng = random.Random(semente)
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    retangulo(d, 2, h - 12, w - 3, h - 2, MADEIRA[2])
    retangulo(d, 2, h - 12, w - 3, h - 11, MADEIRA[4])
    retangulo(d, 2, h - 3, w - 3, h - 2, MADEIRA[0])
    for x in range(2, w - 3, 12):
        retangulo(d, x, h - 12, x, h - 2, MADEIRA[1])
    a = np.array(img)
    cores = [cor("#ff5a8a"), cor("#ffd166"), cor("#c77dff"), cor("#ffffff"), cor("#ff8a4a"), cor("#7ad7f0")]
    # folhagem baixa
    for x in range(4, w - 4):
        for y in range(h - 18, h - 11):
            if rng.random() < 0.75:
                a[y, x] = (*FOLHA[rng.choice([1, 2, 2, 3])], 255)
    for _ in range(26):
        x = rng.randrange(6, w - 6); y = rng.randrange(4, h - 15)
        c = rng.choice(cores)
        claro = tuple(min(255, int(v * 1.2 + 40)) for v in c)
        escuro = tuple(int(v * 0.65) for v in c)
        for yy in range(y + 2, h - 12):
            a[yy, x] = (*FOLHA[2], 255)
        for dx, dy, cc in [(0, -1, claro), (-1, 0, claro), (1, 0, escuro), (0, 1, escuro)]:
            a[y + dy, x + dx] = (*cc, 255)
        a[y, x] = (255, 214, 64, 255)
    return contornar(Image.fromarray(a))


def cogumelo(chapeu, pintas, semente, w=44, h=42):
    """Cogumelos de desenho PRÓPRIO: chapéu achatado (azul-petróleo ou roxo)
    com pintinhas amarelas e caule creme. Em grupinho de 3."""
    rng = random.Random(semente)
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    r = rampa_de(chapeu)
    for cx, base, tam in [(12, h - 2, 0.7), (30, h - 2, 1.0), (21, h - 1, 0.55)]:
        alt = int(22 * tam); larg = int(26 * tam)
        retangulo(d, cx - int(3 * tam), base - alt, cx + int(3 * tam), base, BEGE[3])
        retangulo(d, cx + int(2 * tam), base - alt, cx + int(3 * tam), base, BEGE[1])
        topo = base - alt - int(10 * tam)
        d.ellipse([cx - larg // 2, topo, cx + larg // 2, base - alt + int(4 * tam)], fill=(*r[2], 255))
        d.ellipse([cx - larg // 2 + 1, topo + 1, cx + larg // 6, base - alt - int(2 * tam)], fill=(*r[3], 255))
        retangulo(d, cx - larg // 2 + 2, base - alt + int(2 * tam), cx + larg // 2 - 2, base - alt + int(3 * tam), r[0])
        for _ in range(int(5 * tam) + 1):
            px_ = cx + rng.randrange(-larg // 3, larg // 3); py_ = topo + rng.randrange(2, max(3, int(8 * tam)))
            d.rectangle([px_, py_, px_ + 1, py_ + 1], fill=(*pintas, 255))
    return contornar(img)


def placa_codigo(texto, w=70, h=58, seta=False):
    """Plaquinha de madeira com um pedacinho de código (tema do jogo)."""
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    retangulo(d, w // 2 - 3, 20, w // 2 + 3, h - 2, MADEIRA[2])
    retangulo(d, w // 2 - 3, 20, w // 2 - 2, h - 2, MADEIRA[4])
    if seta:
        d.polygon([(3, 4), (w - 14, 4), (w - 3, 13), (w - 14, 23), (3, 23)], fill=(*MADEIRA[3], 255))
    else:
        retangulo(d, 3, 3, w - 4, 24, MADEIRA[3])
    retangulo(d, 3, 3, w - 4, 3, MADEIRA[4])
    t = texto_pixel(texto, 16, cor("#fff2c8"), estilo="corpo")
    img.alpha_composite(com_sombra(t, MADEIRA[0]), (max(4, (w - t.width - (8 if seta else 0)) // 2), 7))
    return contornar(img)


def toco(w=44, h=30):
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    retangulo(d, 8, 8, w - 9, h - 4, TRONCO[2])
    retangulo(d, 8, 8, 12, h - 4, TRONCO[3])
    retangulo(d, w - 13, 8, w - 9, h - 4, TRONCO[1])
    d.polygon([(3, h - 1), (8, h - 9), (12, h - 1)], fill=(*TRONCO[2], 255))
    d.polygon([(w - 4, h - 1), (w - 9, h - 9), (w - 13, h - 1)], fill=(*TRONCO[1], 255))
    d.ellipse([8, 3, w - 9, 13], fill=(*MADEIRA[4], 255))
    d.ellipse([13, 5, w - 14, 11], fill=(*MADEIRA[3], 255))
    d.ellipse([18, 7, w - 19, 9], fill=(*MADEIRA[2], 255))
    for x in (10, 30):     # musguinho
        retangulo(d, x, h - 8, x + 3, h - 6, FOLHA[3])
    return contornar(img)


def pedrinhas(semente, w=42, h=20):
    rng = random.Random(semente)
    bolhas = [(10, 13, 7), (22, 12, 9), (33, 14, 6), (16, 16, 5)]
    img, _ = esferas(w, h, [(x + rng.uniform(-1, 1), y, r) for x, y, r in bolhas], PEDRA,
                     ruido=0.05, semente=semente, linhas_cachos=True, oclusao=0.2)
    a = np.array(img); a[h - 2:, :, 3] = 0
    return contornar(Image.fromarray(a))


def taboa(semente, w=26, h=46):
    """Taboa (planta da beira do lago)."""
    rng = random.Random(semente)
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    for i in range(6):
        x = 3 + i * 4 + rng.randrange(0, 2)
        alt = rng.randrange(20, h - 4)
        incl = rng.choice([-3, -2, 2, 3])
        d.line([(x, h - 1), (x + incl, h - alt)], fill=(*FOLHA[2 + i % 2], 255), width=2)
    for x, y in [(8, 6), (17, 10)]:
        retangulo(d, x, y, x + 3, y + 11, TRONCO[1])
        retangulo(d, x, y, x, y + 11, TRONCO[2])
        d.line([(x + 1, y + 11), (x + 1, h - 1)], fill=(*FOLHA[1], 255))
    return contornar(img)


def vitoria_regia(w=28, h=28):
    """Folha redonda vista de cima (fica deitada na água)."""
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    d.ellipse([2, 2, w - 3, h - 3], fill=(*FOLHA[2], 255))
    d.ellipse([4, 3, w - 8, h - 9], fill=(*FOLHA[3], 255))
    d.polygon([(w // 2, h // 2), (w - 2, h // 2 - 4), (w - 2, h // 2 + 3)], fill=(0, 0, 0, 0))
    d.ellipse([7, 6, 12, 10], fill=(*cor("#ff8ac0"), 255))
    d.point((9, 7), fill=(255, 230, 240, 255))
    return contornar(img)



def deck_madeira(w=160, h=160):
    """Deck de madeira visto de cima (ilha segura no meio do laguinho)."""
    tabuas = nova(w, h)
    d = ImageDraw.Draw(tabuas)
    tabuas_horizontais(d, 0, 0, w - 1, h - 1, MADEIRA, alt=10)
    # preguinhos nas tábuas
    a = np.array(tabuas)
    for y in range(4, h, 10):
        for x in range(12, w - 12, 16):
            a[y, x] = (*MADEIRA[0], 255)
            if x + 1 < w:
                a[y, x + 1] = (*MADEIRA[1], 255)
    tabuas = Image.fromarray(a)

    cx, cy, r = w / 2.0, h / 2.0, w / 2.0 - 3
    ys, xs = np.ogrid[:h, :w]
    dist = np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2)
    ang = np.arctan2(ys - cy, xs - cx)
    onda = 1.8 * np.sin(ang * 8.0)
    raio = r + onda

    out = np.array(tabuas)
    fora = dist > raio
    out[fora, 3] = 0
    # aro mais escuro na beirada (como um batente de madeira)
    aro = (dist >= raio - 6) & (dist <= raio) & (out[:, :, 3] > 0)
    out[aro, :3] = MADEIRA[1]
    aro_ext = (dist >= raio - 2) & (dist <= raio) & (out[:, :, 3] > 0)
    out[aro_ext, :3] = MADEIRA[0]
    return contornar(Image.fromarray(out))


def borboleta(cor_asa):
    """Borboleta com 2 quadros (asa aberta e fechada), para as partículas."""
    quadros = []
    r = rampa_de(cor_asa)
    for q in range(2):
        img = nova(14, 12)
        d = ImageDraw.Draw(img)
        if q == 0:
            d.ellipse([0, 1, 6, 7], fill=(*r[2], 255)); d.ellipse([7, 1, 13, 7], fill=(*r[2], 255))
            d.ellipse([1, 6, 6, 10], fill=(*r[1], 255)); d.ellipse([7, 6, 12, 10], fill=(*r[1], 255))
            d.point([(2, 3), (11, 3)], fill=(*r[4], 255))
        else:
            d.ellipse([4, 0, 6, 8], fill=(*r[2], 255)); d.ellipse([7, 0, 9, 8], fill=(*r[2], 255))
        retangulo(d, 6, 2, 7, 10, CONTORNO)
        quadros.append(contornar(img, diagonais=False))
    return folha_de_quadros(quadros)


def faisca():
    """Pontinho de luz (pólen/vaga-lume) para as partículas."""
    img = nova(7, 7)
    d = ImageDraw.Draw(img)
    d.point([(3, 0), (3, 6), (0, 3), (6, 3)], fill=(255, 236, 160, 200))
    retangulo(d, 2, 2, 4, 4, cor("#ffe27a"))
    d.point((3, 3), fill=(255, 255, 255, 255))
    return img


def faixa_colinas(semente, w, h, rampa_col, picos, flores=True, montanha=False):
    """Faixa que dá a volta no horizonte (repete sem emenda).

    Colinas arredondadas, uma na frente da outra, com contorno escuro em cima,
    listrinhas e florzinhas. 'montanha' = picos pontudos (camada de longe).
    """
    rng = random.Random(semente)
    a = np.zeros((h, w, 4), np.uint8)
    b = bayer(h, w)
    for camada in range(2):
        topo = np.full(w, h, float)
        n = picos + camada * 2
        for k in range(n):
            cx = (k + rng.uniform(0.1, 0.9)) * w / n
            larg = w / n * rng.uniform(1.3, 1.9)
            alt = h * (0.4 + 0.35 * rng.random()) * (0.8 if camada else 1.0)
            for x in range(w):
                for desloc in (-w, 0, w):
                    dx = (x + desloc - cx) / (larg / 2)
                    if abs(dx) < 1:
                        y = h - alt * (1 - abs(dx)) if montanha else h - alt * math.sqrt(1 - dx * dx)
                        topo[x] = min(topo[x], y)
        topo_viz = np.minimum(np.roll(topo, 1), np.roll(topo, -1))
        tons = rampa_col if camada == 0 else [tuple(min(255, int(v * 1.12 + 14)) for v in c) for c in rampa_col]
        for x in range(w):
            t0 = int(topo[x])
            for y in range(max(0, t0), h):
                prof = (y - t0)
                n_ = 3 if prof < 3 else 2 if prof < 10 else 1 if prof < 24 else 0
                if (x // 6 + y // 6) % 2 == 0 and n_ == 2 and not montanha:
                    n_ = 1 if b[y, x] < 0.3 else 2      # listrinhas das colinas
                if montanha and x % 23 < 11 and prof > 6:
                    n_ = max(0, n_ - 1)                  # lado da sombra
                a[y, x] = (*tons[n_], 255)
            if 0 <= t0 < h:
                # contorno contínuo mesmo nas encostas íngremes
                fim = int(max(t0, min(h - 1, max(np.roll(topo, 1)[x], np.roll(topo, -1)[x]) - 1)))
                a[t0:fim + 1, x] = (*CONTORNO, 255)
                if t0 + 1 < h:
                    a[t0 + 1, x] = (*tons[3], 255)
    if flores:
        cores = [cor("#ffffff"), cor("#ffd166"), cor("#ff8ac0")]
        for _ in range(w // 3):
            x = rng.randrange(w); y = rng.randrange(h // 3, h - 2)
            if a[y, x, 3] and a[y - 1, x, 3]:
                a[y, x, :3] = rng.choice(cores)
    return Image.fromarray(a)


def faixa_nuvens(semente, w=1024, h=80):
    rng = random.Random(semente)
    a = np.zeros((h, w, 4), np.uint8)
    for _ in range(14):
        cx = rng.randrange(w); cy = rng.randrange(18, h - 14)
        comp = rng.randrange(60, 150)
        for i in range(3):
            ox = cx + rng.randrange(-comp // 4, comp // 4); oy = cy - i * 6
            cl = comp - i * comp // 3
            altura = 14 - i * 3
            for y in range(oy - altura // 2, oy + altura // 2):
                f = (y - (oy - altura // 2)) / altura
                meia = cl / 2 * math.sqrt(max(0, 1 - (1 - f) ** 2 * 0.7))
                for x in range(int(ox - meia), int(ox + meia)):
                    c = cor("#fff4e8") if f < 0.4 else cor("#ffd8c8") if f < 0.8 else cor("#f0a8b0")
                    if 0 <= y < h:
                        a[y, x % w] = (*c, 255)
    img = contornar(Image.fromarray(a), cor("#b8607a"), diagonais=False)
    return img


# ============================ PERSONAGENS E ITENS ============================

def bug(quadro, w=60, h=52):
    """O Bug: joaninha vermelha brava (vermelho = 'erro'), 4 quadros andando."""
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    pulo = [0, -1, 0, -1][quadro]
    cy = 30 + pulo
    # perninhas (3 de cada lado), alternando entre os quadros
    for i, base_y in enumerate((cy - 2, cy + 5, cy + 11)):
        fase = (quadro + i) % 2
        for lado in (-1, 1):
            x0 = w / 2 + lado * 16
            x1 = w / 2 + lado * (25 + (2 if fase else -1))
            y1 = base_y + (5 if fase else 8)
            d.line([(x0, base_y), (x1, base_y + 2), (x1 + lado, y1)], fill=(*CONTORNO, 255), width=2)
    # casco (esfera vermelha sombreada)
    casco, dona = esferas(w, h, [(w / 2, cy + 3, 19)], BUG, ruido=0.0, linhas_cachos=False)
    a = np.array(casco)
    # risco do meio e pintinhas pretas
    for y in range(cy - 8, cy + 22):
        if 0 <= y < h and a[y, w // 2, 3]:
            a[y, w // 2] = (*CONTORNO, 255)
    for px_, py_, r in [(-10, 2, 3), (9, 0, 3), (-7, 12, 3), (8, 11, 3), (-13, -4, 2), (13, -5, 2)]:
        for yy in range(-r, r + 1):
            for xx in range(-r, r + 1):
                if xx * xx + yy * yy <= r * r + 1:
                    x, y = int(w / 2 + px_ + xx), int(cy + 3 + py_ + yy)
                    if a[y, x, 3]:
                        a[y, x, :3] = (40, 12, 30)
    casco = Image.fromarray(a)
    img.alpha_composite(casco)
    d = ImageDraw.Draw(img)
    # cabeça escura com olhos grandes e sobrancelha brava
    d.ellipse([w / 2 - 13, cy - 19, w / 2 + 12, cy - 2], fill=(*cor("#2a1830"), 255))
    d.ellipse([w / 2 - 12, cy - 18, w / 2 + 2, cy - 10], fill=(*cor("#3e2848"), 255))
    for lado in (-1, 1):
        ox = w / 2 + lado * 6 - (1 if lado < 0 else 0)
        d.ellipse([ox - 4, cy - 15, ox + 4, cy - 6], fill=(255, 255, 255, 255))
        olhar = 1 if quadro in (1, 2) else 0
        retangulo(d, int(ox - 1 + olhar * lado * 0), cy - 12, int(ox + 1), cy - 9, CONTORNO)
        d.point((int(ox - 2), cy - 14), fill=(255, 255, 255, 255))
        d.line([(ox - 5 * lado, cy - 18), (ox + 4 * lado, cy - 15)], fill=(*cor("#ff4f4f"), 255), width=2)
    # antenas balançando, com pontinha brilhante
    balanco = [0, 1, 0, -1][quadro]
    for lado in (-1, 1):
        topo = (w / 2 + lado * 10 + balanco, cy - 29)
        d.line([(w / 2 + lado * 4, cy - 18), (w / 2 + lado * 7 + balanco, cy - 24), topo], fill=(*CONTORNO, 255), width=2)
        d.ellipse([topo[0] - 2, topo[1] - 2, topo[0] + 2, topo[1] + 2], fill=(*cor("#ffd166"), 255))
    return contornar(img)


def projetil(quadro, w=20, h=20):
    """Faísca de código ciano (o ataque da personagem)."""
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    c = w // 2
    ciano = rampa("#1a6a8a", "#2ab8d8", "#6ae8f0", "#d8ffff")
    if quadro == 0:
        d.polygon([(c, 1), (c + 6, c), (c, h - 2), (c - 6, c)], fill=(*ciano[1], 255))
        d.polygon([(c, 4), (c + 3, c), (c, h - 5), (c - 3, c)], fill=(*ciano[2], 255))
        d.point([(c - 1, c - 2), (c, c - 2), (c - 1, c - 1)], fill=(*ciano[3], 255))
    else:
        d.polygon([(1, c), (c, c - 6), (w - 2, c), (c, c + 6)], fill=(*ciano[1], 255))
        d.polygon([(4, c), (c, c - 3), (w - 5, c), (c, c + 3)], fill=(*ciano[2], 255))
        d.line([(c, 2), (c, h - 3)], fill=(*ciano[3], 255))
    return contornar(img)


def gema(quadro, w=18, h=24):
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    azul = rampa("#1a2a8a", "#2a5ad8", "#3aa0ff", "#8ad8ff", "#e8ffff")
    c = w // 2
    d.polygon([(c, 1), (w - 2, 8), (c, h - 2), (1, 8)], fill=(*azul[2], 255))
    d.polygon([(c, 1), (c, h - 2), (1, 8)], fill=(*azul[3], 255))
    d.polygon([(c, 1), (w - 2, 8), (c, 8)], fill=(*azul[1], 255))
    d.line([(1, 8), (w - 2, 8)], fill=(*azul[4], 255))
    d.polygon([(c, 8), (w - 2, 8), (c, h - 2)], fill=(*azul[1], 255))
    brilhos = [(4, 6), (6, 12), (11, 5), (8, 15)]
    bx, by = brilhos[quadro]
    d.point([(bx, by), (bx + 1, by), (bx - 1, by), (bx, by + 1), (bx, by - 1)], fill=(255, 255, 255, 255))
    return contornar(img)


def coracao():
    m = ["..XX...XX..", ".XXXX.XXXX.", "XXXXXXXXXXX", "XXXXXXXXXXX", ".XXXXXXXXX.",
         "..XXXXXXX..", "...XXXXX...", "....XXX....", ".....X....."]
    img = nova(13, 11)
    a = np.array(img)
    for y, linha in enumerate(m):
        for x, ch in enumerate(linha):
            if ch == "X":
                c = cor("#e8343c") if x > 1 or y > 3 else cor("#ff8a8a")
                if (x, y) in [(2, 1), (3, 1), (2, 2)]:
                    c = (255, 220, 220)
                if x > 7 and y > 2:
                    c = cor("#a8202c")
                a[y + 1, x + 1] = (*c, 255)
    return contornar(Image.fromarray(a))


def sombra_bolha(w=48, h=16):
    """Sombrinha oval no chão (pixel art, sem borrado)."""
    a = np.zeros((h, w, 4), np.uint8)
    yy, xx = np.mgrid[0:h, 0:w] + 0.5
    d = ((xx - w / 2) / (w / 2)) ** 2 + ((yy - h / 2) / (h / 2)) ** 2
    a[d < 1.0] = (40, 16, 40, 70)
    a[d < 0.55] = (40, 16, 40, 110)
    return Image.fromarray(a)


# ============================ CHÃO ============================

def ruido_ciclico(tam, celulas, rng):
    """Ruído suave que 'emenda' nas bordas (para a textura repetir sem costura)."""
    g = rng.random((celulas, celulas))
    passo = tam / celulas
    ys = np.arange(tam) / passo
    i0 = np.floor(ys).astype(int) % celulas
    i1 = (i0 + 1) % celulas
    f = ys - np.floor(ys)
    f = f * f * (3 - 2 * f)
    lin = g[i0][:, :] * (1 - f)[:, None] + g[i1] * f[:, None]
    out = lin[:, i0] * (1 - f)[None, :] + lin[:, i1] * f[None, :]
    return out


def grama(semente, paleta, tam=128, com_flores=False):
    rng = np.random.default_rng(semente)
    n = ruido_ciclico(tam, 4, rng) * 0.6 + ruido_ciclico(tam, 16, rng) * 0.4
    nivel = np.floor(n * 3.0 + (bayer(tam, tam) - 0.5) * 1.2).astype(int) + 1
    nivel = np.clip(nivel, 1, 3)
    a = np.zeros((tam, tam, 4), np.uint8)
    a[..., :3] = pintar_rampa(nivel, paleta)
    a[..., 3] = 255
    r = random.Random(semente)
    # tufinhos: risco claro em cima, sombra escura embaixo
    for _ in range(tam * tam // 40):
        x = r.randrange(tam); y = r.randrange(tam)
        alt = r.choice([2, 2, 3])
        claro = paleta[min(4, nivel[y, x] + 1)]
        for i in range(alt):
            a[(y - i) % tam, x, :3] = claro
        a[(y + 1) % tam, x, :3] = paleta[max(0, nivel[y, x] - 1)]
        if r.random() < 0.3:
            a[(y - alt) % tam, x, :3] = paleta[4]
    if com_flores:
        cores = [cor("#ffffff"), cor("#ffd166"), cor("#ff8ac0"), cor("#c77dff")]
        for _ in range(14):
            x = r.randrange(tam); y = r.randrange(tam)
            c = r.choice(cores)
            for dx, dy in [(0, -1), (-1, 0), (1, 0), (0, 1)]:
                a[(y + dy) % tam, (x + dx) % tam, :3] = c
            a[y, x, :3] = cor("#ffb020")
            a[(y + 2) % tam, x, :3] = paleta[0]
    return Image.fromarray(a)


def paralelepipedo(semente, tam=128, celulas=12):
    """Pedras de rua (Voronoi): cada pedra com luz em cima/esquerda e rejunte."""
    rng = np.random.default_rng(semente)
    pts = []
    passo = tam / celulas
    for i in range(celulas):
        for j in range(celulas):
            pts.append(((i + 0.5 + rng.uniform(-0.3, 0.3)) * passo,
                        (j + 0.5 + rng.uniform(-0.3, 0.3)) * passo))
    pts = np.array(pts)
    yy, xx = np.mgrid[0:tam, 0:tam] + 0.5
    d1 = np.full((tam, tam), 1e9); d2 = np.full((tam, tam), 1e9)
    dono = np.zeros((tam, tam), int)
    vx = np.zeros((tam, tam)); vy = np.zeros((tam, tam))
    for k, (px_, py_) in enumerate(pts):
        for ox in (-tam, 0, tam):
            for oy in (-tam, 0, tam):
                dx = xx - (px_ + ox); dy = yy - (py_ + oy)
                d = np.sqrt(dx * dx + dy * dy)
                menor = d < d1
                d2 = np.where(menor, d1, np.minimum(d2, d))
                vx = np.where(menor, dx, vx); vy = np.where(menor, dy, vy)
                dono = np.where(menor, k, dono)
                d1 = np.where(menor, d, d1)
    borda = d2 - d1
    PAL = rampa("#5a3a2a", "#8a6248", "#b88a62", "#d8ae7c", "#f0d0a0")
    tom = rng.integers(-1, 1, len(pts))
    nivel = 2 + tom[dono]
    luz = -(vx + vy) / (np.sqrt(vx * vx + vy * vy) + 1e-6)
    perto = borda < 4.0
    nivel = np.where(perto & (luz > 0.3), nivel + 1, nivel)
    nivel = np.where(perto & (luz < -0.3), nivel - 1, nivel)
    nivel = np.where(borda < 1.6, 0, nivel)
    a = np.zeros((tam, tam, 4), np.uint8)
    a[..., :3] = pintar_rampa(nivel, PAL)
    a[..., 3] = 255
    return Image.fromarray(a)


def terra(semente, tam=128):
    rng = np.random.default_rng(semente)
    PAL = rampa("#5e3a22", "#8a5a34", "#b07a48", "#cc9a62", "#e8c08a")
    n = ruido_ciclico(tam, 8, rng) * 0.6 + ruido_ciclico(tam, 32, rng) * 0.4
    nivel = np.clip(np.floor(n * 3 + (bayer(tam, tam) - 0.5)).astype(int) + 1, 1, 3)
    a = np.zeros((tam, tam, 4), np.uint8)
    a[..., :3] = pintar_rampa(nivel, PAL)
    a[..., 3] = 255
    r = random.Random(semente)
    for _ in range(60):           # pedrinhas
        x = r.randrange(tam); y = r.randrange(tam)
        a[y, x, :3] = PAL[4]; a[y, (x + 1) % tam, :3] = PAL[3]
        a[(y + 1) % tam, x, :3] = PAL[0]; a[(y + 1) % tam, (x + 1) % tam, :3] = PAL[0]
    return Image.fromarray(a)


def mapa_do_chao(tam=256, metros=128.0):
    """Mapa 'do alto': vermelho = paralelepípedo, verde = terra, azul = grama clara.

    O shader do chão lê este mapa para saber o que desenhar em cada lugar.
    A vila fica em (0, -20) e a jogadora começa em (0, 0).
    """
    yy, xx = np.mgrid[0:tam, 0:tam] + 0.5
    X = (xx / tam - 0.5) * metros
    Z = (yy / tam - 0.5) * metros
    rng = np.random.default_rng(7)
    ond = (ruido_ciclico(tam, 32, rng) - 0.5) * 3.0
    pedra_ = np.zeros((tam, tam)); terra_ = np.zeros((tam, tam))
    # praça da vila (elipse) e caminho de pedra até o começo
    praca = ((X / 15) ** 2 + ((Z + 21) / 8.5) ** 2)
    pedra_ = np.maximum(pedra_, 1.0 - np.clip((praca - 1) * 3, 0, 1))
    caminho = np.abs(X + np.sin(Z * 0.18) * 1.2 + ond * 0.3) < 2.2
    pedra_ = np.maximum(pedra_, (caminho & (Z > -14) & (Z < 4)).astype(float))
    pracinha = (X ** 2 + (Z - 1) ** 2) < 4.5 ** 2
    pedra_ = np.maximum(pedra_, pracinha.astype(float))
    # trilhas de terra serpenteando para os lados
    for ang, comp in [(0.0, 46), (math.pi, 46), (math.pi / 2, 44), (2.4, 40), (0.7, 40)]:
        dxu, dzu = math.cos(ang), math.sin(ang)
        t = X * dxu + Z * dzu
        perp = -X * dzu + Z * dxu + np.sin(t * 0.12 + ang * 3) * 3.0 + ond
        trilha = (np.abs(perp) < 1.5) & (t > 4) & (t < comp)
        terra_ = np.maximum(terra_, trilha.astype(float))
    terra_ = np.where(pedra_ > 0.5, 0, terra_)
    # laguinho em (16, 30): em volta fica só grama
    lago = ((X - 16) / 9.5) ** 2 + ((Z - 30) / 8.0) ** 2 < 1.0
    terra_ = np.where(lago, 0, terra_)
    clara = ruido_ciclico(tam, 12, np.random.default_rng(3))
    # Contraste alto: as manchas de grama clara ficam com borda bem definida
    # (senão a borda "chuvisca" numa faixa larga).
    clara = np.clip((clara - 0.5) * 5.0 + 0.5, 0, 1)
    a = np.zeros((tam, tam, 4), np.uint8)
    a[..., 0] = (np.clip(pedra_, 0, 1) * 255).astype(np.uint8)
    a[..., 1] = (np.clip(terra_, 0, 1) * 255).astype(np.uint8)
    a[..., 2] = (np.clip(clara, 0, 1) * 255).astype(np.uint8)
    a[..., 3] = 255
    img = Image.fromarray(a)
    # um leve desfoque para as bordas ficarem "arredondadas" no shader
    from PIL import ImageFilter
    return img.filter(ImageFilter.GaussianBlur(1.2))


# ============================ CÉU ============================

def ceu(w=1024, h=512):
    """Céu panorâmico (360°) do pôr do sol, em faixas, com silhuetas no horizonte.

    Linha do meio (y = h/2) = horizonte. A parte de cima é o céu, a de baixo
    fica escura (quase nunca aparece, o chão cobre).
    """
    a = np.zeros((h, w, 4), np.uint8)
    a[..., 3] = 255
    hz = h // 2
    graus = (hz - (np.arange(h) + 0.5)) / h * 180.0     # elevação de cada linha
    faixas = [(-90, "#2a1838"), (0, "#ffd88a"), (1.6, "#ffb56a"), (3.6, "#ff9258"),
              (6.0, "#f2705e"), (9.0, "#d85a74"), (13.0, "#b04a86"), (18.0, "#843e90"),
              (25.0, "#5c3488"), (35.0, "#3e2a72"), (50.0, "#2a2058")]
    b = bayer(h, w)
    for y in range(h):
        e = graus[y]
        k = 0
        for i, (inicio, _) in enumerate(faixas):
            if e >= inicio:
                k = i
        c = cor(faixas[k][1])
        # dithering na passagem para a faixa de cima
        if k + 1 < len(faixas):
            prox = faixas[k + 1][0]
            largura = max(0.7, (prox - faixas[k][0]) * 0.35)
            f = 1.0 - (prox - e) / largura
            if f > 0:
                mask = b[y] < f * 0.9
                a[y, :, :3] = c
                a[y, mask, :3] = cor(faixas[k + 1][1])
                continue
        a[y, :, :3] = c
    # sol listrado (estilo retrô); no fim a imagem gira e ele fica atrás da Vila
    sx, sy, sr = int(w * 0.5), hz - 9, 22
    for y in range(sy - sr, sy + sr + 1):
        for x in range(sx - sr, sx + sr + 1):
            d = (x - sx) ** 2 + (y - sy) ** 2
            if d <= sr * sr:
                f = (y - (sy - sr)) / (2 * sr)
                listra = f > 0.5 and int((y - sy) * 0.7) % 3 == 0
                if not listra:
                    a[y, x, :3] = cor("#fff1b0") if f < 0.35 else cor("#ffd86a") if f < 0.7 else cor("#ffb84a")
    # nuvens pixel (faixas achatadas com topo claro)
    r = random.Random(5)
    for _ in range(26):
        cx = r.randrange(w); cy = hz - r.randrange(12, 70)
        comp = r.randrange(30, 90); alt = r.randrange(4, 9)
        e = (hz - cy) / h * 180
        base_c = cor("#ffb88a") if e < 10 else cor("#f08aa0") if e < 18 else cor("#b86aa8")
        topo_c = cor("#ffe0b8") if e < 10 else cor("#ffc0c8") if e < 18 else cor("#e09ac8")
        sombra_c = tuple(int(v * 0.82) for v in base_c)
        for i in range(r.randrange(2, 4)):
            ox = cx + r.randrange(-comp // 3, comp // 3)
            oy = cy - i * alt // 2
            cl = comp - i * comp // 3
            for y in range(oy, oy + alt):
                f = (y - oy) / alt
                meia = cl / 2 * math.sqrt(max(0, 1 - (1 - f) ** 2 * 0.6))
                for x in range(int(ox - meia), int(ox + meia)):
                    xx = x % w
                    if y < 0 or y >= hz:
                        continue
                    a[y, xx, :3] = topo_c if f < 0.3 else base_c if f < 0.8 else sombra_c

    def serra(y_base, alturas, cor_preenche, cor_topo=None):
        for x in range(w):
            topo = int(y_base - alturas[x])
            a[topo:hz + 2, x, :3] = cor_preenche
            if cor_topo is not None:
                a[topo, x, :3] = cor_topo

    xs = np.arange(w)
    def ciclo(f, fase):
        return np.sin(xs / w * 2 * math.pi * f + fase)
    # montanhas distantes (lilás, "apagadas" pela distância)
    m1 = 14 + 8 * ciclo(3, 0.4) + 5 * ciclo(7, 1.3) + 3 * ciclo(17, 2.0)
    m1 = np.maximum(m1, 3)
    serra(hz + 1, m1, cor("#b0628e"), cor("#d88aa6"))
    # morros mais perto (roxo)
    m2 = 7 + 5 * ciclo(5, 2.1) + 3 * ciclo(11, 0.2) + 2 * ciclo(23, 1.7)
    serra(hz + 1, np.maximum(m2, 2), cor("#7a3e7e"), cor("#9a5a92"))
    # castelo distante (silhueta com janelinhas acesas), um pouco à esquerda do sol
    cxc = int(w * 0.43)
    torres = [(-14, 5, 26), (-6, 4, 20), (0, 7, 34), (8, 4, 22), (15, 5, 27)]
    corc = cor("#4a2456")
    base_y = hz + 1
    retangulo_np = lambda x0, y0, x1, y1, c: a.__setitem__((slice(y0, y1 + 1), slice(x0, x1 + 1), slice(0, 3)), c)
    retangulo_np(cxc - 18, base_y - 14, cxc + 20, base_y, corc)
    for dx, meia, alt in torres:
        x0 = cxc + dx - meia // 2
        retangulo_np(x0, base_y - alt, x0 + meia, base_y, corc)
        for i in range(meia + 1):                # telhadinho pontudo
            hh = int((meia / 2 - abs(i - meia / 2)) * 1.6)
            a[base_y - alt - hh:base_y - alt, x0 + i, :3] = corc
        a[base_y - alt + 4, x0 + meia // 2, :3] = cor("#ffd166")
    for x in range(cxc - 16, cxc + 19, 5):
        a[base_y - 9, x, :3] = cor("#ffcf6a")
    # floresta (pinheirinhos) bem na linha do horizonte
    rf = random.Random(9)
    floresta_c = cor("#3a2a4e")
    a[hz - 2:, :, :3] = floresta_c
    x = 0
    while x < w:
        alt = rf.randrange(5, 12)
        meia = rf.randrange(2, 5)
        for i in range(-meia, meia + 1):
            hh = int(alt * (1 - abs(i) / (meia + 1)))
            xx = (x + i) % w
            a[hz - 2 - hh:hz - 1, xx, :3] = floresta_c
        x += rf.randrange(3, 7)
    # parte de baixo (abaixo do horizonte): escurece aos poucos
    for y in range(hz + 1, h):
        f = min(1.0, (y - hz) / 40)
        c0 = np.array(floresta_c); c1 = np.array(cor("#24182e"))
        a[y, :, :3] = (c0 * (1 - f) + c1 * f).astype(np.uint8)
    # Gira o panorama meia volta: no Godot o meio da imagem fica para +Z, e
    # queremos o sol atrás da Vila (para -Z), que é para onde a câmera começa olhando.
    a = np.roll(a, w // 2, axis=1)
    img = Image.fromarray(a)
    return img.resize((w * 2, h * 2), Image.NEAREST)


# ============================ GERAR TUDO ============================

def folha_de_quadros(quadros):
    """Junta vários quadros lado a lado (sprite sheet). No Godot: hframes."""
    w = max(q.width for q in quadros); h = max(q.height for q in quadros)
    folha = nova(w * len(quadros), h)
    for i, q in enumerate(quadros):
        folha.alpha_composite(q, (i * w + (w - q.width) // 2, h - q.height))
    return folha


def main():
    print("Gerando pixel art do cenário...")
    C = ("assets", "sprites", "cenario")
    salvar(arvore_redonda(FOLHA, 1), *C, "arvore_verde.png")
    salvar(arvore_redonda(FOLHA_CLARA, 2), *C, "arvore_clara.png")
    salvar(arvore_redonda(OUTONO, 3), *C, "arvore_outono.png")
    salvar(arvore_redonda(ROSA, 4, flores=(cor("#ffffff"), cor("#ffe0ec"))), *C, "arvore_rosa.png")
    salvar(arvore_redonda(FOLHA, 5, flores=(cor("#ff4f5a"), cor("#c8202c"))), *C, "arvore_macas.png")
    salvar(pinheiro(6), *C, "pinheiro.png")
    salvar(pinheiro(7, w=88, h=168), *C, "pinheiro_pequeno.png")
    salvar(arbusto(FOLHA, 8), *C, "arbusto.png")
    salvar(arbusto(FOLHA_CLARA, 9, enfeite=(cor("#ff6aa0"), cor("#ffd0e0"))), *C, "arbusto_flores.png")
    salvar(arbusto(FOLHA, 10, enfeite=(cor("#ffd166"), cor("#fff2b0"))), *C, "arbusto_amarelo.png")
    salvar(flores(11, [cor("#ff5a8a"), cor("#ffd166"), cor("#c77dff")]), *C, "flores_1.png")
    salvar(flores(12, [cor("#ffffff"), cor("#7ad7f0"), cor("#ff8a4a")]), *C, "flores_2.png")
    salvar(tufo(13), *C, "tufo.png")
    salvar(pedra(14), *C, "pedra.png")
    salvar(pedra(15, w=64, h=44), *C, "pedra_grande.png")
    salvar(casa(16, TELHA), *C, "casa_laranja.png")
    salvar(casa(17, TELHA_VINHO), *C, "casa_vinho.png")
    salvar(barraca("INT", "vidas = 3", cor("#d8403a"), cor("#a8282a")), *C, "barraca_int.png")
    salvar(barraca("STRING", 'nome = "Larissa"', cor("#3ea84a"), cor("#227a36")), *C, "barraca_string.png")
    salvar(barraca("FLOAT", "pi = 3.14", cor("#2e8ad8"), cor("#1e5aa8")), *C, "barraca_float.png")
    salvar(barraca("BOOLEAN", "feliz = true", cor("#f08a24"), cor("#b85a10")), *C, "barraca_boolean.png")
    salvar(placa_vila(), *C, "placa_vila.png")
    salvar(barril(), *C, "barril.png")
    salvar(caixote(), *C, "caixote.png")
    salvar(lampiao(), *C, "lampiao.png")
    salvar(simbolo("{ }", cor("#b06aff")), *C, "simbolo_chaves.png")
    salvar(simbolo("</>", cor("#ffc23a")), *C, "simbolo_tag.png")
    salvar(simbolo("( )", cor("#3ac8f0")), *C, "simbolo_parenteses.png")
    salvar(simbolo("[ ]", cor("#ff5aa0")), *C, "simbolo_colchetes.png")
    salvar(folha_de_quadros([monitor(0), monitor(1)]), *C, "monitor.png")
    salvar(folha_de_quadros([servidor(0, 2), servidor(1, 2)]), *C, "servidor_2.png")
    salvar(folha_de_quadros([servidor(0, 3), servidor(1, 3)]), *C, "servidor_3.png")
    salvar(sombra_bolha(), "assets", "sprites", "sombra.png")
    print("Mais decoração (cenário cheio)...")
    salvar(cerca(), *C, "cerca.png")
    salvar(canteiro(30), *C, "canteiro_1.png")
    salvar(canteiro(31), *C, "canteiro_2.png")
    salvar(cogumelo(cor("#2ab0b0"), cor("#ffe066"), 32), *C, "cogumelos_azuis.png")
    salvar(cogumelo(cor("#9a4ad8"), cor("#ffd0f0"), 33), *C, "cogumelos_roxos.png")
    salvar(placa_codigo("x = 10"), *C, "placa_x10.png")
    salvar(placa_codigo("if (bug)"), *C, "placa_if.png")
    salvar(placa_codigo("while ()"), *C, "placa_while.png")
    salvar(placa_codigo("Lago", seta=True), *C, "placa_lago.png")
    salvar(placa_codigo("Vila", seta=True), *C, "placa_vila_seta.png")
    salvar(toco(), *C, "toco.png")
    salvar(pedrinhas(34), *C, "pedrinhas.png")
    salvar(taboa(35), *C, "taboa.png")
    salvar(vitoria_regia(), *C, "vitoria_regia.png")
    salvar(deck_madeira(), *C, "deck_madeira.png")
    salvar(borboleta(cor("#ff9a3a")), *C, "borboleta_laranja.png")
    salvar(borboleta(cor("#5ab0ff")), *C, "borboleta_azul.png")
    salvar(faisca(), *C, "faisca.png")
    salvar(faixa_colinas(40, 512, 90, rampa("#1f6a3a", "#2f9a44", "#5cc44a", "#9ae05a"), 5), "assets", "texturas", "ceu", "colinas_perto.png")
    salvar(faixa_colinas(41, 512, 120, rampa("#4a5a8a", "#5e74a8", "#7a92c4", "#a8bce0"), 4, flores=False, montanha=True), "assets", "texturas", "ceu", "montanhas_longe.png")
    salvar(faixa_nuvens(42), "assets", "texturas", "ceu", "nuvens.png")
    print("Personagens e itens...")
    salvar(folha_de_quadros([bug(i) for i in range(4)]), "assets", "sprites", "inimigos", "bug.png")
    salvar(folha_de_quadros([projetil(0), projetil(1)]), "assets", "sprites", "itens", "projetil.png")
    salvar(folha_de_quadros([gema(i) for i in range(4)]), "assets", "sprites", "itens", "gema_xp.png")
    salvar(coracao(), "assets", "sprites", "itens", "icone_coracao.png")
    salvar(gema(0), "assets", "sprites", "itens", "icone_gema.png")
    print("Chão e céu...")
    T = ("assets", "texturas")
    salvar(grama(20, FOLHA), *T, "chao", "grama.png", mipmaps=True)
    salvar(grama(21, FOLHA_CLARA, com_flores=True), *T, "chao", "grama_clara.png", mipmaps=True)
    salvar(paralelepipedo(22), *T, "chao", "paralelepipedo.png", mipmaps=True)
    salvar(terra(23), *T, "chao", "terra.png", mipmaps=True)
    salvar(mapa_do_chao(), *T, "chao", "mapa_chao.png")
    salvar(ceu(), *T, "ceu", "ceu_por_do_sol.png")
    print("Pronto! Agora rode também scripts/ferramentas/gerar_vila_nova.py (Vila nova: barracas listradas, terra e mapa do chão).")


if __name__ == "__main__":
    main()
