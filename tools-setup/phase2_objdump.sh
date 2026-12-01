#!/usr/bin/env bash
# phase2_objdump.sh - read-only: raw objdump disassembly of a scratch code.bin (made by phase2_peek.sh).
# Usage: bash phase2_objdump.sh <name> <vram-hex>
set -euo pipefail
S="$HOME/re1-decomp/scratch/peek_$1"
mipsel-linux-gnu-objdump -D -b binary -m mips:3000 -EL --adjust-vma="$2" "$S/code.bin" > "$S/objdump.txt"
echo "lines: $(wc -l < "$S/objdump.txt")"
echo "== function returns (jr ra) with addresses"
grep -nE 'jr\s+ra' "$S/objdump.txt" | head -40
echo "== gp register uses"
grep -cE '\bgp\b' "$S/objdump.txt" || true
grep -nE '\bgp\b' "$S/objdump.txt" | head -10
echo "== frame-pointer setup (move s8/fp,sp)"
grep -nE 'move\s+(s8|fp),sp' "$S/objdump.txt" | head -10
echo "== last 25 lines"
tail -25 "$S/objdump.txt"
