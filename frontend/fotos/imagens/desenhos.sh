#!/usr/bin/env bash
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
scripts=$here/../../../.github/scripts
out=$1
agent="duel-project-imagens/1.0 (https://github.com/PedroPedrassolli/duel-project)"
mkdir -p "$out/fichas"

while IFS=$'\t' read -r code url name text; do
  file=$out/fichas/$code.png
  sleep 4
  if ! curl -fsS --retry 3 -A "$agent" -o "$file" "$url"; then
    printf '%s\t%s\tsem imagem\t%s\n' "$code" "$name" "$url" >> "$out/desenhos.tsv"
    rm -f "$file"
    continue
  fi
  original=$(identify -format '%wx%h' "$file")
  "$scripts/ficha.sh" "$file" "$name" "$text"
  printf '%s\t%s\t%s\t%s\t%s\n' "$code" "$name" "$original" "$(identify -format '%wx%h' "$file")" "$("$scripts/nitidez.sh" "$file" | head -1)" >> "$out/desenhos.tsv"
done < "$here/desenhos.tsv"
montage "$out"/fichas/*.png -resize 300x -geometry +6+6 -tile 6x "$out/desenhos.jpg"
rm -rf "$out/fichas"
