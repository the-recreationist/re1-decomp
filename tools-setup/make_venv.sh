#!/usr/bin/env bash
# make_venv.sh - create the project Python venv at ~/re1-tools/venv and install the pinned tools.
# splat64 and spimdisasm come from the verified local wheels; their dependencies and
# asm-differ's / permuter's small dependencies come from PyPI, and every resolved version
# is written to ~/re1-tools/venv-freeze.txt so it can be pinned in TOOLCHAIN.md.
# pynacl is deliberately NOT installed: it only serves permuter@home (uploads to remote servers, not approved).
set -euo pipefail
V="$HOME/re1-tools/venv"
DL="$HOME/re1-tools/downloads"
if [[ -e "$V" ]]; then echo "REFUSING: $V already exists" >&2; exit 1; fi
python3 -m venv "$V"
"$V/bin/python" -m pip install --quiet --upgrade pip
"$V/bin/python" -m pip install \
    "$DL/spimdisasm-1.42.5-py3-none-any.whl" \
    "$DL/splat64-0.50.1-py3-none-any.whl[mips]" \
    colorama watchdog levenshtein cxxfilt \
    toml
"$V/bin/python" -m pip check
"$V/bin/python" -m pip freeze > "$HOME/re1-tools/venv-freeze.txt"
echo "== freeze"; cat "$HOME/re1-tools/venv-freeze.txt"
echo "VENV DONE"
