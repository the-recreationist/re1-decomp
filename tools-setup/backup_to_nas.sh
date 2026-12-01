#!/usr/bin/env bash
# backup_to_nas.sh - back up the repo, the game data folder and the private notes folder to the NAS.
#   RE1_NAS (required) is the backup folder on the NAS as WSL sees it. It must already exist,
#   so a NAS that is not mounted is refused instead of being written to a local folder.
#   If RE1_NAS is not set and ~/re1-decomp/private/local_env.sh exists (private, never committed),
#   that file is read first; it is the place to set RE1_NAS for this machine.
#   Repo:      pushed to the bare repo  $RE1_NAS/repo-public.git  (remote "nas-public")
#   Game data: ~/re1-decomp/game/  copied to  $RE1_NAS/game/
#   Private:   ~/re1-decomp/private/  copied to  $RE1_NAS/private/  (skipped if there is none)
#              (only new or changed files are copied; every copied file is re-hashed on the NAS)
# Usage: RE1_NAS=<folder> bash backup_to_nas.sh            -> back up
#        RE1_NAS=<folder> bash backup_to_nas.sh restoretest -> back up, then prove a restore works
# Stops at the first error. Never deletes anything on the NAS.
set -euo pipefail
R="$HOME/re1-decomp"
if [[ -z "${RE1_NAS:-}" && -f "$R/private/local_env.sh" ]]; then
    source "$R/private/local_env.sh"
fi
if [[ -z "${RE1_NAS:-}" ]]; then
    echo "backup_to_nas.sh: RE1_NAS is not set; set it to the backup folder on the NAS (in the environment or in private/local_env.sh)" >&2
    exit 1
fi
NAS="$RE1_NAS"
[[ -d "$NAS" ]] || { echo "NAS backup folder not found (is the NAS mounted?): $NAS" >&2; exit 1; }
mkdir -p "$NAS/game"

# --- repo ---
# Since the fresh public start (2026-11-30) the working history is backed up to repo-public.git.
# The earlier private history stays, untouched, in repo.git (its main, plus a private-archive branch).
PUB="$NAS/repo-public.git"
if [[ ! -d "$PUB" ]]; then
    git init -q --bare -b main "$PUB"
    echo "created bare repo $PUB"
fi
cd "$R"
if ! git remote get-url nas-public >/dev/null 2>&1; then git remote add nas-public "$PUB"; fi
git push -q nas-public main
local_head=$(git rev-parse main)
nas_head=$(git --git-dir="$PUB" rev-parse main)
[[ "$local_head" == "$nas_head" ]] || { echo "REPO BACKUP MISMATCH: local $local_head nas $nas_head" >&2; exit 1; }
echo "repo backed up: main at $nas_head"

# --- game data and private notes ---
# Quick mode (default): a local state file records size, mtime and SHA-256 of each file as
# of its last VERIFIED copy. A file whose size and mtime are unchanged since then, and whose NAS
# copy still exists with the same size, is skipped without re-hashing the NAS copy.
# Full mode ("full" or "restoretest" argument): every file is re-hashed on both sides, as before.
MODE="quick"; [[ "${1:-}" == "full" || "${1:-}" == "restoretest" ]] && MODE="full"
# backup_area AREA STATE_FILE : verified copy of ~/re1-decomp/AREA/ to the NAS folder AREA/.
backup_area() {
    local area=$1 STATE=$2
    local -A ST=()
    local p s m h NEWSTATE copied=0 same=0 skipped=0 f rel dst size mtime prev ps pm ph src_hash
    if [[ -f "$STATE" ]]; then
        while IFS=$'\t' read -r p s m h; do ST["$p"]="$s $m $h"; done < "$STATE"
    fi
    NEWSTATE=$(mktemp)
    while IFS= read -r -d '' f; do
        rel="${f#"$R/$area/"}"
        dst="$NAS/$area/$rel"
        size=$(stat -c %s "$f"); mtime=$(stat -c %Y "$f")
        prev="${ST[$rel]:-}"
        if [[ "$MODE" == "quick" && -n "$prev" ]]; then
            read -r ps pm ph <<<"$prev"
            if [[ "$ps" == "$size" && "$pm" == "$mtime" && -f "$dst" && "$(stat -c %s "$dst")" == "$size" ]]; then
                printf '%s\t%s\t%s\t%s\n' "$rel" "$size" "$mtime" "$ph" >> "$NEWSTATE"
                skipped=$((skipped+1)); continue
            fi
        fi
        src_hash=$(sha256sum "$f" | cut -d' ' -f1)
        if [[ -f "$dst" ]] && [[ "$(sha256sum "$dst" | cut -d' ' -f1)" == "$src_hash" ]]; then
            same=$((same+1))
        else
            mkdir -p "$(dirname "$dst")"
            cp "$f" "$dst.part"
            [[ "$(sha256sum "$dst.part" | cut -d' ' -f1)" == "$src_hash" ]] || { echo "COPY VERIFY FAILED: $area/$rel" >&2; exit 1; }
            mv -f "$dst.part" "$dst"
            copied=$((copied+1))
        fi
        printf '%s\t%s\t%s\t%s\n' "$rel" "$size" "$mtime" "$src_hash" >> "$NEWSTATE"
    done < <(find "$R/$area" -type f -print0)
    mv -f "$NEWSTATE" "$STATE"
    echo "$area/ backed up ($MODE mode): $copied copied, $same verified identical, $skipped unchanged since last verified backup"
}
backup_area game "$HOME/re1-tools/backup_state.tsv"
if [[ -d "$R/private" ]]; then
    backup_area private "$HOME/re1-tools/backup_state_private.tsv"
else
    echo "private/ not present; nothing to back up there"
fi

# --- optional restore test ---
if [[ "${1:-}" == "restoretest" ]]; then
    tmp=$(mktemp -d)
    git clone -q "$PUB" "$tmp/repo"
    cmp "$tmp/repo/CLAUDE.md" "$R/CLAUDE.md" && echo "RESTORE TEST repo: CLAUDE.md restored from NAS is identical"
    f=$(find "$NAS/game" -type f -name '*.cue' | head -n1)
    [[ -n "$f" ]] || { echo "no .cue on NAS to test" >&2; exit 1; }
    cp "$f" "$tmp/restored.cue"
    cmp "$tmp/restored.cue" "$R/game/${f#"$NAS/game/"}" && echo "RESTORE TEST game data: $(basename "$f") restored from NAS is identical"
    rm -rf "$tmp"
fi
echo "BACKUP DONE"
