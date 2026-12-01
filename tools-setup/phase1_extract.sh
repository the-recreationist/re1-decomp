#!/usr/bin/env bash
# phase1_extract.sh - phase 1 steps 2-4: extract the disc, read SYSTEM.CNF, list and fingerprint every file.
# Extraction uses dumpsxiso the way the Silent Hill decomp does: -x <dir> -s <layout.xml> <image.bin>.
# Output goes only into the ignored game/ folder. Refuses to overwrite an existing extraction.
set -euo pipefail
G="$HOME/re1-decomp/game"
BIN="$G/disc/Resident Evil - Director's Cut (USA).bin"
OUT="$G/extracted"
DUMP="$HOME/re1-tools/mkpsxiso/mkpsxiso-2.30-Linux/bin/dumpsxiso"
[[ -f "$BIN" ]] || { echo "missing $BIN" >&2; exit 1; }
echo "d926cec7ac6a1665cc00039ab92dee6a6bebe824  $BIN" | sha1sum -c --quiet
echo "disc image SHA-1 OK"
if [[ -e "$OUT" ]]; then echo "REFUSING: $OUT already exists" >&2; exit 1; fi
"$DUMP" -x "$OUT" -s "$G/layout.xml" "$BIN" > "$G/dumpsxiso.log" 2>&1 || { echo "dumpsxiso FAILED, log:" >&2; cat "$G/dumpsxiso.log" >&2; exit 1; }
echo "== dumpsxiso log (last 15 lines)"; tail -15 "$G/dumpsxiso.log"
echo "== SYSTEM.CNF"
cat "$OUT/SYSTEM.CNF" 2>/dev/null || find "$OUT" -iname 'system.cnf' -exec cat {} \;
echo
echo "== file count and total size"
find "$OUT" -type f | wc -l
du -sh "$OUT"
echo "== top-level and directories"
find "$OUT" -maxdepth 2 | sort | sed "s|$OUT/||" | sed -n '1,80p'
# Full listing with sizes and SHA-1 for every file (game data, stays in game/).
( cd "$OUT" && find . -type f -print0 | sort -z | xargs -0 sha1sum ) > "$G/extracted_sha1.txt"
( cd "$OUT" && find . -type f -printf '%s\t%p\n' | sort -k2 ) > "$G/extracted_sizes.tsv"
echo "== extension counts"
sed 's/.*\///' "$G/extracted_sizes.tsv" | awk -F. 'NF>1{print toupper($NF)} NF==1{print "(none)"}' | sort | uniq -c | sort -rn
echo "PHASE1 EXTRACT DONE"
