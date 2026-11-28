"""
Gerador dos sprites provisórios (placeholders) do jogo.

Como usar (na raiz do projeto):
    pip install pillow
    python3 scripts/ferramentas/gerar_sprites.py

Ele cria os PNGs na pasta assets/sprites/ e o ícone do projeto (icon.png).
Quando você tiver a pixel art definitiva, é só trocar os arquivos PNG
mantendo os mesmos nomes. O Godot atualiza sozinho.
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parents[2]
PASTA = RAIZ / "assets" / "sprites"
PASTA.mkdir(parents=True, exist_ok=True)


def hex_cor(h, a=255):
    """Converte '#rrggbb' em uma tupla (r, g, b, a)."""
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def contorno(img, cor):
    """Adiciona 1 pixel de contorno escuro em volta de tudo que não é transparente."""
    w, h = img.size
    origem = img.load()
    saida = img.copy()
    destino = saida.load()
    for y in range(h):
        for x in range(w):
            if origem[x, y][3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and origem[nx, ny][3] != 0:
                    destino[x, y] = cor
                    break
    return saida


def jogador():
    """Protagonista 24x32: cabelo cacheado, óculos, headphone azul, blusa roxa com </>."""
    img = Image.new("RGBA", (26, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Tudo é desenhado com +1 de deslocamento por causa do contorno.
    o = 1

    def ret(x0, y0, x1, y1, cor):
        d.rectangle([x0 + o, y0 + o, x1 + o, y1 + o], fill=hex_cor(cor))

    def elipse(x0, y0, x1, y1, cor):
        d.ellipse([x0 + o, y0 + o, x1 + o, y1 + o], fill=hex_cor(cor))

    def px(x, y, cor):
        d.point((x + o, y + o), fill=hex_cor(cor))

    pele = "#d9a37a"
    roxo = "#7b3fc4"
    roxo_escuro = "#5a2a96"
    cabelo = "#5a3a22"
    cabelo_claro = "#7a5232"
    azul = "#2f6fe0"
    azul_escuro = "#1d4aa8"
    calca = "#2c2c54"

    # Pernas e sapatos
    ret(8, 27, 11, 30, calca)
    ret(13, 27, 16, 30, calca)
    ret(7, 31, 11, 31, "#1a1a2e")
    ret(13, 31, 17, 31, "#1a1a2e")
    # Corpo (blusa roxa) e mangas
    ret(6, 19, 17, 27, roxo)
    ret(4, 20, 5, 25, roxo)
    ret(18, 20, 19, 25, roxo)
    ret(6, 26, 17, 27, roxo_escuro)
    # Mãos vazias (sem livro e sem notebook)
    ret(4, 26, 5, 27, pele)
    ret(18, 26, 19, 27, pele)
    # Símbolo </> na blusa
    for (x, y) in [(8, 21), (7, 22), (8, 23),          # <
                   (12, 21), (11, 22), (10, 23),        # /
                   (14, 21), (15, 22), (14, 23)]:       # >
        px(x, y, "#ffffff")
    # Pescoço
    ret(10, 18, 13, 19, pele)
    # Cabelo volumoso e cacheado (massa grande + cachinhos nas bordas)
    elipse(1, 1, 22, 19, cabelo)
    for cx, cy in [(2, 6), (1, 11), (2, 16), (21, 6), (22, 11), (21, 16),
                   (6, 3), (12, 2), (18, 3)]:
        elipse(cx - 2, cy - 2, cx + 2, cy + 2, cabelo)
    for cx, cy in [(6, 5), (11, 3), (17, 5), (4, 10), (19, 10), (4, 15), (19, 15)]:
        px(cx, cy, cabelo_claro)
        px(cx + 1, cy, cabelo_claro)
    # Rosto
    elipse(6, 8, 17, 18, pele)
    # Franja
    ret(7, 8, 16, 9, cabelo)
    # Óculos
    ret(6, 11, 10, 14, "#2a2a3a")
    ret(13, 11, 17, 14, "#2a2a3a")
    ret(11, 12, 12, 12, "#2a2a3a")
    ret(7, 12, 9, 13, "#dff3ff")
    ret(14, 12, 16, 13, "#dff3ff")
    px(8, 13, "#222222")
    px(15, 13, "#222222")
    # Boca
    ret(10, 16, 13, 16, "#8a3b3b")
    # Headphone azul: arco por cima do cabelo + conchas nas orelhas
    d.arc([0 + o, 0 + o, 23 + o, 20 + o], 180, 360, fill=hex_cor(azul), width=2)
    ret(0, 10, 3, 16, azul)
    ret(20, 10, 23, 16, azul)
    ret(0, 10, 0, 16, azul_escuro)
    ret(23, 10, 23, 16, azul_escuro)
    ret(1, 11, 1, 15, "#7fb0ff")
    ret(22, 11, 22, 15, "#7fb0ff")

    img = contorno(img, hex_cor("#1a1a2e"))
    img.save(PASTA / "jogador.png")
    return img


def bug():
    """Inimigo 'Bug' 16x16: um besourinho verde com olhos vermelhos."""
    img = Image.new("RGBA", (18, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    o = 1
    verde = hex_cor("#3fae49")
    verde_escuro = hex_cor("#2a7a34")
    # Patas
    for y in (7, 10, 13):
        d.line([(1 + o, y + o), (4 + o, y + o)], fill=verde_escuro)
        d.line([(11 + o, y + o), (14 + o, y + o)], fill=verde_escuro)
    # Antenas
    d.point((5 + o, 1 + o), fill=verde_escuro)
    d.point((4 + o, 0 + o), fill=verde_escuro)
    d.point((10 + o, 1 + o), fill=verde_escuro)
    d.point((11 + o, 0 + o), fill=verde_escuro)
    # Corpo
    d.ellipse([3 + o, 2 + o, 12 + o, 14 + o], fill=verde)
    d.line([(7 + o, 6 + o), (7 + o, 14 + o)], fill=verde_escuro)
    d.line([(8 + o, 6 + o), (8 + o, 14 + o)], fill=verde_escuro)
    # Olhos
    for x in (5, 9):
        d.rectangle([x + o, 3 + o, x + 1 + o, 5 + o], fill=hex_cor("#ffffff"))
        d.point((x + 1 + o, 4 + o), fill=hex_cor("#d11f1f"))
    img = contorno(img, hex_cor("#10281a"))
    img.save(PASTA / "bug.png")


def projetil():
    """Projétil 8x8: um 'bit' brilhante."""
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([1, 1, 8, 8], fill=hex_cor("#ffd94a"))
    d.ellipse([3, 3, 6, 6], fill=hex_cor("#ffffff"))
    img = contorno(img, hex_cor("#a86a00"))
    img.save(PASTA / "projetil.png")


def gema_xp():
    """Gema de XP 8x8 (losango ciano)."""
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(4, 0), (8, 4), (4, 8), (0, 4)], fill=hex_cor("#3de0d0"))
    d.polygon([(4, 1), (6, 4), (4, 4), (2, 4)], fill=hex_cor("#b8fff6"))
    img = contorno(img, hex_cor("#0d5c60"))
    img.save(PASTA / "gema_xp.png")


def chao():
    """Textura de chão 32x32 que se repete sem emendas (grama)."""
    rnd = random.Random(42)
    img = Image.new("RGBA", (32, 32), hex_cor("#4f8a3a"))
    px = img.load()
    for _ in range(90):
        x, y = rnd.randrange(32), rnd.randrange(32)
        px[x, y] = hex_cor(rnd.choice(["#468032", "#5a9644", "#4a8536"]))
    for _ in range(6):
        x, y = rnd.randrange(1, 31), rnd.randrange(1, 31)
        px[x, y] = hex_cor(rnd.choice(["#f2e86b", "#ffffff", "#ff9ec4"]))
    img.save(PASTA / "chao.png")


def icone(img_jogador):
    """Ícone do projeto (128x128): a protagonista sobre fundo roxo."""
    fundo = Image.new("RGBA", (64, 64), hex_cor("#2b1a4a"))
    w, h = img_jogador.size
    fundo.paste(img_jogador, ((64 - w) // 2, (64 - h) // 2 + 2), img_jogador)
    fundo = fundo.resize((128, 128), Image.NEAREST)
    fundo.save(RAIZ / "icon.png")


if __name__ == "__main__":
    img = jogador()
    bug()
    projetil()
    gema_xp()
    chao()
    icone(img)
    print("Sprites gerados em", PASTA)
