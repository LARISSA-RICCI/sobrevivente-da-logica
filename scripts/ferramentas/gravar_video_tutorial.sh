#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Grava o VÍDEO-TUTORIAL do jogo (jogo rodando de verdade, com legendas).
#
#   scripts/ferramentas/gravar_video_tutorial.sh gravar [segmento...]   # grava clipes .avi
#   scripts/ferramentas/gravar_video_tutorial.sh montar                 # junta tudo num .mp4
#
# Precisa de: godot 4.3+ (variável GODOT), xvfb-run e ffmpeg.
# Os clipes ficam em $CLIPES (padrão ../sdl-video-tutorial-clips) e o vídeo
# final em $SAIDA. Cada clipe é gravado pelo "robô" gravar_video.gd com o
# Movie Maker do Godot (30 quadros por segundo, quadro a quadro).
# ---------------------------------------------------------------------------
set -euo pipefail
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-/workspace/tools/Godot_v4.3-stable_linux.x86_64}
CLIPES=${CLIPES:-$(pwd)/../sdl-video-tutorial-clips}
SAIDA=${SAIDA:-/workspace/entregas/sobrevivente-tutorial.mp4}
mkdir -p "$CLIPES"

gravar() {   # gravar <segmento> [args extras do jogo]
  local seg=$1; shift
  echo ">> gravando $seg"
  timeout 900 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . \
    --resolution 1280x720 --write-movie "$CLIPES/$seg.avi" --fixed-fps 30 \
    --script res://scripts/ferramentas/gravar_video.gd -- --video="$seg" "$@" \
    > "$CLIPES/$seg.log" 2>&1 || true
  grep -E "VIDEO|andou|trilha:|nave:|SCRIPT ERROR|ERROR" "$CLIPES/$seg.log" | head -40 || true
}

if [[ "${1:-}" == "gravar" ]]; then
  shift
  segs=${*:-"abertura vila trilha lago lacos nave castelo"}
  for s in $segs; do
    case $s in
      abertura|vila) gravar "$s" ;;
      *) gravar "$s" --fase="$s" ;;
    esac
  done
elif [[ "${1:-}" == "montar" ]]; then
  bash "$(dirname "$0")/montar_video_tutorial.sh" "$CLIPES" "$SAIDA"
else
  sed -n 2,12p "$0"
fi
