#!/usr/bin/env bash
set -euo pipefail

minimum=40
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

convert "$1" -colorspace Gray -resize '428x>' "$work/card.png"
read -r width height < <(identify -format '%w %h\n' "$work/card.png")
text_box="$((width * 86 / 100))x$((height * 17 / 100))+$((width * 7 / 100))+$((height * 75 / 100))"
convert "$work/card.png" -crop "$text_box" +repage "$work/text.png"
convert "$work/text.png" -resize 50% -resize "$(identify -format '%wx%h!' "$work/text.png")" "$work/halved.png"

lost=$({ compare -metric RMSE "$work/text.png" "$work/halved.png" null: 2>&1 || true; } | sed 's/.*(\(.*\))/\1/')
contrast=$(identify -format '%[fx:standard_deviation]' "$work/text.png")
detail=$(awk -v lost="$lost" -v contrast="$contrast" 'BEGIN { print int(100 * lost / (contrast + 0.0001)) }')

echo "$detail"
[ "$detail" -ge "$minimum" ]
