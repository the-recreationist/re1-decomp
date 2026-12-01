#!/usr/bin/env bash
# clean_build_check.sh - INTEGRITY check 10 / TESTING.md "Reproducibility": rebuild every program
# from a FRESH CLONE of the committed repository, with only the original disc files added.
# Nothing from the working copy's asm/, build/ or include/ outputs is used.
# Usage: bash clean_build_check.sh            (clones the local repo at HEAD)
set -euo pipefail
SRC="$HOME/re1-decomp"
T=$(mktemp -d /tmp/re1_clean.XXXXXX)
trap 'rm -rf "$T"' EXIT
HEAD=$(git -C "$SRC" rev-parse HEAD)
git clone -q --no-hardlinks "$SRC" "$T/repo"
git -C "$T/repo" checkout -q "$HEAD"
echo "fresh clone of $HEAD in $T/repo"
# The build directory must start empty in the clone (nothing generated is tracked).
for d in asm build; do
    [[ ! -e "$T/repo/$d" ]] || { echo "UNEXPECTED: $d/ exists in a fresh clone" >&2; exit 1; }
done
# Add only the original disc files the build reads (game data is never in git).
mkdir -p "$T/repo/game"
cp -r "$SRC/game/extracted" "$T/repo/game/extracted"
cp "$SRC/game/extracted_sha1.txt" "$T/repo/game/"
( cd "$T/repo" && sha1sum --quiet -c checksums/original_programs.sha1 ) || { echo "copied originals do not match their pinned SHA-1" >&2; exit 1; }
START=$(date +%s)
RE1_REPO="$T/repo" bash "$T/repo/tools-setup/build_all.sh"
# Every output must be newer than this run's start.
old=$(find "$T/repo/build" -name '*.bin' ! -newermt "@$START" | wc -l)
[[ "$old" -eq 0 ]] || { echo "STALE OUTPUTS in clean build: $old" >&2; exit 1; }
echo "CLEAN BUILD CHECK PASSED for commit $HEAD"
