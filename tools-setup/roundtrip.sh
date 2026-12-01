#!/usr/bin/env bash
# roundtrip.sh - phase 2: rebuild one program from splat's assembly and prove it matches.
# Usage: bash roundtrip.sh <name>          (name = config/us_dc/<name>.yaml, e.g. logo)
# Steps: wipe this program's asm/ and build/ output (no stale results), splat split, assemble
# every .s, link with splat's linker script, objcopy to a raw binary, then compare TWO ways:
# (1) SHA-1 against the permanent checksums/original_programs.sha1 entry,
# (2) byte-for-byte against the original file on disk (which must itself match its SHA-1).
# Exit 0 only if both comparisons pass. Any tool error stops the script (set -e).
set -euo pipefail
NAME="${1:?program name required}"
R="${RE1_REPO:-$HOME/re1-decomp}"   # RE1_REPO lets a fresh clone be built (clean build check)
VER="us_dc"
CFG="$R/config/$VER/$NAME.yaml"
PY="$HOME/re1-tools/venv/bin/python"
AS="mipsel-linux-gnu-as"
LD="mipsel-linux-gnu-ld"
OBJCOPY="mipsel-linux-gnu-objcopy"
ASFLAGS=(-EL -Iinclude -march=r3000 -mtune=r3000 -no-pad-sections -G0)
[[ -f "$CFG" ]] || { echo "missing $CFG" >&2; exit 1; }
cd "$R"
RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)-$$"
START_EPOCH=$(date +%s)

# Target path and SHA-1 come from the yaml; the SHA-1 must equal the permanent checksum entry.
TARGET=$(sed -n 's/^  target_path: *//p' "$CFG")
YSHA=$(sed -n 's/^sha1: *//p' "$CFG")
PSHA=$(awk -v t="$TARGET" '$2==t {print $1}' checksums/original_programs.sha1)
[[ -n "$PSHA" ]] || { echo "no permanent checksum for $TARGET" >&2; exit 1; }
[[ "$YSHA" == "$PSHA" ]] || { echo "yaml sha1 $YSHA differs from permanent $PSHA" >&2; exit 1; }
echo "$PSHA  $TARGET" | sha1sum -c --quiet || { echo "ORIGINAL ON DISK DOES NOT MATCH ITS PINNED SHA-1" >&2; exit 1; }

# 1. Clean this program's generated output.
rm -rf "asm/$VER/$NAME" "build/$VER/$NAME"

# 2. Split.
( cd "config/$VER" && "$PY" -m splat split "$NAME.yaml" ) > "/tmp/splat_$NAME.log" 2>&1 || { cat "/tmp/splat_$NAME.log" >&2; exit 1; }
grep -E '^Split|unknown:' "/tmp/splat_$NAME.log" || true

# 3. Assemble every .s into the object path the linker script expects (build/<ver>/<name>/<path>.s.o).
LDS="build/$VER/$NAME/$NAME.ld"
mapfile -t OBJS < <(grep -oE "build/$VER/$NAME/[^ ()]+\.s\.o" "$LDS" | sort -u)
[[ ${#OBJS[@]} -gt 0 ]] || { echo "no objects listed in $LDS" >&2; exit 1; }
for o in "${OBJS[@]}"; do
    s="${o#build/$VER/$NAME/}"; s="${s%.o}"
    [[ -f "$s" ]] || { echo "linker script wants $o but $s does not exist" >&2; exit 1; }
    mkdir -p "$(dirname "$o")"
    "$AS" "${ASFLAGS[@]}" -o "$o" "$s"
done
echo "assembled ${#OBJS[@]} file(s)"

# 4. Link and convert.
ELF="build/$VER/$NAME/$NAME.elf"
OUT="build/$VER/$NAME/$NAME.bin"
LDT=(-T "$LDS")
for f in "build/$VER/$NAME/undefined_syms_auto.txt" "build/$VER/$NAME/undefined_funcs_auto.txt"; do
    [[ -f "$f" ]] && LDT+=(-T "$f")
done
"$LD" -EL -nostdlib --no-check-sections -Map "build/$VER/$NAME/$NAME.map" "${LDT[@]}" -o "$ELF"
"$OBJCOPY" -O binary "$ELF" "$OUT"

# 5. Freshness: the output must be newer than this run's start.
OUT_EPOCH=$(stat -c %Y "$OUT")
[[ $OUT_EPOCH -ge $START_EPOCH ]] || { echo "STALE OUTPUT: $OUT older than this run" >&2; exit 1; }

# 6. Compare two ways.
GOT=$(sha1sum "$OUT" | cut -d' ' -f1)
SIZE_OUT=$(stat -c %s "$OUT"); SIZE_ORIG=$(stat -c %s "$TARGET")
result="MATCH"
if [[ "$GOT" != "$PSHA" ]]; then result="MISMATCH"; fi
if ! cmp -s "$OUT" "$TARGET"; then result="MISMATCH"; fi
{
    echo "run_id=$RUN_ID"
    echo "program=$NAME target=$TARGET"
    echo "expected_sha1=$PSHA built_sha1=$GOT"
    echo "size_original=$SIZE_ORIG size_built=$SIZE_OUT"
    echo "result=$result"
} | tee "build/$VER/$NAME/result.txt"
if [[ "$result" != "MATCH" ]]; then
    echo "== first differing bytes (offset, built, original)"
    cmp -l "$OUT" "$TARGET" 2>&1 | head -10 || true
    exit 1
fi
