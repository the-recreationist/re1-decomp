#!/usr/bin/env bash
# pre_commit_hook.sh - git pre-commit hook body: run the integrity checks on what is staged.
# The checks that need the commit message (weakening scan, commit size, protected paths)
# run in commit_msg_hook.sh, because a pre-commit hook cannot read the message.
# Installed by install_hook.sh. Any failure stops the commit.
set -uo pipefail
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit 2
bash "$HERE/run_all.sh" --staged --pre-commit
rc=$?
if [[ $rc -ne 0 ]]; then
    echo "pre-commit: integrity checks failed; commit refused" >&2
    exit 1
fi
