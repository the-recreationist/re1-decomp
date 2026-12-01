# Research First

Other people have already solved many of the problems this project will face: PS1 build setups, compiler identification, Sony library matching, and stubborn matching patterns. This file sets out where to look and when, so time is not wasted rediscovering known answers.

---

## Where to look, in order

1. **This project's own notes.** `docs/KNOWLEDGE.md` and `docs/STUBBORN.md`. Always first.
2. **Reference decompilation projects for PS1.** Study their configs, build systems, documented patterns, and matched code:
   - Castlevania: Symphony of the Night decomp (sotn-decomp). The model for modern PS1 project setup, and a source of matched Sony library code.
   - Silent Hill decomp. Fully matched, a late-1990s PS1 game, horror genre, similar era to RE1.
   - Soul Reaver decomp (soul-re). Has a decompilation reference document that breaks down common code patterns.
   - PSY-Q library decompilation work and the PSY-Z SDK, for Sony library code.
   - Any Capcom PS1 decompilation that exists at the time of research. Search for one at the start of phase 3 and record the result either way.
3. **decomp.me.** Search for matched examples compiled with the same compiler and settings. Useful for both setup questions and specific stubborn patterns.
4. **Resident Evil format documentation.** Fans have documented classic Resident Evil room files, scripts, and data formats for many years. Search for this before working out any format by hand.
5. **Other versions of RE1.** The PC port has been reverse-engineered by fans for years (for example, through the Classic REbirth patch), and the original 1996 PS1 release and the Japanese release are close relatives of the Director's Cut. These are references for working out what functions and data do. They are never matching targets, and nothing from them is copied without a license check.
6. **Tool documentation.** The upstream documentation for each tool in `docs/TOOLCHAIN.md`, at the pinned version.

Before relying on any outside source, record what was used and where in `docs/KNOWLEDGE.md`. If two sources disagree, record both and test.

## When research is required

1. **Before each phase.** Every phase in `docs/PLAN.md` begins with a research step. Record findings before starting work.
2. **Before writing any tool.** Check whether one already exists. If it does and is suitable, propose it to the owner for approval rather than writing a new one.
3. **Before working out any file format.** Check existing documentation first.
4. **After 3 failed attempts to match a function.** Stop guessing. Search reference projects and decomp.me for the same instruction pattern.
5. **When something unexpected happens.** An odd compiler output, a strange data layout, a tool error: search for it before experimenting.

## Handling a stubborn function

1. Up to 3 matching attempts, each recorded briefly.
2. Research: reference projects and decomp.me, for the same pattern.
3. Apply anything found, up to 3 more attempts.
4. A time-boxed permuter run. Set the time limit before starting, and record it.
5. If still unmatched: log it in `docs/STUBBORN.md` with everything tried.
6. It may now be uploaded to decomp.me for help (approved by the owner). Record the link in `docs/STUBBORN.md`.
7. Move on. Come back after more of the game is matched, since related functions often reveal the trick.

## Copying versus learning

- Learning a technique from another project: always fine. Record the source in `docs/KNOWLEDGE.md`.
- Copying actual code from another project: check its license first, record the license and source in `docs/DECISIONS.md`, and get the owner's approval if the license is unclear.
