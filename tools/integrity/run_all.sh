#!/usr/bin/env bash
# run_all.sh - run every integrity check (docs/INTEGRITY.md) on the repo this script is in.
# Usage: bash run_all.sh [--staged] [--pre-commit] [--msg FILE]
#   --staged      text checks read the index (what a commit would hold), not the working tree
#   --pre-commit  leave out the weakening check; the commit-msg hook runs it with the message
#   --msg FILE    commit message file, passed to the weakening check (for its approval line)
# Prints one summary line per check and an overall PASS or FAIL. The number of checks that
# ran is compared with the pinned counts below (INTEGRITY item 12): a check that is removed
# or skipped makes the run FAIL.
# Exit 0 = every check passed and the count is right; 1 = anything else; 2 = bad usage.
set -uo pipefail
EXPECTED_FULL=7
EXPECTED_PRE_COMMIT=6

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit 2
REPO=$(cd "$HERE/../.." && pwd) || exit 2
STAGED=()
MSG=()
PRE=0
while (($#)); do
    case "$1" in
        --staged) STAGED=(--staged) ;;
        --pre-commit) PRE=1 ;;
        --msg) [[ $# -ge 2 ]] || { echo "run_all.sh: --msg needs a file" >&2; exit 2; }; MSG=(--msg "$2"); shift ;;
        *) echo "run_all.sh: unknown argument $1" >&2; exit 2 ;;
    esac
    shift
done

ran=0
failed=0
summary=()
run_check() {
    local name=$1 rc status
    shift
    echo "== $name"
    python3 -I -B "$@"
    rc=$?
    ran=$((ran + 1))
    case $rc in
        0) status="PASS " ;;
        1) status="FAIL "; failed=$((failed + 1)) ;;
        *) status="ERROR"; failed=$((failed + 1)) ;;
    esac
    summary+=("$status $name (exit $rc)")
}

run_check "1 no game bytes"       "$REPO/tools-setup/integrity_no_game_bytes.py" "$REPO" "${STAGED[@]}"
run_check "2 binary inclusion"    "$HERE/check_incbin.py" "$REPO" "${STAGED[@]}"
run_check "3 assembly inside C"   "$HERE/check_asm_in_c.py" "$REPO" "${STAGED[@]}"
run_check "8 tool manifest"       "$HERE/check_tool_manifest.py" "$REPO"
run_check "9 protected files"     "$HERE/check_protected.py" "$REPO"
run_check "13+14 Sony and assets" "$HERE/check_sony_and_assets.py" "$REPO" "${STAGED[@]}"
if [[ $PRE -eq 0 ]]; then
    run_check "12 weakened checks"    "$HERE/check_weakening.py" "$REPO" "${MSG[@]}"
    expected=$EXPECTED_FULL
else
    echo "== 12 weakened checks: left to the commit-msg hook, which has the commit message"
    expected=$EXPECTED_PRE_COMMIT
fi

echo "== summary"
for s in "${summary[@]}"; do echo "$s"; done
result=PASS
if [[ $ran -ne $expected ]]; then
    echo "COUNT MISMATCH: $ran checks ran, $expected expected"
    result=FAIL
fi
[[ $failed -eq 0 ]] || result=FAIL
echo "INTEGRITY $result: $ran of $expected checks ran, $failed failed"
[[ $result == PASS ]]
