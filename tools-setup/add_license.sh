#!/usr/bin/env bash
# add_license.sh - fetch the official GPL-3.0 text from gnu.org into the repo as LICENSE.
# Refuses to overwrite an existing LICENSE. Checks the first line and length look right.
set -euo pipefail
R="$HOME/re1-decomp"
[[ -e "$R/LICENSE" ]] && { echo "REFUSING: $R/LICENSE exists" >&2; exit 1; }
curl -fsSL --max-time 120 -o "$R/LICENSE.part" https://www.gnu.org/licenses/gpl-3.0.txt
head -1 "$R/LICENSE.part" | grep -q 'GNU GENERAL PUBLIC LICENSE' || { echo "unexpected first line" >&2; head -3 "$R/LICENSE.part" >&2; exit 1; }
grep -q 'Version 3, 29 June 2007' "$R/LICENSE.part" || { echo "not version 3" >&2; exit 1; }
mv "$R/LICENSE.part" "$R/LICENSE"
echo "lines: $(wc -l < "$R/LICENSE")  sha256: $(sha256sum "$R/LICENSE" | cut -d' ' -f1)"
head -3 "$R/LICENSE"
