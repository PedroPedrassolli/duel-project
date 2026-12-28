#!/usr/bin/env bash
set -euo pipefail

kind=$1
folder=$(basename "$PWD")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

vulnerable_gems() {
  bin/bundler-audit check "$1" --format json > "$work/report.json" || true
  jq -rn 'input.results
    | map([.gem.name, .source, .advisory.id] | map(select(.)) | join(" "))
    | unique[]' "$work/report.json"
}

vulnerable_packages() {
  npm audit --omit=dev --json --prefix "$1" > "$work/report.json" || true
  jq -rn 'input.vulnerabilities
    | [.[].via[] | objects | select(.severity == "high" or .severity == "critical") | "\(.name) \(.url)"]
    | unique[]' "$work/report.json"
}

case "$kind" in
  gems)
    lock_files=(Gemfile.lock)
    list=vulnerable_gems
    bin/bundler-audit update --quiet
    ;;
  pacotes)
    lock_files=(package.json package-lock.json)
    list=vulnerable_packages
    ;;
  *)
    echo "Uso: vulnerabilidades.sh gems, ou vulnerabilidades.sh pacotes" >&2
    exit 1
    ;;
esac

"$list" . > "$work/here"
: > "$work/main"

if [ "$GITHUB_REF" != "refs/heads/main" ]; then
  for file in "${lock_files[@]}"; do
    gh api "repos/$GITHUB_REPOSITORY/contents/$folder/$file?ref=main" \
      -H "Accept: application/vnd.github.raw+json" > "$work/$file"
  done
  "$list" "$work" > "$work/main"
fi

export LC_ALL=C
known=$(comm -12 "$work/here" "$work/main" | paste -sd ',')
new=$(comm -23 "$work/here" "$work/main" | paste -sd ',')

if [ -n "$known" ]; then
  echo "::warning title=Vulnerabilidade que já está na main::$known. Não segura este PR; o Dependabot traz a correção."
fi

if [ -n "$new" ]; then
  echo "::error title=Vulnerabilidade::$new"
  exit 1
fi

echo "Nenhuma vulnerabilidade nova."
