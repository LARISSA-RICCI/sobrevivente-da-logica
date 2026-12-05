#!/usr/bin/env bash
# Converte o MP4 de apresentação da Lex (arquivo privado, fora do repo)
# para o Ogg Theora da tela de título, mais o fundo desfocado e o cartaz.
#
# O Godot 4 só reproduz vídeo com VideoStreamPlayer em Ogg Theora (.ogv).
# Sem faixa de áudio: a voz da Lex fica no MP4 original, mas a capa roda
# muda (navegadores bloqueiam autoplay com som, e o vídeo entra em loop).
# Não há música de terceiros no arquivo original.
#
# Uso:
#   scripts/ferramentas/gerar_video_capa.sh \
#       /caminho/apresentacao-lex-sobrevivente.mp4
set -euo pipefail
SRC="${1:-/workspace/videos-larissa/apresentacao-lex-sobrevivente.mp4}"
DEST_DIR="$(cd "$(dirname "$0")/../.." && pwd)/assets/video"
mkdir -p "$DEST_DIR"

# 720x720, 12 fps, qualidade 6, ~4,3 MB, sem áudio.
ffmpeg -y -i "$SRC" -an -vf "scale=720:720" -r 12 -c:v libtheora -q:v 6 \
	"$DEST_DIR/apresentacao_lex.ogv"

# Fundo das faixas laterais: um quadro do pôr do sol, desfocado, escurecido
# e esticado em 16:9 (o desfoque esconde a distorção).
ffmpeg -y -ss 1.0 -i "$SRC" -frames:v 1 \
	-vf "scale=720:720,boxblur=30:2,eq=brightness=-0.22:saturation=0.75:gamma=0.95,scale=1920:720" \
	"$DEST_DIR/fundo_capa.jpg"

# Cartaz: primeiro quadro, até o vídeo começar (e se o Theora falhar).
ffmpeg -y -ss 0.8 -i "$SRC" -frames:v 1 -vf "scale=720:720" -q:v 3 \
	"$DEST_DIR/capa_poster.jpg"

ls -lh "$DEST_DIR"
