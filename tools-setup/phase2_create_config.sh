#!/usr/bin/env bash
# phase2_create_config.sh - ask splat to propose a starting config for one program (read-only on game data).
# Usage: bash phase2_create_config.sh <path-relative-to-game/extracted> <scratch-name>
# Output goes to ~/re1-decomp/scratch/<scratch-name>/ (ignored scratch area), never into config/ directly,
# so the proposal can be reviewed before anything is adopted.
set -euo pipefail
REL="$1"; NAME="$2"
R="$HOME/re1-decomp"
S="$R/scratch/$NAME"
if [[ -e "$S" ]]; then echo "REFUSING: $S exists" >&2; exit 1; fi
mkdir -p "$S"
cd "$S"
"$HOME/re1-tools/venv/bin/python" -m splat create_config "$R/game/extracted/$REL" > create_config.log 2>&1 || { cat create_config.log >&2; exit 1; }
echo "== log"; cat create_config.log
echo "== files"; find . -type f | sort
for y in *.yaml; do echo "== $y"; cat "$y"; done
