#!/usr/bin/env bash
# batch_stages.sh - phase 2 batch: generate configs for STAGE1..STAGE7 and round-trip each.
# Stops at the first failure (CLAUDE.md 2a). Configs already present are not overwritten.
set -euo pipefail
R="$HOME/re1-decomp"
for i in 1 2 3 4 5 6 7; do
    n="stage$i"; up="STAGE$i.EXE"
    if [[ ! -f "$R/config/us_dc/$n.yaml" ]]; then
        python3 -I "$R/tools-setup/gen_overlay_config.py" write "$R/game/extracted/PSX/PROG2/$up" "$n" "game/extracted/PSX/PROG2/$up" "$R"
    fi
    echo "== round trip $n"
    bash "$R/tools-setup/roundtrip.sh" "$n" | grep -E '^(Split|result|expected|size)'
done
echo "BATCH DONE: STAGE1 to STAGE7 all MATCH"
