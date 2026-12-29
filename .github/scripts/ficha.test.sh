#!/usr/bin/env bash
set -euo pipefail

folder="$(cd "$(dirname "$0")" && pwd)"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fail() {
  echo "::error::$1"
  exit 1
}

short='Invocada por Invocação-Especial pelo efeito de "Guivre".'
long='Invocada por Invocação-Especial pelo efeito de "Número C43: Alto Manipulador do Caos".'
long="$long Quando é invocada, o ATK e a DEF dela passam a ser iguais à metade dos PV atuais do oponente."
longest='Invocada por Invocação-Especial pelo efeito de "Espelho do Demônio Infinito". Não pode ser destruída em batalha'
longest="$longest nem atacar diretamente. Para cada monstro que ela destruir em batalha, o seu oponente recebe 700 de dano."
longest="$longest Se \"Senhor das Trevas\" for destruído, esta Ficha é destruída."
for text in "$short" "$long" "$longest"; do
  convert -size 512x512 xc:red "PNG:$work/arte"
  "$folder/ficha.sh" "$work/arte" "Ficha de Reencarnação do Armamento" "$text"
  size=$(identify -format '%wx%h' "$work/arte")
  [ "$size" = 813x1185 ] || fail "a ficha montada saiu com $size"
  [ "$(convert "$work/arte" -format '%[fx:p{406,490}.r > 0.9 && p{406,490}.g < 0.1]' info:)" = 1 ] || fail "o desenho não está na janela da carta"
  "$folder/nitidez.sh" "$work/arte" > /dev/null || fail "o texto da ficha montada não saiu nítido"
  [ "$(convert "$work/arte" -crop 640x12+80+1112 +repage -format '%[fx:minima > 0.9]' info:)" = 1 ] || fail "o texto não coube na caixa"
done
echo "ok: a ficha é montada em HD, com o desenho na janela e o texto nítido dentro da caixa"
