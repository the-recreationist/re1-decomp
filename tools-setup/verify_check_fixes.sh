#!/usr/bin/env bash
# verify_check_fixes.sh - after the owner approved two protected-check fixes (2026-11-30):
# run both self-tests, and only if both pass, regenerate the protected manifest and run all checks.
set -uo pipefail
R="$HOME/re1-decomp"
cd "$R"
echo "== self-test: no-game-bytes check"
bash tools-setup/test_integrity_no_game_bytes.sh; a=$?
echo "== self-test: integrity suite"
bash tools/integrity/self_test.sh > /tmp/suite_selftest.txt 2>&1; b=$?
grep -E '^\s*FAIL' /tmp/suite_selftest.txt | grep -v 'check_' | head -20
grep -cE '^\s*PASS' /tmp/suite_selftest.txt | sed 's/^/suite PASS lines: /'
tail -1 /tmp/suite_selftest.txt
if [[ $a -ne 0 ]]; then echo "STOP: no-game-bytes self-test failed"; exit 1; fi
# The suite self-test ends with a real-repo run that fails until the manifest is regenerated;
# so judge it by its planted cases: no FAIL line other than the real-repo lines.
# Lines "FAIL  <number> <check name> (exit N)" are run_all.sh summary lines from that real-repo run.
if grep -E '^\s*FAIL' /tmp/suite_selftest.txt | grep -vE 'real repo|^\s*FAIL  check_|^\s*FAIL  [0-9]+(\+[0-9]+)? ' >/dev/null; then
    echo "STOP: a planted case in the suite self-test failed"; exit 1
fi
echo "== regenerate protected manifest (approved changes) and run all checks"
python3 -I tools/integrity/check_protected.py --generate "$R"
bash tools/integrity/run_all.sh
