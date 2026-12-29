#!/usr/bin/env bash
set -euo pipefail

file=$1
name=$2
text=$3
fonts=/usr/share/fonts/opentype/linux-libertine
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

convert -size 813x1185 -seed 4 plasma:gray60-gray75 -colorspace Gray -blur 0x6 -brightness-contrast 0x-55 "$work/stone.png"
convert "$file" -resize '624x624^' -gravity center -extent 624x624 "$work/art.png"
convert -background none -fill black -font "$fonts/LinLibertine_RB.otf" -size 700x68 -gravity West "label:$name" "$work/name.png"
letter=$((${#text} > 200 ? 28 : 33))
convert -background none -fill black -font "$fonts/LinLibertine_R.otf" -pointsize "$letter" -size 678x190 "caption:$text" "$work/text.png"

convert -size 813x1185 xc:'#3b4663' \
  \( "$work/stone.png" -crop 757x1129+28+28 +repage -bordercolor '#8a8a8a' -raise 3 \) -geometry +28+28 -composite \
  \( "$work/stone.png" -crop 725x92+44+44 +repage -brightness-contrast 12 -raise 6 \) -geometry +44+44 -composite \
  "$work/name.png" -geometry +57+56 -composite \
  -fill '#5b6b8f' -draw 'rectangle 84,170 729,815' \
  "$work/art.png" -geometry +95+181 -composite \
  -fill '#b5651d' -draw 'rectangle 44,868 769,1134' \
  -fill '#ececec' -draw 'rectangle 51,875 762,1127' \
  -fill black -font "$fonts/LinLibertine_RB.otf" -pointsize 32 -annotate +66+911 '[Ficha]' \
  "$work/text.png" -geometry +67+930 -composite \
  "png:$work/card.png"
mv "$work/card.png" "$file"
