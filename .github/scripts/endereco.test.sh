#!/usr/bin/env bash
set -euo pipefail

script="$(cd "$(dirname "$0")" && pwd)/endereco.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export AGENT=teste PATH="$work:$PATH"

answer() {
  printf '#!/usr/bin/env bash\necho "$@" > "%s/pedido"\necho %q\n' "$work" "$1" > "$work/curl"
  chmod +x "$work/curl"
}

expect() {
  if [ "$1" != "$2" ]; then
    echo "::error::$3: esperava $1, deu $2"
    exit 1
  fi
  echo "ok: $3"
}

page="https://www.deviantart.com/autor/art/Carta-1"

answer '{"url":"https://imagens.example/carta.png"}'
direct="https://images.ygoprodeck.com/images/cards/10.jpg"
expect "$direct" "$("$script" "$direct")" "endereço de imagem passa direto"
expect não "$([ -e "$work/pedido" ] && echo sim || echo não)" "e não pergunta nada a ninguém"
expect "https://imagens.example/carta.png" "$("$script" "$page")" "página do DeviantArt vira o endereço da imagem"
expect sim "$(grep -q "url=$page" "$work/pedido" && echo sim || echo não)" "e a pergunta leva a página"

answer '{"type":"link"}'
expect falha "$("$script" "$page" > /dev/null 2>&1 && echo passa || echo falha)" "página sem imagem falha"
