#!/usr/bin/env bash
# test_gen_overlay_config.sh - the generator must reproduce the segment offsets of the five
# hand-written, already-matching configs exactly; and must refuse a program whose entry is not a stub.
set -uo pipefail
R="$HOME/re1-decomp"
G="$R/tools-setup/gen_overlay_config.py"
fail=0
for n in logo prologue title select ending; do
    up=$(echo "$n" | tr a-z A-Z)
    got=$(python3 -I "$G" layout "$R/game/extracted/PSX/PROG2/$up.EXE")
    # Offsets from the hand config, in the same text form.
    want=$(python3 -I - "$R/config/us_dc/$n.yaml" <<'PY'
import re, sys
t = open(sys.argv[1]).read()
parts = []
for off, kind in re.findall(r"- \[(0x[0-9A-Fa-f]+), (rodata|asm|data|pad), ", t):
    parts.append(f"{kind} 0x{int(off,16):X}")
end = re.findall(r"^  - \[(0x[0-9A-Fa-f]+)\]$", t, re.M)
parts.append(f"end 0x{int(end[-1],16):X}")
print(", ".join(parts))
PY
)
    if [[ "$got" == "$want" ]]; then echo "PASS  $n: $got"; else echo "FAIL  $n: generator '$got' vs hand '$want'"; fail=1; fi
done
# Negative: the main program's entry point is not an overlay stub, so the generator must refuse.
if python3 -I "$G" layout "$R/game/extracted/SLUS_005.51" >/tmp/gen_neg.txt 2>&1; then
    echo "FAIL  main program was accepted: $(cat /tmp/gen_neg.txt)"; fail=1
else
    echo "PASS  main program refused: $(tail -1 /tmp/gen_neg.txt)"
fi
echo "GENERATOR TEST $([[ $fail -eq 0 ]] && echo PASSED || echo FAILED)"
exit $fail
