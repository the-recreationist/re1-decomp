#!/usr/bin/env bash
# phase2_gp_uses.sh - read-only: count and list instructions that read or write memory through $gp
# inside the code range of the main program's objdump (from phase2_peek.sh + objdump).
set -uo pipefail
D="$HOME/re1-decomp/scratch/peek_main/objdump.txt"
awk '{ addr=substr($1,1,8) } addr>="80011ca0" && addr<"8008aacc" && /\(gp\)/' "$D" > /tmp/gp_uses.txt
echo "gp-relative memory accesses in code: $(wc -l < /tmp/gp_uses.txt)"
awk 'NR<=15' /tmp/gp_uses.txt
echo "== other uses of gp in code (setting it, moving it)"
awk '{ addr=substr($1,1,8) } addr>="80011ca0" && addr<"8008aacc" && /[ ,]gp/ && !/\(gp\)/' "$D" | awk 'NR<=15'
