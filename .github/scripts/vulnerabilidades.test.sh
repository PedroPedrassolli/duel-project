#!/usr/bin/env bash
set -euo pipefail

script="$(cd "$(dirname "$0")" && pwd)/vulnerabilidades.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin" "$work/projeto/bin"

cat > "$work/bin/gh" <<'FAKE'
#!/usr/bin/env bash
echo "da main"
FAKE

cat > "$work/projeto/bin/bundler-audit" <<'FAKE'
#!/usr/bin/env bash
[ "$1" = "check" ] || exit 0
found=$PR
[ "$2" = "." ] || found=$MAIN
[ "$found" != "quebrou" ] || exit 1
jq -n --arg found "$found" '{results: [$found | splits(" ") | select(. != "")
  | {gem: {name: .}, advisory: {id: "GHSA-\(.)"}}]}'
[ -z "$found" ]
FAKE

cat > "$work/bin/npm" <<'FAKE'
#!/usr/bin/env bash
found=$PR
[ "${*: -1}" = "." ] || found=$MAIN
if [ "$found" = "quebrou" ]; then
  echo '{"error": {"code": "ENOLOCK"}}'
  exit 1
fi
jq -n --arg found "$found" '{vulnerabilities: ([$found | splits(" ") | select(. != "") | split(":")
  | {key: .[0], value: {via: [{name: .[0], url: "aviso-\(.[0])", severity: .[1]}, "outro-pacote"]}}] | from_entries)}'
[ -z "$found" ]
FAKE
chmod +x "$work/bin/"* "$work/projeto/bin/"*

check() {
  local name=$1 kind=$2 expected=$3 text=$4 result=passa
  (cd "$work/projeto" && PATH="$work/bin:$PATH" GITHUB_REPOSITORY=dono/repo \
    GITHUB_REF=${REF:-refs/pull/1/merge} PR=$PR MAIN=$MAIN bash "$script" "$kind") > "$work/output" 2>&1 ||
    result=barra
  if [ "$result" = "$expected" ] && grep -qF -- "$text" "$work/output"; then
    echo "ok: $name"
  else
    echo "::error title=Vulnerabilidades::$name: esperava \"$expected\" com \"$text\", veio \"$result\""
    cat "$work/output"
    touch "$work/failed"
  fi
}

PR="" MAIN="" check "gem sem alerta passa" gems passa "Nenhuma vulnerabilidade nova."
PR="nokogiri" MAIN="nokogiri" check "gem com alerta que já está na main só avisa" gems passa "::warning title=Vulnerabilidade que já está na main::nokogiri GHSA-nokogiri."
PR="rack" MAIN="" check "gem com alerta que o PR trouxe barra" gems barra "::error title=Vulnerabilidade::rack GHSA-rack"
PR="nokogiri rack" MAIN="nokogiri" check "barra só pela gem nova quando há uma antiga" gems barra "::error title=Vulnerabilidade::rack GHSA-rack"
PR="" MAIN="nokogiri" check "PR que corrige a gem passa" gems passa "Nenhuma vulnerabilidade nova."
PR="nokogiri" MAIN="nokogiri" REF=refs/heads/main check "na main, qualquer alerta de gem barra" gems barra "::error title=Vulnerabilidade::nokogiri"
PR="quebrou" MAIN="" check "auditoria das gems que não roda barra" gems barra ""
PR="" MAIN="quebrou" check "auditoria das gems da main que não roda barra" gems barra ""

PR="" MAIN="" check "pacote sem alerta passa" pacotes passa "Nenhuma vulnerabilidade nova."
PR="vite:high" MAIN="vite:high" check "pacote com alerta que já está na main só avisa" pacotes passa "::warning title=Vulnerabilidade que já está na main::vite aviso-vite."
PR="vite:high react:critical" MAIN="vite:high" check "pacote com alerta que o PR trouxe barra" pacotes barra "::error title=Vulnerabilidade::react aviso-react"
PR="vite:moderate" MAIN="" check "alerta moderado de pacote não barra" pacotes passa "Nenhuma vulnerabilidade nova."
PR="vite:high" MAIN="vite:high" REF=refs/heads/main check "na main, qualquer alerta grave de pacote barra" pacotes barra "::error title=Vulnerabilidade::vite"
PR="quebrou" MAIN="" check "auditoria dos pacotes que não roda barra" pacotes barra ""

[ ! -e "$work/failed" ]
