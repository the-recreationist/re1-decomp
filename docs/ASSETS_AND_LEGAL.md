# Assets and Legal

The project follows the practice established decompilation projects use: the repository contains only original code, configuration, tools, and documentation. Every person building it supplies their own copy of the game.

## Never in the repository

- The disc image, in any format.
- Files extracted from the disc: executables, overlays, room files, graphics, sound, movies.
- Assembly or data files generated from the game by splat. These contain the game's code and data, and are regenerated locally from the user's own disc.
- Screenshots or recordings that are mainly game content.
- Anything leaked or obtained from anywhere other than the user's own disc.

## Allowed in the repository

- C source written for this project.
- splat configuration files, linker scripts, and build files that contain no game data.
- Tools and scripts written for this project.
- Documentation, including notes on how the game works.
- The expected checksums, since checksums contain no game data.

## Setup at phase 0

1. Create a single folder, outside the tracked source, where the disc image and all extracted and generated game files live.
2. Add ignore rules so git never tracks that folder, disc image file types, or generated assembly and data.
3. Test it: place a dummy file in the ignored folder and confirm git does not see it.
4. Before every commit, confirm no game data is staged.

## Repository and backups

- The repository becomes public on GitHub after Gate 2 (decided by the owner 2026-11-30). The public history starts from a cleaned snapshot; the earlier private history is kept only on the owner's NAS. Private details (paths, machine details, provenance notes) live in the ignored private/ folder and are never published.
- The repository and the game data folder are both backed up to the owner's NAS. The disc image is never stored in the repository or any public place.
- decomp.me uploads of individual stubborn functions are approved, following `docs/RESEARCH_FIRST.md`. This is normal practice in the decompilation community. Whole files or the full program are never uploaded.

## Code from other projects

See `docs/RESEARCH_FIRST.md`. Learning techniques is fine. Copying code needs a license check, recorded in `docs/DECISIONS.md`.
