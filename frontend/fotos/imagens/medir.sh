#!/usr/bin/env bash
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
sharpness=$here/../../../.github/scripts/nitidez.sh
work=$1
out=$2
part=$3
parts=$4
export OMP_THREAD_LIMIT=1
agent="duel-project-imagens/1.0 (https://github.com/PedroPedrassolli/duel-project)"
mkdir -p "$work/cartas" "$work/linhas" "$out"
export work out agent sharpness

measure() {
  code=$1
  name=$2
  file=$work/cartas/$code.jpg
  sleep 0.25
  if ! curl -fsS --retry 3 -A "$agent" -o "$file" "https://images.ygoprodeck.com/images/cards/$code.jpg" 2> /dev/null; then
    printf '%s\t%s\tsem imagem\n' "$code" "$name" > "$work/linhas/$code"
    return
  fi
  size=$(identify -format '%wx%h' "$file")
  detail=$("$sharpness" "$file" 2> /dev/null | head -1)
  width=${size%x*}
  height=${size#*x}
  convert "$file" -crop "$((width * 74 / 100))x$((height * 7 / 100))+$((width * 6 / 100))+$((height * 4 / 100))" +repage -colorspace Gray -resize 200% "$file.nome.png"
  read_name=$(tesseract "$file.nome.png" - --psm 7 2> /dev/null | tr '\n\t' '  ')
  convert "$file" -crop "$((width * 22 / 100))x$((height * 4 / 100))+$((width * 2 / 100))+$((height * 95 / 100))" +repage -colorspace Gray -resize 300% "$file.codigo.png"
  read_code=$(tesseract "$file.codigo.png" - --psm 7 -c tessedit_char_whitelist=0123456789 2> /dev/null | tr -d '\n\t ')
  web=""
  for part in g:813 m:268 p:112; do
    limit=${part#*:}
    cwebp -quiet -q 75 -resize "$((width < limit ? width : limit))" 0 "$file" -o "$work/x-$code.webp"
    web="$web $(stat -c %s "$work/x-$code.webp")"
  done
  rm -f "$work/x-$code.webp" "$file.nome.png" "$file.codigo.png"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$code" "$name" "$size" "$detail" "$(stat -c %s "$file")" "$(md5sum < "$file" | cut -c1-12)" "$web" "$read_name" "$read_code" > "$work/linhas/$code"
}
export -f measure
cat "$here/fichas.tsv" "$here/cartas.tsv" | awk -v part="$part" -v parts="$parts" 'NR % parts == part' | tr '\t\n' '\0\0' | xargs -0 -P 5 -n 2 bash -c 'measure "$1" "$2"' _
cat "$work"/linhas/* | sort -n > "$out/medidas-$part.tsv"
mkdir -p "$out/fichas"
cut -f 1 "$here/fichas.tsv" | while read -r code; do [ -f "$work/cartas/$code.jpg" ] && cp "$work/cartas/$code.jpg" "$out/fichas/"; done
[ "$part" = 0 ] || exit 0

curl -fsS --retry 3 -A "$agent" -o "$work/todas.json" "https://db.ygoprodeck.com/api/v7/cardinfo.php"
jq -c '.data[] | {id, name, artes: [.card_images[].id]} | select((.artes | length) > 1)' "$work/todas.json" > "$out/artes.jsonl"

python3 "$here/fichas.py" "$here/fichas.tsv" > "$out/fichas-yugipedia.json"
