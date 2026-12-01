#!/usr/bin/env bash
# regen_and_check.sh - regenerate the protected-files manifest after an APPROVED change to a
# protected file, then run every integrity check. Only use after the owner approved the change.
set -euo pipefail
R="$HOME/re1-decomp"
cd "$R"
python3 -I tools/integrity/check_protected.py --generate "$R"
bash tools/integrity/run_all.sh
