#!/usr/bin/env bash
# init_repo.sh - phase 0 step 6: create the project repo in WSL, copy the docs in,
# and prove the ignore rules keep game data out (Gate 0 test). Stops on first error.
# Required environment variables (no defaults, so no personal path or identity is stored here):
#   RE1_WIN_REPO   the Windows-side project folder as WSL sees it (for example /mnt/c/<folder>/re1-decomp)
#   RE1_GIT_NAME   the name for this repo's git commits
#   RE1_GIT_EMAIL  the email address for this repo's git commits
set -euo pipefail
R="$HOME/re1-decomp"
for v in RE1_WIN_REPO RE1_GIT_NAME RE1_GIT_EMAIL; do
    if [[ -z "${!v:-}" ]]; then echo "init_repo.sh: $v is not set (see the top of this script)" >&2; exit 1; fi
done
WIN="$RE1_WIN_REPO"
if [[ ! -d "$WIN" ]]; then echo "init_repo.sh: RE1_WIN_REPO is not a folder: $WIN" >&2; exit 1; fi
if [[ -e "$R/.git" ]]; then echo "REFUSING: $R/.git already exists" >&2; exit 1; fi
mkdir -p "$R"
# Copy docs, rules, ignore file and setup scripts; normalise line endings to LF.
for f in CLAUDE.md README.md .gitignore; do tr -d '\r' < "$WIN/$f" > "$R/$f"; done
mkdir -p "$R/docs" "$R/research" "$R/tools-setup"
for f in "$WIN"/docs/*.md; do tr -d '\r' < "$f" > "$R/docs/$(basename "$f")"; done
for f in "$WIN"/research/*.md; do tr -d '\r' < "$f" > "$R/research/$(basename "$f")"; done
for f in "$WIN"/tools-setup/*.sh "$WIN"/tools-setup/*.ps1 "$WIN"/tools-setup/*.tsv "$WIN"/tools-setup/*.txt "$WIN"/tools-setup/*.log; do
    tr -d '\r' < "$f" > "$R/tools-setup/$(basename "$f")"
done
mkdir -p "$R/game"
cd "$R"
git init -q -b main
git config user.name "$RE1_GIT_NAME"
git config user.email "$RE1_GIT_EMAIL"

echo "== ignore test: placing dummy files where game data would go"
echo dummy > game/dummy_test.txt
echo dummy > game/disc_test.bin
echo dummy > test_disc.bin
echo dummy > SLUS_005.51
mkdir -p asm && echo dummy > asm/test.s
st=$(git status --porcelain --untracked-files=all)
leak=$(printf '%s\n' "$st" | grep -E 'game/|\.bin|SLUS_|asm/' || true)
if [[ -n "$leak" ]]; then echo "IGNORE TEST FAILED, git sees:" >&2; echo "$leak" >&2; exit 1; fi
for p in game/dummy_test.txt game/disc_test.bin test_disc.bin SLUS_005.51 asm/test.s; do
    git check-ignore -q "$p" || { echo "IGNORE TEST FAILED: $p not ignored" >&2; exit 1; }
done
if git add game/dummy_test.txt 2>/dev/null; then echo "IGNORE TEST FAILED: git add accepted game/dummy_test.txt" >&2; exit 1; fi
echo "IGNORE TEST PASSED: git ignores all 5 dummy files and refuses 'git add game/dummy_test.txt'"
rm -f game/dummy_test.txt game/disc_test.bin test_disc.bin SLUS_005.51 asm/test.s; rmdir asm

git add -A
echo "== staged files"; git diff --cached --name-only
bad=$(git diff --cached --name-only | grep -E '^game/|\.(bin|cue|iso|7z|zip)$|SLUS_|^asm/' || true)
if [[ -n "$bad" ]]; then echo "GAME DATA STAGED, aborting: $bad" >&2; exit 1; fi
git commit -q -m "Project setup: rules, docs, research notes and toolchain setup scripts; no game data."
git log --oneline
echo "REPO DONE"
