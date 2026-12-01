#!/usr/bin/env bash
# Install the ghidra_psx_ldr extension by the documented manual method:
# extract it into <GhidraInstallDir>/Ghidra/Extensions (GettingStarted.md).
set -euo pipefail
E="$HOME/re1-tools/ghidra/ghidra_12.2_PUBLIC/Ghidra/Extensions"
SRC="$HOME/re1-tools/ghidra-ext/ghidra_psx_ldr"
[[ -d "$E" ]] || { echo "missing $E" >&2; exit 1; }
[[ -d "$SRC" ]] || { echo "missing $SRC" >&2; exit 1; }
if [[ -e "$E/ghidra_psx_ldr" ]]; then echo "REFUSING: already installed at $E/ghidra_psx_ldr" >&2; exit 1; fi
cp -r "$SRC" "$E/"
echo "== extension.properties"; cat "$E/ghidra_psx_ldr/extension.properties"
echo "== contents"; ls "$E/ghidra_psx_ldr"
