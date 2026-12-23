#!/usr/bin/env bash
set -euo pipefail

script="$(cd "$(dirname "$0")" && pwd)/nitidez.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

expect() {
  local answer=nítida
  "$script" "$2" > /dev/null || answer=ampliada
  if [ "$answer" != "$1" ]; then
    echo "::error::$3: esperava $1, deu $answer ($("$script" "$2" || true))"
    exit 1
  fi
  echo "ok: $3"
}

convert -size 813x1185 -seed 1 xc:gray +noise Random "$work/hd.png"
convert "$work/hd.png" -resize 428x "$work/pequena.png"
convert "$work/hd.png" -resize 200x "$work/recorte.png"
convert "$work/recorte.png" -resize 428x "$work/ampliada.png"
convert "$work/recorte.png" -resize 813x "$work/ampliada-larga.png"

expect nítida "$work/hd.png" "imagem HD passa"
expect nítida "$work/pequena.png" "imagem pequena, mas não ampliada, passa"
expect ampliada "$work/ampliada.png" "recorte ampliado é recusado"
expect ampliada "$work/ampliada-larga.png" "recorte ampliado até a largura HD também é recusado"
