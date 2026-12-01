#!/usr/bin/env bash
# phase2_main_bounds.sh - read-only: show the disassembly around the candidate section boundaries
# of the main program (start of code, end of code, and the isolated jr ra block at 0x800A5xxx).
set -euo pipefail
D="$HOME/re1-decomp/scratch/peek_main/objdump.txt"
show() { echo "== $1"; awk -v a="$2" -v b="$3" '{ addr=substr($1,1,8) } addr>=a && addr<=b' "$D"; }
# Last bytes of read-only data and first code: look for the first function prologue (addiu sp,sp,-N).
echo "== first 'addiu sp,sp,-' lines"
grep -nE 'addiu\s+sp,sp,-' "$D" | awk 'NR<=3'
show "before first prologue" 80011c00 80011ca8
echo "== last 'jr ra' lines before 0x8008c000"
awk '{ addr=substr($1,1,8) } addr<"8008c000" && /jr\tra/ { l[++n]=$0 } END { for (i=n-2;i<=n;i++) print l[i] }' "$D"
show "right after the last return" 8008aab0 8008ab10
show "isolated block 0x800A55E0-0x800A5640" 800a55e0 800a5640
