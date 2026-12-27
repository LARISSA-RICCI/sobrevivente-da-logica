#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Monta o vídeo-tutorial a partir dos clipes gravados por gravar_video.gd.
#   montar_video_tutorial.sh <pasta_dos_clipes> <saida.mp4>
# Para mudar cortes, velocidades ou legendas: edite a tabela PARTES abaixo
# (clipe, início, fim, velocidade, linha 1, linha 2) e rode de novo.
# ---------------------------------------------------------------------------
set -euo pipefail
CLIPES=$1
SAIDA=$2
RAIZ=$(cd "$(dirname "$0")/../.." && pwd)
export CLIPES SAIDA RAIZ
python3 - <<'PY'
import os, subprocess
C = os.environ["CLIPES"]; SAIDA = os.environ["SAIDA"]; R = os.environ["RAIZ"]
FONTE = f"{R}/assets/fontes/PixelOperator.ttf"
FONTE8 = f"{R}/assets/fontes/PixelOperator8.ttf"
T = f"{C}/montagem"; os.makedirs(T, exist_ok=True)

# (clipe, início, fim, velocidade, linha branca, linha laranja)
PARTES = [
 ("abertura", 0.0, 7.5, 1.0, "Tela inicial: o vídeo de apresentação da Lex roda no fundo", "Botões JOGAR e TUTORIAL (ou tecla T)"),
 ("abertura", 7.6, 11.6, 1.0, "Fase 1: Vila das Variáveis", "Ensina VARIÁVEIS e TIPOS DE DADOS (int, float, String, boolean)"),
 ("abertura", 11.6, 15.0, 1.0, "Tutorial 1/5: andar", "W A S D ou setas: andar   ·   Espaço: pular"),
 ("abertura", 15.0, 17.4, 1.0, "Tutorial 2/5: girar a câmera", "Mouse: olhar em volta (no celular, arraste o lado direito)"),
 ("abertura", 17.4, 21.0, 1.0, "Tutorial 3/5: ataque automático", "A faísca de código sai sozinha no bug mais perto"),
 ("abertura", 21.0, 24.2, 1.0, "Tutorial 4/5: chute", "F ou botão direito do mouse: CHUTE!"),
 ("abertura", 24.2, 30.2, 1.0, "Bugs derrotados soltam gemas de XP", "Pegue as gemas para subir de nível"),
 ("vila", 0.0, 6.0, 1.0, "Pegue os pergaminhos: cada um ensina um tipo de variável", "INT: números inteiros, como vidas = 3"),
 ("vila", 6.0, 10.2, 1.0, "Pulo + PISÃO: caia em cima do bug", "Espaço: pular"),
 ("vila", 10.2, 13.2, 1.0, "Chute no bug que chegou pertinho", "F ou botão direito: CHUTE!"),
 ("vila", 13.2, 18.0, 1.0, "Pergaminho STRING: texto, como nome = \"Lex\"", "Os bugs de verdade começam a chegar"),
 ("vila", 18.0, 33.0, 1.25, "No lago tem uma ilha segura (o deck)", "Pergaminho FLOAT: números com vírgula, como 1.5"),
 ("vila", 33.0, 41.0, 1.0, "Bug que entra na água afunda!", "Fique na ilha e eles não chegam em você"),
 ("vila", 41.0, 50.5, 1.0, "Esc ou P: pausa  ·  Tutorial: os 5 passos em cartões", "Dá para rever o tutorial a qualquer momento"),
 ("vila", 50.5, 62.5, 2.0, "Procurando o último pergaminho (acelerado 2x)", "BOOLEAN fica escondido atrás da barraca dele"),
 ("vila", 62.5, 67.5, 1.0, "BOOLEAN: verdadeiro ou falso", "Com os 4 pergaminhos, a Vila termina"),
 ("trilha", 0.0, 4.4, 1.0, "Trilha até o Lago: plataforma 3D vista de lado", "Ensina SEQUÊNCIA: um passo depois do outro"),
 ("trilha", 5.0, 41.0, 2.0, "Corra, pule nos blocos { } e pise nas joaninhas (acelerado 2x)", "A/D ou setas: andar   ·   Espaço, W ou seta pra cima: pular"),
 ("lago", 0.0, 17.5, 1.25, "História do Lago Loop", "A Lex encontra a chave das condicionais"),
 ("lago", 18.0, 23.0, 1.0, "Fase 2: Lago Loop", "Ensina IF/ELSE: uma decisão com dois caminhos"),
 ("lago", 24.0, 32.0, 1.0, "Mais bugs na arena: ande, chute e junte XP", "O ataque continua automático"),
 ("lacos", 0.0, 9.5, 1.25, "História: a chegada ao castelo", ""),
 ("lacos", 10.0, 13.6, 1.0, "Fase 3: Laços de Repetição", "FOR (guerreiro) repete N vezes · WHILE (mago) repete enquanto for verdade"),
 ("lacos", 24.0, 31.0, 1.0, "Os bugs chegam em ondas cada vez maiores", "F: chute   ·   Espaço: pular"),
 ("nave", 0.0, 3.6, 1.0, "Fase 4: Nave dos Arrays", "Ensina ARRAYS e MATRIZES"),
 ("nave", 5.0, 9.6, 1.0, "Os bugs ficam numa matriz: bugs[linha][coluna]", "Cada um tem um índice"),
 ("nave", 12.5, 46.0, 1.5, "A Lex pilota a nave e derruba a onda (acelerado 1,5x)", "A/D ou setas: mover   ·   Espaço ou clique: atirar"),
 ("castelo", 0.0, 9.5, 1.25, "Revisão: o que a Lex aprendeu até agora", ""),
 ("castelo", 10.0, 13.6, 1.0, "Fase final: Castelo do Objetivo Final", "ALGORITMO: juntar tudo para resolver um problema"),
 ("castelo", 26.0, 34.0, 1.0, "Agora é com você!", "Esc ou P: pausa e Tutorial a qualquer momento"),
]

