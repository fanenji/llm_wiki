#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$SCRIPT_DIR/llm-wiki-clipper.xpi"

cd "$SCRIPT_DIR"
rm -f "$OUT"
zip -r "$OUT" . -x "*.DS_Store" -x "build-xpi.sh" -x "*.xpi"
echo "Created: $OUT"
