#!/usr/bin/env python3
"""Gera a arte pixel do MAPA DA JORNADA (assets/sprites/mapa/).

Tudo é desenhado numa grade pequena (1 pixel da arte = 4 pixels na tela
1280x720), no estilo do "Mapa da Lógica de Programação" que a Larissa
mandou: grama verde, trilha de terra, laguinhos, arvorezinhas.

  fundo.png        320x180  grama, água, trilha e árvores
  marco_*.png      o desenho de cada parada (vila, trilha, lago...)
  estrela.png, cadeado.png, bandeira.png

Uso: python3 scripts/ferramentas/gerar_mapa_jornada.py
"""
import math, os, random
from PIL import Image, ImageDraw

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SAIDA = os.path.join(RAIZ, "assets", "sprites", "mapa")
CEN = os.path.join(RAIZ, "assets", "sprites", "cenario")
ESC = 4

# Paradas, em pixels da TELA (1280x720). A mesma lista está em mapa_jornada.gd.
PARADAS = [(170, 505), (385, 405), (575, 490), (760, 370), (930, 455), (1012, 352), (1092, 232)]

C = {
    "grama": (104, 190, 72), "grama2": (92, 176, 64), "grama_clara": (128, 206, 88),
    "grama_escura": (70, 146, 52),
    "terra": (226, 190, 128), "terra_borda": (176, 136, 82), "terra_clara": (240, 212, 156),
    "agua": (62, 150, 214), "agua_clara": (110, 190, 236), "agua_borda": (214, 196, 130),
    "agua_escura": (44, 116, 180),
}


def curva(pontos, n=40):
    """Catmull-Rom passando por todos os pontos."""
    pts = [pontos[0]] + list(pontos) + [pontos[-1]]
    saida = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        for j in range(n):
            t = j / n
            t2, t3 = t * t, t * t * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            saida.append((x, y))
    saida.append(pontos[-1])
    return saida


