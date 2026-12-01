#!/usr/bin/env bash
# phase2_peek.sh - read-only: disassemble one program's code area into scratch/ for inspection.
# Usage: bash phase2_peek.sh <path-relative-to-game/extracted> <name>
# Uses spimdisasm singleFileDisasm (pinned 1.42.5) on the bytes after the 0x800 header.
set -euo pipefail
REL="$1"; NAME="$2"
R="$HOME/re1-decomp"
S="$R/scratch/peek_$NAME"
mkdir -p "$S"
IN="$R/game/extracted/$REL"
read -r VRAM < <(python3 -I -c 'import struct,sys; print(hex(struct.unpack_from("<I", open(sys.argv[1],"rb").read(0x20), 0x18)[0]))' "$IN")
tail -c +2049 "$IN" > "$S/code.bin"
"$HOME/re1-tools/venv/bin/spimdisasm" singleFileDisasm "$S/code.bin" "$S/out" --vram "$VRAM" > "$S/spimdisasm.log" 2>&1 || { cat "$S/spimdisasm.log" >&2; exit 1; }
echo "vram $VRAM, code bytes $(stat -c %s "$S/code.bin")"
find "$S/out" -type f | sort
