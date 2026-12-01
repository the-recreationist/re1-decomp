#!/usr/bin/env bash
# commit_msg_hook.sh - git commit-msg hook body: the checks that need the commit message.
#   check_weakening.py  weakened-check scan of the staged diff ("Approved-by: owner" to allow)
#   check_commit.py     commit size ("Mechanical: <command>"), protected paths
#                       ("Approved-by: owner"), and no mixing of source and protected files
# Usage (by git): commit_msg_hook.sh <commit message file>. Any failure stops the commit.
set -uo pipefail
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit 2
REPO=$(cd "$HERE/../.." && pwd) || exit 2
MSGFILE=${1:?commit message file required}
bad=0
python3 -I -B "$HERE/check_weakening.py" "$REPO" --msg "$MSGFILE"
[[ $? -eq 0 ]] || bad=1
python3 -I -B "$HERE/check_commit.py" "$REPO" --msg "$MSGFILE"
[[ $? -eq 0 ]] || bad=1
if [[ $bad -ne 0 ]]; then
    echo "commit-msg: integrity checks failed; commit refused" >&2
    exit 1
fi
