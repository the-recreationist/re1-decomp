#!/usr/bin/env bash
# Read-only: print the dependency declarations of the helper tools.
cd ~/re1-tools/src
for d in m2c asm-differ decomp-permuter maspsx; do
    echo "== $d"
    ls "$d" | tr '\n' ' '; echo
    for f in requirements.txt pyproject.toml setup.py; do
        if [[ -f "$d/$f" ]]; then
            echo "-- $f"
            grep -inE 'depend|requires|python|^[a-zA-Z0-9_.-]+ *([<>=~!]|$)' "$d/$f" | sed -n '1,25p'
        fi
    done
done
