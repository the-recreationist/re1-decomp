#!/usr/bin/env bash
# commit_checked.sh - stage everything, run the integrity checks on what is staged, commit, back up.
# Usage: bash commit_checked.sh "commit message" [path ...]
#   With paths: stages only those paths (so unfinished work elsewhere is never swept in).
#   Without paths: stages everything (git add -A).
# Refuses to commit if any check fails. (More checks are added to this list as they are built.)
set -euo pipefail
MSG="${1:?commit message required}"
shift
R="$HOME/re1-decomp"
cd "$R"
if [[ $# -gt 0 ]]; then git add -- "$@"; else git add -A; fi
if git diff --cached --quiet; then echo "nothing to commit"; exit 0; fi
echo "== staged"; git diff --cached --name-status
echo "== all integrity checks on the staged content (tools/integrity/run_all.sh, docs/INTEGRITY.md)"
MSGFILE=$(mktemp)
printf '%s\n' "$MSG" > "$MSGFILE"
bash tools/integrity/run_all.sh --staged --msg "$MSGFILE"
rm -f "$MSGFILE"
# The installed pre-commit and commit-msg hooks run their own checks again during the commit.
git commit -q -m "$MSG"
git log --oneline -1
bash tools-setup/backup_to_nas.sh
