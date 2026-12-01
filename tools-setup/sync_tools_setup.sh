#!/usr/bin/env bash
# sync_tools_setup.sh - copy scripts written on the Windows side into the WSL repo's tools-setup/,
# stripping Windows line endings. Lists what changed. Never deletes anything.
# RE1_WIN_TOOLS (required) is the Windows-side tools-setup folder as WSL sees it, for example
# /mnt/c/<folder>/re1-decomp/tools-setup. There is no default. If it is not set and
# ~/re1-decomp/private/local_env.sh exists (private, never committed), that file is read first.
# Run inside WSL as:  RE1_WIN_TOOLS=<that folder> bash tools-setup/sync_tools_setup.sh
set -euo pipefail
if [[ -z "${RE1_WIN_TOOLS:-}" && -f "$HOME/re1-decomp/private/local_env.sh" ]]; then
    source "$HOME/re1-decomp/private/local_env.sh"
fi
if [[ -z "${RE1_WIN_TOOLS:-}" ]]; then
    echo "sync_tools_setup.sh: RE1_WIN_TOOLS is not set; set it to the Windows-side tools-setup folder (for example /mnt/c/<folder>/re1-decomp/tools-setup), in the environment or in private/local_env.sh" >&2
    exit 1
fi
SRC="$RE1_WIN_TOOLS"
if [[ ! -d "$SRC" ]]; then
    echo "sync_tools_setup.sh: RE1_WIN_TOOLS is not a folder: $SRC" >&2
    exit 1
fi
DST="$HOME/re1-decomp/tools-setup"
for f in "$SRC"/*.sh "$SRC"/*.py "$SRC"/*.ps1; do
    [[ -f "$f" ]] || continue
    b=$(basename "$f")
    tmp=$(mktemp)
    tr -d '\r' < "$f" > "$tmp"
    if [[ ! -f "$DST/$b" ]] || ! cmp -s "$tmp" "$DST/$b"; then
        mv "$tmp" "$DST/$b"; echo "synced $b"
    else
        rm -f "$tmp"
    fi
done
