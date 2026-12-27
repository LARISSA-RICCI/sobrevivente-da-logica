#!/usr/bin/env python3
# ---------------------------------------------------------------------------
# FERRAMENTA: recorta a personagem da arte aprovada (turnaround) e gera os
# sprites pixel art usados no jogo.
#
# Entrada:
#   assets/referencias/personagem-turnaround.jpg  (frente | lado | costas)
#
# Saída (pasta assets/sprites/personagem/):
#   frente.png, costas.png, lado_esquerda.png, lado_direita.png  -> paradas
#   andar_<vista>_0..3.png                                      -> andando
#   personagem_quadros.tres  -> "SpriteFrames" do Godot com todas as animações
#
# O que o script faz, passo a passo:
#   1. Apaga o fundo cinza: começa num canto da imagem e "pinta" todo o cinza
#      ligado a ele (igual ao balde de tinta do Paint). Só o cinza de FORA
#      vira transparente; cores claras dentro dela (tênis branco) ficam.
#   2. Diminui a imagem 3x, juntando cada bloco 3x3 em 1 pixel. Isso deixa a
#      arte do tamanho de um "sprite de verdade" (~210 px de altura) e limpa
#      a sujeira da compressão JPG nas bordas.
#   3. Recorta as 3 vistas e coloca todas num quadro do MESMO tamanho, com os
#      pés na mesma linha (assim ela não "pula" quando troca de vista).
#   4. Cria a animação de andar mexendo só nos pixels das pernas/braços e
#      subindo/descendo o tronco 1 pixel. O rosto nunca é deformado.
#   5. Espelha a vista de lado (a arte original olha para a esquerda).
#
# Como rodar (no terminal, na pasta do projeto; precisa do Pillow e numpy):
#   pip install pillow numpy
#   python3 scripts/ferramentas/recortar_personagem.py
# Depois abra o Godot (ou rode "godot --headless --import") para ele
# importar as imagens novas.
# ---------------------------------------------------------------------------
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parents[2]          # pasta do projeto
ENTRADA = RAIZ / "assets/referencias/personagem-turnaround.jpg"
SAIDA = RAIZ / "assets/sprites/personagem"

COR_FUNDO = np.array([197, 197, 197])  # o cinza do fundo da arte
TOLERANCIA_FUNDO = 45                  # quão diferente do cinza ainda é "fundo"
FATOR = 3                              # a imagem fica 3x menor
LARGURA, ALTURA = 108, 216             # tamanho final de cada quadro (pixels)
LINHA_DOS_PES = ALTURA - 2             # linha onde ficam as solas dos tênis

# Faixas (em x, na imagem já reduzida) onde está cada vista.
FAIXAS = {"frente": (25, 145), "lado": (165, 275), "costas": (280, 405)}

# Medidas do corpo (em y, contadas a partir do topo do quadro final).
# Se trocar a arte, ajuste estes números olhando o PNG gerado.
Y_CINTURA = 140   # acima disto é o "tronco" (cabeça, blusa) que sobe/desce
Y_VIRILHA = 153   # abaixo disto as pernas se separam (frente/costas)
Y_COXA_LADO = 155  # de lado: as pernas "abrem como tesoura" daqui para baixo


def remover_fundo(rgb: np.ndarray) -> np.ndarray:
    """Devolve uma máscara True onde é a personagem (não fundo)."""
    distancia = np.abs(rgb.astype(int) - COR_FUNDO).sum(axis=2)
    parecido = Image.fromarray(np.where(distancia < TOLERANCIA_FUNDO, 255, 0).astype(np.uint8)).copy()
    ImageDraw.floodfill(parecido, (0, 0), 128)   # "balde de tinta" a partir do canto
    return np.array(parecido) != 128