def fundo():
    rnd = random.Random(7)
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), C["grama"] + (255,))
    px = im.load()
    # grama com manchas
    for y in range(H):
        for x in range(W):
            v = math.sin(x * 0.21 + y * 0.13) + math.sin(x * 0.07 - y * 0.19)
            if v > 1.2:
                px[x, y] = C["grama_clara"] + (255,)
            elif v < -1.25:
                px[x, y] = C["grama2"] + (255,)
    d = ImageDraw.Draw(im)
    # tufinhos
    for _ in range(260):
        x, y = rnd.randrange(W), rnd.randrange(H)
        px[x, y] = C["grama_escura"] + (255,)
        if x + 1 < W:
            px[x + 1, y] = C["grama_clara"] + (255,)

    def lago(cx, cy, rx, ry):
        d.ellipse([cx - rx - 2, cy - ry - 2, cx + rx + 2, cy + ry + 2], fill=C["agua_borda"] + (255,))
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=C["agua_escura"] + (255,))
        d.ellipse([cx - rx + 1, cy - ry + 1, cx + rx - 1, cy + ry - 2], fill=C["agua"] + (255,))
        for k in range(3):
            yy = cy - ry // 2 + k * 3
            d.line([cx - rx // 2 + k * 2, yy, cx - rx // 2 + 5 + k * 2, yy], fill=C["agua_clara"] + (255,))

    # água: cantos e um lago grande à esquerda (embaixo do "loop")
    lago(14, 170, 22, 12)
    lago(312, 12, 16, 12)
    lago(306, 170, 20, 12)
    lago(62, 150, 20, 13)
    lago(8, 60, 10, 16)

    # trilha: começa antes da Vila e termina no Castelo
    tela = [(-20, 560), (80, 530)] + PARADAS + [(1130, 215)]
    pts = [(x / ESC, y / ESC) for x, y in tela]
    linha = curva(pts, 30)
    for x, y in linha:
        d.ellipse([x - 5.2, y - 4.2, x + 5.2, y + 4.2], fill=C["terra_borda"] + (255,))
    for x, y in linha:
        d.ellipse([x - 4.0, y - 3.1, x + 4.0, y + 3.1], fill=C["terra"] + (255,))
    for i, (x, y) in enumerate(linha):
        if i % 9 == 4:
            px[int(x), int(y)] = C["terra_clara"] + (255,)
    # clareiras redondas em cada parada
    for x, y in PARADAS:
        x, y = x / ESC, y / ESC
        d.ellipse([x - 8, y - 6, x + 8, y + 6], fill=C["terra_borda"] + (255,))
        d.ellipse([x - 7, y - 5, x + 7, y + 5], fill=C["terra"] + (255,))

    # árvores (sprites do próprio jogo), longe da trilha e das paradas
    arv = [Image.open(os.path.join(CEN, n)).convert("RGBA") for n in
           ("arvore_verde.png", "pinheiro.png", "arvore_clara.png", "pinheiro_pequeno.png", "arvore_macas.png")]
    arv = [a.resize((max(1, a.width // 7), max(1, a.height // 7)), Image.LANCZOS) for a in arv]
    caminho = [(x, y) for x, y in linha]
    postos = []
    tentativas = 0
    while len(postos) < 46 and tentativas < 4000:
        tentativas += 1
        x, y = rnd.randrange(4, W - 14), rnd.randrange(22, H - 36)
        if any((x + 5 - cx) ** 2 + (y + 12 - cy) ** 2 < 15 ** 2 for cx, cy in caminho):
            continue
        if any((x - ox) ** 2 + (y - oy) ** 2 < 13 ** 2 for ox, oy in postos):
            continue
        # não tampa o lago da esquerda
        if ((x - 62) / 24) ** 2 + ((y - 150) / 17) ** 2 < 1.2:
            continue
        if px[min(W - 1, x + 5), min(H - 1, y + 10)][:3] in (C["agua"], C["agua_clara"], C["agua_escura"], C["agua_borda"]):
            continue
        postos.append((x, y))
    postos.sort(key=lambda p: p[1])
    for i, (x, y) in enumerate(postos):
        a = arv[rnd.randrange(len(arv))]
        im.alpha_composite(a, (x, y))
    # florzinhas
    for _ in range(70):
        x, y = rnd.randrange(W), rnd.randrange(20, H - 30)
        if px[x, y][:3] in (C["grama"], C["grama2"], C["grama_clara"]):
            px[x, y] = rnd.choice([(250, 240, 120), (250, 160, 190), (255, 255, 255)]) + (255,)
    im = im.resize((W * ESC, H * ESC), Image.NEAREST)
    im.save(os.path.join(SAIDA, "fundo.png"))


def novo(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def colar(base, nome, x, y, escala):
    s = Image.open(os.path.join(CEN, nome)).convert("RGBA")
    s = s.resize((max(1, int(s.width * escala)), max(1, int(s.height * escala))), Image.LANCZOS)
    base.alpha_composite(s, (int(x), int(y)))


def ampliar(im, k=ESC):
    return im.resize((im.width * k, im.height * k), Image.NEAREST)


def contorno(im, cor=(40, 30, 24, 255)):
    """Contorno escuro de 1 pixel em volta do desenho."""
    w, h = im.size
    out = im.copy()
    src = im.load()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 40:
                continue
            viz = False
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and 0 <= yy < h and src[xx, yy][3] > 40:
                    viz = True
            if viz:
                dst[x, y] = cor
    return out


def marco_vila():
    im = novo(44, 34)
    colar(im, "casa_laranja.png", 0, 4, 0.105)
    colar(im, "casa_vermelha.png", 27, 5, 0.10)
    colar(im, "barraca_int.png", 12, 12, 0.13)
    im = contorno(im)
    ampliar(im).save(os.path.join(SAIDA, "marco_vila.png"))


LETRAS = {
    "r": ["###", "#..", "#..", "#..", "#.."],
    "e": [".##", "#.#", "##.", "#..", ".##"],
    "t": [".#.", "###", ".#.", ".#.", "..#"],
    "u": ["#.#", "#.#", "#.#", "#.#", ".##"],
    "n": ["##.", "#.#", "#.#", "#.#", "#.#"],
    ";": [".", "#", ".", "#", "#"],
}


def marco_trilha():
    im = novo(46, 36)
    d = ImageDraw.Draw(im)
    # morro com a trilha subindo
    d.polygon([(0, 35), (0, 30), (10, 27), (22, 29), (34, 25), (45, 24), (45, 35)], fill=(96, 168, 66, 255))
    pts = [(3, 32), (12, 30), (22, 31), (32, 28), (42, 27)]
    d.line(pts, fill=(226, 190, 128, 255), width=3)
    colar(im, "pinheiro.png", 0, 12, 0.085)
    colar(im, "pinheiro.png", 37, 10, 0.09)
    # plataformas flutuantes (a Trilha é vista de lado)
    for x0, y0, x1 in ((6, 21, 17), (28, 19, 39)):
        d.rectangle([x0, y0, x1, y0 + 5], fill=(140, 92, 50, 255))
        d.rectangle([x0, y0, x1, y0 + 1], fill=(120, 196, 80, 255))
    # placa grande "return;"
    d.rectangle([22, 10, 24, 26], fill=(110, 72, 38, 255))
    d.rectangle([8, 0, 38, 10], fill=(120, 78, 40, 255))
    d.rectangle([9, 1, 37, 9], fill=(236, 200, 140, 255))
    x = 11
    for ch in "return;":
        g = LETRAS[ch]
        for yy, linha in enumerate(g):
            for xx, c in enumerate(linha):
                if c == "#":
                    d.point((x + xx, 3 + yy), fill=(70, 40, 20, 255))
        x += len(g[0]) + 1
    im = contorno(im)
    ampliar(im).save(os.path.join(SAIDA, "marco_trilha.png"))


def marco_lago():
    im = novo(44, 32)
    d = ImageDraw.Draw(im)
    d.ellipse([1, 8, 42, 30], fill=(214, 196, 130, 255))
    d.ellipse([3, 10, 40, 28], fill=(44, 116, 180, 255))
    d.ellipse([4, 11, 39, 26], fill=(62, 150, 214, 255))
    d.line([10, 16, 17, 16], fill=(140, 206, 240, 255))
    d.line([24, 22, 32, 22], fill=(140, 206, 240, 255))
    # píer
    d.rectangle([18, 18, 23, 31], fill=(150, 100, 56, 255))
    for y in (21, 25, 29):
        d.line([18, y, 23, y], fill=(110, 72, 38, 255))
    # semáforo (if / else)
    d.rectangle([5, 0, 6, 14], fill=(70, 70, 80, 255))
    d.rectangle([2, 0, 9, 12], fill=(40, 40, 48, 255))
    d.ellipse([4, 1, 7, 4], fill=(230, 60, 60, 255))
    d.ellipse([4, 5, 7, 8], fill=(240, 210, 60, 255))
    d.ellipse([4, 8, 7, 11], fill=(70, 210, 90, 255))
    ampliar(contorno(im)).save(os.path.join(SAIDA, "marco_lago.png"))


def marco_lacos():
    im = novo(44, 34)
    d = ImageDraw.Draw(im)
    pedra = (226, 214, 184, 255)
    sombra = (180, 166, 136, 255)
    # escadaria
    d.rectangle([2, 30, 41, 33], fill=sombra)
    d.rectangle([4, 27, 39, 30], fill=pedra)
    # colunas
    for x in (7, 15, 24, 32):
        d.rectangle([x, 12, x + 4, 27], fill=pedra)
        d.line([x + 4, 12, x + 4, 27], fill=sombra)
        d.rectangle([x - 1, 11, x + 5, 12], fill=pedra)
    # arquitrave e frontão
    d.rectangle([4, 8, 39, 11], fill=pedra)
    d.polygon([(3, 8), (21, 0), (40, 8)], fill=(236, 226, 200, 255))
    d.line([4, 11, 39, 11], fill=sombra)
    ampliar(contorno(im)).save(os.path.join(SAIDA, "marco_lacos.png"))


def marco_nave():
    im = novo(42, 36)
    d = ImageDraw.Draw(im)
    # portal espacial
    d.ellipse([4, 2, 38, 34], fill=(70, 40, 120, 255))
    d.ellipse([7, 5, 35, 31], fill=(24, 16, 60, 255))
    rnd = random.Random(3)
    for _ in range(14):
        x, y = rnd.randrange(9, 33), rnd.randrange(7, 29)
        if ((x - 21) / 13) ** 2 + ((y - 18) / 11) ** 2 < 0.9:
            d.point((x, y), fill=(220, 210, 255, 255))
    d.arc([3, 1, 39, 35], 200, 330, fill=(190, 120, 255, 255), width=2)
    # nave roxa
    nave = (170, 90, 230, 255)
    d.polygon([(21, 9), (26, 20), (30, 25), (12, 25), (16, 20)], fill=nave)
    d.polygon([(12, 25), (8, 29), (15, 27)], fill=(120, 60, 190, 255))
    d.polygon([(30, 25), (34, 29), (27, 27)], fill=(120, 60, 190, 255))
    d.rectangle([19, 15, 23, 19], fill=(120, 230, 255, 255))
    d.rectangle([19, 26, 23, 29], fill=(255, 170, 60, 255))
    ampliar(contorno(im)).save(os.path.join(SAIDA, "marco_nave.png"))


def marco_ares():
    im = novo(40, 36)
    d = ImageDraw.Draw(im)
    # ilha flutuante no céu, com moinho de vento e nuvenzinhas
    d.ellipse([3, 27, 15, 32], fill=(255, 246, 250, 255))
    d.ellipse([26, 29, 38, 34], fill=(255, 246, 250, 255))
    d.polygon([(6, 22), (34, 22), (27, 30), (20, 35), (13, 30)], fill=(150, 100, 70, 255))
    d.polygon([(13, 30), (27, 30), (20, 35)], fill=(116, 76, 56, 255))
    d.rectangle([5, 19, 35, 23], fill=(104, 190, 72, 255))
    d.rectangle([7, 18, 33, 20], fill=(128, 206, 88, 255))
    # moinho
    d.polygon([(17, 18), (23, 18), (22, 8), (18, 8)], fill=(246, 240, 226, 255))
    d.polygon([(16, 8), (24, 8), (20, 4)], fill=(214, 70, 80, 255))
    d.rectangle([19, 14, 21, 18], fill=(110, 72, 38, 255))
    d.line([(20, 9), (20, 1)], fill=(250, 250, 255, 255), width=1)
    d.line([(14, 9), (26, 9)], fill=(250, 250, 255, 255), width=1)
    d.line([(16, 5), (24, 13)], fill=(236, 236, 250, 255), width=1)
    d.line([(16, 13), (24, 5)], fill=(236, 236, 250, 255), width=1)
    d.rectangle([19, 8, 21, 10], fill=(90, 60, 40, 255))
    # cristal de vento
    d.polygon([(29, 12), (31, 15), (29, 18), (27, 15)], fill=(80, 230, 255, 255))
    # simbolo do infinito
    d.ellipse([6, 8, 10, 12], outline=(90, 230, 255, 255))
    d.ellipse([10, 8, 14, 12], outline=(255, 130, 210, 255))
    ampliar(contorno(im)).save(os.path.join(SAIDA, "marco_ares.png"))


def marco_castelo():
    im = novo(52, 46)
    d = ImageDraw.Draw(im)
    # morro
    d.ellipse([2, 34, 50, 46], fill=(88, 160, 62, 255))
    d.ellipse([6, 33, 46, 42], fill=(120, 196, 80, 255))
    ouro = (240, 196, 70, 255)
    ouro_s = (196, 146, 40, 255)
    pedra = (236, 214, 150, 255)
    # muralha
    d.rectangle([10, 24, 42, 38], fill=pedra)
    d.rectangle([36, 24, 42, 38], fill=(210, 184, 120, 255))
    for x in range(10, 42, 4):
        d.rectangle([x, 22, x + 2, 24], fill=pedra)
    # torres
    for x0, x1, topo in ((6, 14, 16), (38, 46, 16), (21, 31, 10)):
        d.rectangle([x0, topo + 6, x1, 38], fill=pedra)
        d.rectangle([x1 - 2, topo + 6, x1, 38], fill=(210, 184, 120, 255))
        d.polygon([(x0 - 1, topo + 6), ((x0 + x1) // 2, topo), (x1 + 1, topo + 6)], fill=ouro)
        d.polygon([((x0 + x1) // 2, topo), (x1 + 1, topo + 6), (x1 - 1, topo + 6)], fill=ouro_s)
        # janela
        d.rectangle([(x0 + x1) // 2 - 1, topo + 10, (x0 + x1) // 2 + 1, topo + 14], fill=(90, 60, 120, 255))
    # bandeirinhas
    for x, topo in ((10, 16), (42, 16), (26, 10)):
        d.line([x, topo - 4, x, topo], fill=(80, 60, 40, 255))
        d.polygon([(x, topo - 4), (x + 4, topo - 3), (x, topo - 1)], fill=(220, 60, 60, 255))
    # portão
    d.rectangle([23, 29, 29, 38], fill=(110, 70, 40, 255))
    d.pieslice([23, 26, 29, 33], 180, 360, fill=(110, 70, 40, 255))
    ampliar(contorno(im)).save(os.path.join(SAIDA, "marco_castelo.png"))


def estrela():
    im = novo(11, 11)
    d = ImageDraw.Draw(im)
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        r = 5.0 if i % 2 == 0 else 2.2
        pts.append((5 + math.cos(ang) * r, 5 + math.sin(ang) * r))
    d.polygon(pts, fill=(255, 214, 60, 255))
    d.point((4, 4), fill=(255, 246, 180, 255))
    ampliar(contorno(im, (120, 70, 10, 255)), 3).save(os.path.join(SAIDA, "estrela.png"))


def cadeado():
    im = novo(11, 13)
    d = ImageDraw.Draw(im)
    d.arc([2, 0, 8, 8], 180, 360, fill=(210, 210, 220, 255), width=2)
    d.rectangle([1, 5, 9, 12], fill=(150, 150, 165, 255))
    d.rectangle([2, 6, 8, 11], fill=(190, 190, 205, 255))
    d.rectangle([5, 8, 5, 10], fill=(60, 60, 70, 255))
    ampliar(contorno(im), 3).save(os.path.join(SAIDA, "cadeado.png"))


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    fundo()
    marco_vila()
    marco_trilha()
    marco_lago()
    marco_lacos()
    marco_nave()
    marco_ares()
    marco_castelo()
    estrela()
    cadeado()
    print("ok", sorted(os.listdir(SAIDA)))
