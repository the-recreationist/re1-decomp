#!/usr/bin/env bash
# commit_integrity_20261130.sh - commit the integrity check suite and the owner's approved changes.
# The owner approved on 2026-11-30 (docs/DECISIONS.md): building these checks; the three allow-list
# entries; fix 1 (game-bytes check ignores windows with fewer than 8 distinct bytes); fix 2
# (check_incbin ignores its own name); and the self-test line-number fix.
set -euo pipefail
MSG=$'Add integrity check suite and commit hooks (docs/INTEGRITY.md checks 2, 3, 8, 9, 12, 13, 14), approved allow-list entries and check fixes, Sony reuse decision, faster game-data backup.\n\nAll 7 checks pass. Self-tests: no-game-bytes 7 of 7 cases, suite 128 planted cases pass. Check fixes: game-bytes ignores 32-byte windows with fewer than 8 distinct bytes (all false alarms were 2-value flag tables; real code has 15 to 20); check_incbin ignores its own name; self-test computes the allow-list line number.\n\nAI-assisted: suite written by a subagent; reviewed, fixed and re-run by the main session.\n\nApproved-by: owner'
bash "$HOME/re1-decomp/tools-setup/commit_checked.sh" "$MSG" CLAUDE.md docs tools tools-setup
