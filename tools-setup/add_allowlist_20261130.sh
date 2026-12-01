#!/usr/bin/env bash
# add_allowlist_20261130.sh - add the three exceptions the owner approved on 2026-11-30
# (docs/DECISIONS.md, "Sony library code and integrity exceptions"), then regenerate the
# protected-files manifest (the allow-list is protected) and run every integrity check.
set -euo pipefail
R="$HOME/re1-decomp"
A="$R/tools/integrity/allowlist.txt"
if grep -q 'approved 2026-11-30 by owner' "$A"; then echo "entries already present; not adding twice" >&2; exit 1; fi
printf '%s\t%s\t%s\t%s\n' \
  check_asm_in_c 'include/include_asm.h' "splat's INCLUDE_ASM helper macros; needed while functions are still assembly, which still count as not decompiled" 'approved 2026-11-30 by owner' \
  check_incbin 'tools/integrity/*' 'the integrity checks, their self-test and manifests contain the words they search for' 'approved 2026-11-30 by owner' \
  check_sony_and_assets 'tools/integrity/tool_manifest.sha256' 'checksums of 9,245 tool files; 1.3 MB, over the 1 MB limit' 'approved 2026-11-30 by owner' \
  >> "$A"
echo "== allow-list entries"; grep -v '^#' "$A" | cat -A | cut -c1-140
cd "$R"
python3 -I tools/integrity/check_protected.py --generate
bash tools/integrity/run_all.sh
