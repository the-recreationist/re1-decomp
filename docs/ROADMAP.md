# Roadmap

RE1 is the first project, and it pays for the ones after it. Capcom's survival horror games from this period share developers, an engine lineage, and most likely compilers and libraries. Everything learned on RE1 should be kept in a form the next project can reuse.

## Order (tentative, the owner decides)

1. **Resident Evil: Director's Cut (US).** Current project. Later, the 1998 Dual Shock version (SLUS-00747) is added as a second build target from the same source (decided 2026-11-30).
2. **Resident Evil 2.** Its engine grew from RE1's.
3. **Resident Evil 3: Nemesis.** Built on RE2's engine, so expected to share a large share of code with RE2.
4. **Dino Crisis.** Same company and era, but real-time 3D backgrounds, so more of its code is expected to be new.
5. **Dino Crisis 2.** Builds on Dino Crisis.

These relationships are expectations, not facts, until confirmed by comparing code.

## Later work on finished decomps

- **Accessibility mod:** speech for text and menus, audio cues for enemies and items, room-based navigation, built on the finished source.
- **Native PC port:** replacing PS1 graphics, sound, and disc code with PC equivalents.

## Keep reusable from the start

- **The matching tricks and compiler notes** in `docs/KNOWLEDGE.md`, written so they make sense outside RE1.
- **Tools** (extraction, verification scripts, room and script readers) written to handle other games through configuration, not hard-coded for RE1, where that adds little effort.
- **Library matching work,** since the same Sony library versions may appear in the later games.

## Estimates

Rough estimates only, to be replaced by measured numbers after Gate 5. RE1 full match: about 9 to 18 months of regular work. Later games are expected to take noticeably less, depending on how much code they share.
