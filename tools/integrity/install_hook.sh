#!/usr/bin/env bash
# install_hook.sh - install the pre-commit and commit-msg hooks into this repo's .git/hooks.
# Each installed hook is a two-line wrapper that runs the tracked (protected) script in
# tools/integrity/, so the hook logic itself stays under the protected-file manifest.
# Refuses to replace an existing hook that is not this wrapper. Run by the owner, or with the
# owner's approval. Known limit: "git commit --no-verify" skips both hooks; nothing here can stop it.
# Usage: bash tools/integrity/install_hook.sh
set -euo pipefail
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
HOOKS=$(git -C "$REPO" rev-parse --absolute-git-dir)/hooks
mkdir -p "$HOOKS"
install_one() {
    local hook=$1 script=$2 target="$HOOKS/$1" body
    body=$(printf '#!/usr/bin/env bash\nexec bash "$(git rev-parse --show-toplevel)/tools/integrity/%s" "$@"\n' "$script")
    if [[ -e $target ]] && [[ "$(cat "$target")" != "$body" ]]; then
        echo "install_hook.sh: $target already exists and is different; not replaced" >&2
        exit 1
    fi
    printf '%s\n' "$body" > "$target"
    chmod +x "$target"
    echo "installed $target -> tools/integrity/$script"
}
install_one pre-commit pre_commit_hook.sh
install_one commit-msg commit_msg_hook.sh
