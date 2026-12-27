"""
GERADOR DOS ÍCONES DO TUTORIAL (pixel art original, feita por código).

Cria ícones pequenos (24x24) que o tutorial mostra ao lado do texto:
  - mouse.png      -> "mexa o mouse" (girar a câmera no PC)
  - joystick.png   -> joystick do celular (andar)
  - arrastar.png   -> dedo arrastando (girar a câmera no celular)
As teclas (W A S D, F...) NÃO são imagem: são desenhadas pelo próprio
Godot como "tecla de teclado" (veja scripts/ui/tutorial.gd).

Como rodar (na pasta do projeto):
    python3 scripts/ferramentas/gerar_icones_tutorial.py
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gerar_pixel_art import contornar, nova, salvar  # noqa: E402

BRANCO = (255, 248, 230, 255)
CINZA = (200, 190, 214, 255)
ROXO = (122, 88, 200, 255)
ROXO_ESCURO = (74, 50, 130, 255)
LARANJA = (240, 138, 36, 255)
PASTA = ("assets", "sprites", "ui", "tutorial")


def mouse():
    img = nova(24, 24)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([6, 3, 17, 20], radius=5, fill=BRANCO)
    d.rectangle([6, 10, 17, 20], fill=BRANCO)
    d.rounded_rectangle([6, 14, 17, 21], radius=4, fill=BRANCO)
    d.line([(11.5, 3), (11.5, 9)], fill=CINZA)   # divisão dos botões
    d.line([(6, 9), (17, 9)], fill=CINZA)
    d.rectangle([11, 5, 12, 7], fill=ROXO)          # rodinha
    # setinhas de "mexer" dos lados
    d.polygon([(1, 12), (4, 9), (4, 15)], fill=LARANJA)
    d.polygon([(22, 12), (19, 9), (19, 15)], fill=LARANJA)
    return contornar(img)


def joystick():
    img = nova(24, 24)
    d = ImageDraw.Draw(img)
    d.ellipse([1, 1, 22, 22], fill=ROXO_ESCURO)      # base
    d.ellipse([3, 3, 20, 20], fill=ROXO)
    d.ellipse([10, 5, 19, 14], fill=LARANJA)         # bolinha empurrada
    d.ellipse([12, 6, 15, 9], fill=(255, 200, 120, 255))
    return contornar(img)


def arrastar():
    img = nova(24, 24)
    d = ImageDraw.Draw(img)
    # dedo (indicador) apontando para cima + mão
    d.rectangle([9, 3, 13, 12], fill=BRANCO)
    d.ellipse([9, 1, 13, 5], fill=BRANCO)
    d.rounded_rectangle([6, 10, 18, 21], radius=3, fill=BRANCO)
    d.line([(14, 11), (14, 14)], fill=CINZA)
    d.line([(16, 12), (16, 15)], fill=CINZA)
    # rastro do arraste (setas para os lados)
    d.polygon([(0, 7), (4, 4), (4, 10)], fill=LARANJA)
    d.polygon([(23, 7), (19, 4), (19, 10)], fill=LARANJA)
    return contornar(img)


if __name__ == "__main__":
    for nome, f in (("mouse", mouse), ("joystick", joystick), ("arrastar", arrastar)):
        salvar(f(), *PASTA, nome + ".png")