def esc(txt, nome):
    p = f"{T}/{nome}.txt"
    open(p, "w", encoding="utf-8").write(txt)
    return p.replace(":", r"\:")

def run(cmd):
    subprocess.run(cmd, check=True)

COMUM = ["-c:v", "libx264", "-preset", "fast", "-crf", "16", "-pix_fmt", "yuv420p", "-r", "30", "-an"]
arquivos = []

def cartao(nome, dur, linhas):
    fundo = f"{R}/assets/video/fundo_capa.jpg"
    vf = "scale=1280:720:force_original_aspect_ratio=increase,crop=1280:720,boxblur=12,eq=brightness=-0.25"
    for i, (txt, tam, cor, y, fonte) in enumerate(linhas):
        vf += f",drawtext=fontfile={fonte}:textfile={esc(txt, f'{nome}_{i}')}:fontsize={tam}:fontcolor={cor}:x=(w-text_w)/2:y={y}:borderw=4:bordercolor=0x2a1630"
    vf += f",fade=in:0:12,fade=out:st={dur-0.4}:d=0.4"
    out = f"{T}/{nome}.mp4"
    run(["ffmpeg", "-loglevel", "error", "-y", "-loop", "1", "-t", str(dur), "-i", fundo, "-vf", vf] + COMUM + [out])
    return out

arquivos.append(cartao("00_titulo", 4.5, [
    ("SOBREVIVENTE DA LÓGICA", 96, "0xffd35c", 235, FONTE),
    ("Tutorial em vídeo: o jogo rodando de verdade", 40, "white", 360, FONTE),
    ("Lex, os bugs e a lógica de programação, fase por fase", 32, "0xf08a24", 420, FONTE),
]))

for n, (clipe, ini, fim, vel, l1, l2) in enumerate(PARTES, 1):
    out = f"{T}/{n:02d}_{clipe}.mp4"
    dur = (fim - ini) / vel
    # Na nave a legenda vai para cima (a nave fica embaixo da tela).
    topo = clipe == "nave" and ini >= 5.0
    yb = 96 if topo else 610
    vf = f"setpts=(PTS-STARTPTS)/{vel},scale=1280:720,drawbox=x=0:y={yb}:w=iw:h=110:color=0x1a0d1f@0.78:t=fill"
    y1 = yb + (18 if l2 else 40)
    vf += f",drawtext=fontfile={FONTE}:textfile={esc(l1, f'p{n}a')}:fontsize=34:fontcolor=white:x=(w-text_w)/2:y={y1}:borderw=2:bordercolor=black"
    if l2:
        vf += f",drawtext=fontfile={FONTE}:textfile={esc(l2, f'p{n}b')}:fontsize=30:fontcolor=0xffa733:x=(w-text_w)/2:y={yb + 60}:borderw=2:bordercolor=black"
    vf += ",fps=30"
    run(["ffmpeg", "-loglevel", "error", "-y", "-ss", str(ini), "-t", str(fim - ini), "-i", f"{C}/{clipe}.avi", "-vf", vf] + COMUM + [out])
    arquivos.append(out)
    print(f"parte {n:02d} {clipe} {dur:.1f}s")

arquivos.append(cartao("99_fim", 5.0, [
    ("Bora jogar?", 96, "0xffd35c", 215, FONTE),
    ("No navegador ou no celular:", 36, "white", 340, FONTE),
    ("larissa-ricci.github.io/sobrevivente-da-logica", 38, "0xf08a24", 395, FONTE),
    ("Um jogo de Larissa S. Ricci", 30, "white", 480, FONTE),
]))

lista = f"{T}/lista.txt"
open(lista, "w").write("".join(f"file '{a}'\n" for a in arquivos))
# junta tudo e comprime em 2 passadas (~1,6 Mbit/s: o arquivo fica < 50 MB)
junto = f"{T}/junto.mp4"
run(["ffmpeg", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", junto])
X = ["-c:v", "libx264", "-preset", "slow", "-b:v", "1600k", "-maxrate", "3000k", "-bufsize", "6000k", "-pix_fmt", "yuv420p", "-an"]
run(["ffmpeg", "-loglevel", "error", "-y", "-i", junto] + X + ["-pass", "1", "-passlogfile", f"{T}/x264", "-f", "mp4", "/dev/null"])
run(["ffmpeg", "-loglevel", "error", "-y", "-i", junto] + X + ["-pass", "2", "-passlogfile", f"{T}/x264", "-movflags", "+faststart", SAIDA])
# minutagem de cada parte
t = 0.0
with open(f"{T}/minutagem.txt", "w") as f:
    for a in arquivos:
        d = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", a], capture_output=True, text=True).stdout)
        f.write(f"{int(t//60)}:{t%60:05.2f}  {os.path.basename(a)}\n")
        t += d
print("pronto:", SAIDA, f"{t:.1f}s")
PY