def reduzir(rgb: np.ndarray, mascara: np.ndarray) -> np.ndarray:
    """Junta blocos FATORxFATOR em 1 pixel (média só das cores da personagem)."""
    a, l = rgb.shape[0] // FATOR, rgb.shape[1] // FATOR
    blocos = rgb[:a * FATOR, :l * FATOR].astype(float).reshape(a, FATOR, l, FATOR, 3)
    m = mascara[:a * FATOR, :l * FATOR].reshape(a, FATOR, l, FATOR)
    quantos = m.sum(axis=(1, 3))
    cor = (blocos * m[..., None]).sum(axis=(1, 3)) / np.maximum(quantos, 1)[..., None]
    rgba = np.zeros((a, l, 4), np.uint8)
    rgba[..., :3] = cor.clip(0, 255)
    rgba[..., 3] = np.where(quantos >= (FATOR * FATOR) // 2 + 1, 255, 0)  # maioria = opaco
    return rgba


def limpar_bordas(rgba: np.ndarray) -> np.ndarray:
    """Tira pixels soltos na borda e tapa furinhos de 1 pixel."""
    opaco = rgba[..., 3] > 0
    vizinhos = np.zeros(opaco.shape, int)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        vizinhos += np.roll(np.roll(opaco, dy, 0), dx, 1)
    rgba = rgba.copy()
    rgba[opaco & (vizinhos <= 1), 3] = 0       # pixel quase sozinho: some
    furo = (~opaco) & (vizinhos >= 4)
    rgba[furo, 3] = 255                        # buraco cercado: tapa
    # A cor do furo vira a média dos vizinhos.
    for y, x in zip(*np.nonzero(furo)):
        viz = [rgba[y + dy, x + dx, :3].astype(int) for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        rgba[y, x, :3] = np.mean(viz, axis=0)
    return rgba


def recortar_vista(imagem: np.ndarray, faixa: tuple) -> np.ndarray:
    """Recorta uma vista e centraliza num quadro LARGURA x ALTURA, pés alinhados."""
    pedaco = imagem[:, faixa[0]:faixa[1]]
    ys, xs = np.nonzero(pedaco[..., 3])
    pedaco = pedaco[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    quadro = np.zeros((ALTURA, LARGURA, 4), np.uint8)
    a, l = pedaco.shape[:2]
    topo = LINHA_DOS_PES - a + 1
    esquerda = (LARGURA - l) // 2
    quadro[topo:topo + a, esquerda:esquerda + l] = pedaco
    return quadro


# ===================== ANIMAÇÃO DE ANDAR =====================

def mover_regiao(q: np.ndarray, y0, y1, x0, x1, dy=0, dx=0) -> np.ndarray:
    """Move (sem deformar) um retângulo de pixels por (dx, dy)."""
    novo = q.copy()
    pedaco = q[y0:y1, x0:x1].copy()
    novo[y0:y1, x0:x1] = 0                      # apaga o lugar antigo
    alvo = novo[y0 + dy:y1 + dy, x0 + dx:x1 + dx]
    visivel = pedaco[..., 3] > 0
    alvo[visivel] = pedaco[visivel]             # cola no lugar novo
    return novo


def tronco_desce(q: np.ndarray, dy: int) -> np.ndarray:
    """Desce 'dy' pixels tudo acima da cintura: o 'quique' do passo.
    O rosto desce inteiro, sem esticar nem amassar."""
    if dy == 0:
        return q.copy()
    novo = q.copy()
    tronco = q[:Y_CINTURA].copy()
    novo[:Y_CINTURA] = 0
    destino = novo[dy:Y_CINTURA + dy]
    visivel = tronco[..., 3] > 0
    destino[visivel] = tronco[visivel]
    return novo


def andar_frente_costas(q: np.ndarray) -> list:
    """4 quadros: apoio, perna esquerda no ar, apoio, perna direita no ar."""
    ys, xs = np.nonzero(q[Y_VIRILHA:, :, 3])
    meio = (xs.min() + xs.max() + 1) // 2         # divisa entre as duas pernas
    quadros = []
    for passo in range(4):
        f = tronco_desce(q, 1 if passo % 2 == 0 else 0)  # no apoio o corpo desce 1 px
        if passo == 1:
            f = mover_regiao(f, Y_VIRILHA, ALTURA, 0, meio, dy=-4)       # perna esquerda sobe
        elif passo == 3:
            f = mover_regiao(f, Y_VIRILHA, ALTURA, meio, LARGURA, dy=-4)  # perna direita sobe
        quadros.append(f)
    return quadros


def cisalhar_pernas(q: np.ndarray, deslocamento: int, escurecer=False) -> np.ndarray:
    """Inclina a perna: fica presa na coxa e o pé vai 'deslocamento' px pro lado."""
    pernas = np.zeros_like(q)
    altura = ALTURA - Y_COXA_LADO
    for y in range(Y_COXA_LADO, ALTURA):
        d = round(deslocamento * (y - Y_COXA_LADO) / altura)
        pernas[y] = np.roll(q[y], d, axis=0)
    if escurecer:   # a perna de trás fica mais escura (está na sombra)
        pernas[..., :3] = (pernas[..., :3] * 0.72).astype(np.uint8)
    return pernas


def andar_lado(q: np.ndarray) -> list:
    """De lado as pernas abrem e fecham como uma tesoura."""
    quadros = []
    for passo, abertura in enumerate((0, 7, 0, -7)):
        f = tronco_desce(q, 1 if passo % 2 == 0 else 0)
        if abertura != 0:
            tras = cisalhar_pernas(q, -abertura, escurecer=True)
            frente = cisalhar_pernas(q, abertura)
            f[Y_COXA_LADO:] = 0
            for camada in (tras, frente):
                vis = camada[..., 3] > 0
                f[vis] = camada[vis]
        quadros.append(f)
    return quadros


# ===================== SPRITEFRAMES DO GODOT =====================

def escrever_sprite_frames(animacoes: dict) -> None:
    """Escreve um .tres (texto) que o Godot lê como SpriteFrames."""
    arquivos = sorted({a for quadros in animacoes.values() for a in quadros})
    ids = {a: f"{i + 1}_tex" for i, a in enumerate(arquivos)}
    linhas = [f'[gd_resource type="SpriteFrames" load_steps={len(arquivos) + 1} format=3]', ""]
    for a in arquivos:
        linhas.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/personagem/{a}" id="{ids[a]}"]')
    linhas += ["", "[resource]", "animations = ["]
    blocos = []
    for nome, quadros in animacoes.items():
        frames = ", ".join('{\n"duration": 1.0,\n"texture": ExtResource("%s")\n}' % ids[q] for q in quadros)
        velocidade = 8.0 if nome.startswith("andar") else 1.0
        blocos.append('{\n"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %.1f\n}' % (frames, nome, velocidade))
    linhas.append(", ".join(blocos) + "]")
    (SAIDA / "personagem_quadros.tres").write_text("\n".join(linhas) + "\n", encoding="utf-8")


def salvar(q: np.ndarray, nome: str) -> str:
    Image.fromarray(q, "RGBA").save(SAIDA / nome)
    return nome


def main() -> None:
    SAIDA.mkdir(parents=True, exist_ok=True)
    rgb = np.array(Image.open(ENTRADA).convert("RGB"))
    pequena = limpar_bordas(reduzir(rgb, remover_fundo(rgb)))

    vistas = {nome: recortar_vista(pequena, faixa) for nome, faixa in FAIXAS.items()}
    vistas["lado_esquerda"] = vistas.pop("lado")                    # a arte olha p/ esquerda
    vistas["lado_direita"] = vistas["lado_esquerda"][:, ::-1].copy()  # espelho

    animacoes = {}
    for nome, q in vistas.items():
        animacoes[f"parado_{nome}"] = [salvar(q, f"{nome}.png")]
        if nome.startswith("lado"):
            quadros = andar_lado(vistas["lado_esquerda"])
            if nome == "lado_direita":
                quadros = [f[:, ::-1].copy() for f in quadros]
        else:
            quadros = andar_frente_costas(q)
        animacoes[f"andar_{nome}"] = [salvar(f, f"andar_{nome}_{i}.png") for i, f in enumerate(quadros)]
    escrever_sprite_frames(animacoes)
    print("Sprites salvos em", SAIDA)


if __name__ == "__main__":
    main()
