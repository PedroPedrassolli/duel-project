#!/usr/bin/env bash
set -euo pipefail
work=$(mktemp -d)
one() {
  file="$2/$(basename "$1")"
  if ! curl -fsS --retry 3 -o "$file" "$1" 2> /dev/null; then echo "FALTA $1"; return 0; fi
  echo "MEDIDA $(identify -format '%w %h' "$file") $(.github/scripts/nitidez.sh "$file" || true) $1"
  rm "$file"
}
export -f one
xargs -P 6 -I{} bash -c 'one "$1" "$2"' _ {} "$work" < <(awk -v p="$1" 'NR%16==p' medir/publicadas.txt) > tudo.txt
echo "::group::histograma"
awk '$1=="MEDIDA"{print $2"x"$3}' tudo.txt | sort | uniq -c | sort -rn | sed 's/^/TAM /'
awk '$1=="MEDIDA"{print "n"int($4/5)*5}' tudo.txt | sort | uniq -c | sed 's/^/NIT /'
echo "::endgroup::"
grep FALTA tudo.txt || true
awk '$1=="MEDIDA" && ($2<800 || $4<45)' tudo.txt | sort -k2n | sed 's/^/PEQUENA /'
