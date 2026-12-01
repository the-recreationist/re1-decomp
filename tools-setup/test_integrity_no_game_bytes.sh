#!/usr/bin/env bash
# test_integrity_no_game_bytes.sh - self-test for integrity_no_game_bytes.py on known cases.
# Positive controls MUST be flagged; negative controls MUST pass. Then the real repo is scanned.
set -uo pipefail
R="$HOME/re1-decomp"
CHK="$R/tools-setup/integrity_no_game_bytes.py"
T=$(mktemp -d)
EX="$R/game/extracted"
fail=0

# Positive 1: 64 raw bytes from LOGO.EXE (offset 0x900) buried at an odd offset in text.
{ printf 'abc'; dd if="$EX/PSX/PROG2/LOGO.EXE" bs=1 skip=$((0x900)) count=64 status=none; printf 'tail text\n'; } > "$T/pos_raw.dat"
# Positive 2: 48 bytes of STAGE1.EXE code written as a C array of 32-bit hex words.
python3 -I - "$EX/PSX/PROG2/STAGE1.EXE" > "$T/pos_array.c" <<'PY'
import sys
d = open(sys.argv[1], "rb").read()[0x2000:0x2030]
w = [int.from_bytes(d[i:i+4], "little") for i in range(0, len(d), 4)]
print("static const unsigned int blob[] = {" + ", ".join(f"0x{x:08X}" for x in w) + "};")
PY
# Positive 3: 40 bytes of the main program as an assembler .byte list.
python3 -I - "$EX/SLUS_005.51" > "$T/pos_bytes.s" <<'PY'
import sys
d = open(sys.argv[1], "rb").read()[0x10000:0x10028]
print(".byte " + ", ".join(str(b) for b in d))
PY
# Positive 4: a whole disc data file under another name.
cp "$EX/PSX/DATA/BIO.TIM" "$T/pos_wholefile.bin"
# Negative 1: an ordinary project document. Negative 2: a long run of zero bytes.
cp "$R/CLAUDE.md" "$T/neg_doc.md"
head -c 4096 /dev/zero > "$T/neg_zeros.dat"
# Negative 3: a text list of small numbers equal to a real 0/1 flag table in SLUS_005.51
# (offset 0x9CB8C as words: 0,0,0,1,1,1,1,1). Such low-variety runs are not evidence of copying.
printf 'counts = [0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 1]\n' > "$T/neg_flags.txt"

run() { python3 -I "$CHK" "$R" --extra "$1" 2>&1; }
for p in pos_raw.dat pos_array.c pos_bytes.s pos_wholefile.bin; do
    out=$(run "$T/$p"); rc=$?
    if [[ $rc -eq 1 ]] && grep -q "$T/$p" <<<"$out"; then echo "PASS  flagged $p"; else echo "FAIL  did not flag $p (exit $rc)"; echo "$out" | tail -3; fail=1; fi
done
for n in neg_doc.md neg_zeros.dat neg_flags.txt; do
    out=$(run "$T/$n"); rc=$?
    if [[ $rc -eq 0 ]]; then echo "PASS  clean $n"; else echo "FAIL  false alarm on $n (exit $rc)"; echo "$out" | tail -3; fail=1; fi
done
echo "== real repo scan"
python3 -I "$CHK" "$R"; rc=$?
[[ $rc -eq 0 ]] || fail=1
rm -rf "$T"
echo "SELF-TEST $([[ $fail -eq 0 ]] && echo PASSED || echo FAILED)"
exit $fail
