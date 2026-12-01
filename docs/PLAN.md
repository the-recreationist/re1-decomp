# Plan

Each phase ends with a **gate**: a specific check that must pass before the next phase starts. The owner confirms each gate is passed. No phase is skipped or overlapped without the owner's approval.

**Order change, 2026-11-30 (the owner, see DECISIONS.md):** the phases now run 0, 1, 2, 4, 3, 5, then the matching work. Phase 4 (Sony libraries) comes before phase 3 (compiler identification). Phase 4 keeps its full goal and its original Gate 4: identify AND match the Sony library code (or log functions as stubborn with reasons) before the compiler identification starts. The owner chose this on 2026-11-30 over "name now, match later", after hearing the pros and cons of each. In the matching work, the small stage programs are matched first, smallest first, then the main program. Phase 7's assembly round trip for each overlay moves into phase 2. The phase numbers below are kept as written so earlier references still make sense.

---

## Phase 0: Environment

Goal: a working Windows plus WSL setup with every approved tool installed at a pinned version.

Steps:
1. Record the PC's processor, memory, free disk space, and Windows version in `docs/TOOLCHAIN.md`.
2. Install WSL with an Ubuntu release. Record the version.
3. Put the project inside WSL's own file system, not on the Windows side, since builds run much faster there.
4. Install the tools listed in `docs/TOOLCHAIN.md`, and record their versions.
5. Run each tool's own basic self-check or help command to confirm it runs.
6. Set up the private git repository with the ignore rules from `docs/ASSETS_AND_LEGAL.md`.
7. Set up backups of the repository and the game data folder to the owner's NAS. Test a restore of one file to prove it works.
8. Choose and set up the phone notification method for failed unattended runs (see `docs/TOOLCHAIN.md`). Send one test notification and confirm with the owner that it arrived.

Gate 0: every tool runs and its version is recorded; the repository refuses to commit a test file placed where game data would go; a backup restore worked; and the owner received the test notification.

## Phase 1: Disc identification and extraction

Goal: know exactly which disc is being matched, and get its files out.

Steps:
1. Follow `docs/DISC_ID.md` to confirm the disc is Director's Cut (US) and record its fingerprints.
2. Extract the disc's files into the ignored folder.
3. Identify the main executable from the disc's boot configuration file.
4. List every other file and classify it as code (overlay), data, or media. Mark anything uncertain as uncertain.
5. Work out how the Director's Cut's game modes are built. The disc offers the original mode and an Arrange mode. Find out whether they use the same program and code or separate files, before any splitting. Record the evidence.

Gate 1: fingerprints recorded and confirmed against a preservation database, executable identified, every file on the disc listed with a classification or an "unknown" label, and the game mode question answered with evidence.

## Phase 2: Round trip in assembly

Goal: prove the build system can rebuild the original executable exactly, before writing any C.

Steps:
1. Research how other PS1 projects configured splat (see `docs/RESEARCH_FIRST.md`).
2. Write the splat configuration for the main executable.
3. Split it into assembly and data, then rebuild from that assembly alone.
4. Compare the rebuilt executable's checksum to the original.

Gate 2: the rebuilt executable matches the original checksum exactly, from assembly only. This is the foundation every later check stands on.

## Phase 3: Compiler identification

Goal: find the exact compiler version and settings Capcom used.

Steps:
1. Research which compiler versions and settings other PS1 projects from 1996 to 1998 used, especially Capcom titles if any exist.
2. Pick 3 to 5 small, simple functions from the game.
3. Compile candidate C for each under each candidate compiler and setting combination, and compare.
4. Record every combination tried and its result in `docs/KNOWLEDGE.md`.

Gate 3: at least 3 different game functions (not library functions) match exactly with one recorded compiler and settings combination, and the full build still passes.

## Phase 4: Sony libraries

**Order change, 2026-11-30 (owner):** only chunks 4.1 to 4.3 run now; then phase 3 (with chunk 4.4, the C pipeline and remaining checks), phase 5, and the main work on Capcom's code. Chunks 4.5 to 4.7 (matching Sony code) move to the end, before Gate 8. See DECISIONS.md.

Chunks approved by the owner 2026-11-30, each ending with a check before the next starts: 4.1 find the Sony code with the Ghidra PSX loader's signatures, method first proven on known routines; 4.2 record library versions; 4.3 split the main program's assembly at module boundaries (all 13 programs must still match, also from a fresh clone); 4.4 build the C pipeline and the integrity checks still marked planned (honest progress from the link map, approved-tools-only compile chain, agent sandbox), each self-tested; 4.5 find Sony's compiler and assembler settings on a 3-function pilot; 4.6 reuse sotn-decomp's matched C (AGPL-3.0, credited) where versions match, 3-function pilot first; 4.7 match the rest in batches of 10 or fewer, with full and clean build checks after each batch.

Goal: identify and match the PSY-Q library code.

Steps:
1. Use existing library signatures and existing matched library code from other projects to identify library functions.
2. Match them, checking licenses before reusing any code.
3. Record which library versions the game uses.

Gate 4: all identified library functions are matched or logged as stubborn with reasons, and the full build passes.

## Phase 5: Pilot of the main grind

Goal: prove the matching workflow on real game code before scaling up.

Steps:
1. Choose 10 game functions of mixed size.
2. Match them using the full workflow: draft, diff, research after 3 failed attempts, permuter time box, log.
3. Measure time and attempts per function.

Gate 5: the workflow is written up in `docs/KNOWLEDGE.md`, at least 7 of the 10 functions matched, and a measured match rate is recorded in `docs/PROGRESS.md`. That rate is used to estimate the rest of the project.

## Phase 6: Main grind

Goal: match the main executable.

Rules:
- Batches of 10 functions or fewer, each verified per `docs/TESTING.md`.
- Group functions by system where possible (player, enemies, rooms, inventory, menus, sound, script interpreter), since related functions teach each other.
- Update progress numbers every session.

Gate 6: the main executable is fully matched, or everything remaining is in `docs/STUBBORN.md` with attempts recorded, and the owner agrees to move on.

## Phase 7: Overlays and room scripts

Goal: match every code overlay, and build a reader for the room script format.

Steps:
1. Repeat phase 2 (assembly round trip) for each overlay before any C work on it.
2. Research existing documentation of classic Resident Evil room and script formats before writing any reader.
3. Write and test the script reader against known rooms.

Gate 7: every overlay matches, and the script reader decodes every room without unknown instructions, or unknowns are listed.

## Phase 8: Stubborn functions and completion

Goal: finish the remaining functions in `docs/STUBBORN.md`.

Gate 8 (project complete): every executable and overlay rebuilds byte for byte from C, with no non-matching blocks and no leftover assembly functions. The owner confirms.
