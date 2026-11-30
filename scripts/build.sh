#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
output="${1:-build/Camera07.rbxlx}"
python3 scripts/map.py
mkdir -p "$(dirname "$output")"
"${ROJO:-rojo}" build default.project.json -o "$output"
