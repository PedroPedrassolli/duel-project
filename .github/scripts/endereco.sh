#!/usr/bin/env bash
set -euo pipefail

if [[ "$1" != https://www.deviantart.com/* ]]; then
  echo "$1"
  exit
fi

curl -fsS --retry 3 --retry-delay 20 -A "$AGENT" -G --data-urlencode "url=$1" \
  "https://backend.deviantart.com/oembed?format=json" | jq -er .url
