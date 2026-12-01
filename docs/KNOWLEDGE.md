# Knowledge Base

Read at the start of every session. Add to it the same session something is learned. Each entry says where the knowledge came from: tested in this project, a named reference project, decomp.me, or documentation.

Mark each entry as **Confirmed** (tested in this project) or **Unconfirmed** (from an outside source, not yet tested here).

---

## Compiler and settings

(Phase 3. Every combination tried, with results.)

Unconfirmed, from outside sources (2026-11-30): two existing decompilations of the later Dual Shock release (SLUS-00747, 1998) both state GCC 2.6.3 (PSX-patched), main program at -O2 -G0, overlays at -O0, and ASPSX 2.56. ThePerfectVale's repository reports a 15-function compiler test: GCC 2.6.3 matched 15, 2.7.2 matched 13, 2.8.1 matched 4. This is evidence for the 1998 build, not our 1997 disc, and has not been tested here. Our phase 3 tries GCC 2.6.3 at -O2 -G0 with ASPSX 2.56 first, then confirms or rejects it with our own test. Full study: research/reference_projects_study_20261130.md.

## Matching tricks

(Code patterns that make the compiler produce matching output. For each: the pattern, an example function, and the source.)

## Capcom coding habits

(Style habits seen in this game's matched code: naming patterns, structure layouts, common idioms.)

## Sony library versions

(Phase 4. Which PSY-Q libraries and versions the game uses.)

## Game systems

(What has been learned about how the game works: memory layout, major structures, rooms, scripts. Names stay tentative until confirmed.)

**Confirmed (phase 1, 2026-11-30): program layout.** The disc has exactly 13 programs, all valid PS-X EXE files: the main program SLUS_005.51, loaded at 0x80010000, and 12 overlay programs in PSX/PROG2. Five small ones load at 0x800E0000: LOGO, PROLOGUE, TITLE, SELECT and ENDING. Seven stage programs, STAGE1 to STAGE7, load at 0x80105400. So only one of each group is in memory at a time, and each overlay must be split and linked separately. This is the same layout the Dual Shock projects report for SLUS-00747. Every header has gp set to 0, which fits the reported -G0 build (unconfirmed until phase 3).

**Confirmed: no other file contains code.** A scan of all 922 files counted the MIPS function-return instruction (jr $ra, word 0x03E00008) at aligned positions. The 13 programs score 1.8 to 2.6 per KB. All 909 other files score exactly zero, including every RDT, BSS, EMD, DAT and TIM. The scan was checked against known code (the programs) and known data (TIM and PIX images) before trusting it. Script: tools-setup/phase1_codescan.py.

**Game modes (phase 1 step 5), answered.** Confirmed: both modes run on the same 13 programs, because no other code exists on the disc. Strongly supported, but not yet proven from code: the Arrange mode's changes are room data in the extra stage folders STAGE8 to STAGEE. Evidence: those folders are much smaller than STAGE1 to STAGE7 (6 to 22 files each, against 47 to 72). Their room numbers mirror stages 1 to 7 in order (8 mirrors 1, 9 mirrors 2, A mirrors 3, B mirrors 4, C mirrors 5; D and E look like 6 and 7, unchecked). And 23 groups of files are byte-identical between a stage and its mirror, for example STAGE1/ROOM104.BSS and STAGE8/ROOM804.BSS. GUESS: the code chooses folder N or N plus 7 by mode. Prove it when the room-loading function is decompiled. The main program contains no readable file paths (its strings are almost all Sony library debug messages), so file names are probably built in code.

## File formats

(Room files, scripts, and data formats, with sources.)

**Phase 1 classification of every file on the disc (2026-11-30).** Code: SLUS_005.51 and the 12 PROG2 .EXE files, confirmed by header and code scan. Everything else is data, confirmed to contain no code. By type, with what each is, according to the reevengi-tools RE1 file format wiki (unconfirmed here unless stated): RDT, 335 files, room description, including room scripts; BSS, 141, background and mask images; EMD, 74, 3D enemy and player models; EMW, 32, weapon models; DOR, 34, door animations; TIM, 28, Sony standard images; TMD, 7, Sony standard 3D models; VB, 35, and VH-type HED, 35, sound banks (HED: unknown in the wiki); HSB, 57, unknown; IVM, 79, unknown (GUESS: item view models, from the ITEM_M folders); PIX, 11, raw full-screen images (153,600 bytes is 320 by 240 at 16 bits, GUESS); STR, 25, Sony MDEC movies in PSX/MOVIE; XAS, 5, XA voice audio; STF, 2, staff credits (GUESS, names STAFF and STAFF2; marked unknown in the wiki); ESP and ETM, 1 each, effect sprites and their textures (GUESS); DAT, 6, unknown, including BIO_CARD.DAT (GUESS: memory card icon) and PDEMO0 to PDEMO2 (GUESS: demo input data); SYSTEM.CNF, boot configuration; ZNULL.DAT, unknown, possibly disc padding. Full sizes and SHA-1 per file are kept in game/extracted_sizes.tsv and game/extracted_sha1.txt (game data, not committed).

## Phase 2 pilot: LOGO, PROLOGUE and TITLE (2026-11-30)

**Confirmed: all three rebuild byte for byte from splat's assembly.** Built SHA-1 equals the permanent checksum and cmp agrees, for LOGO.EXE, PROLOGUE.EXE and TITLE.EXE. Build script: tools-setup/roundtrip.sh <name>. This is the assembly round trip only; no C yet.

**Confirmed: layout of the small programs.** Each has a 0x800-byte PS-X EXE header, then at 0x800E0000: optional read-only data (TITLE has three switch jump tables, 0x64 bytes), the code, and a 16-byte start-up stub at the header's entry point. The stub does lui/addiu to set $gp, then jumps to the first function; it is the last thing in the code. (In LOGO, PROLOGUE and TITLE $gp equals the end of the code; in SELECT and ENDING it points into the data, so $gp is not a reliable end-of-code marker.) SELECT.EXE and ENDING.EXE were then configured the same way and also rebuild byte for byte (2026-11-30), so all five small programs match. After the code comes a zero-filled area up to the next 2 KB boundary. This area is not plain padding: LOGO's code reads and writes variables at 0x800E03BC to 0x800E03CF inside it, so it is configured as data. Each program also ends its code with an empty function (jr ra; nop) just before the stub. GUESS: the stub and the empty function come from Sony's or Capcom's start-up code, not from the game's own C.

**Unconfirmed, evidence for phase 3:** every function in these programs sets up a frame pointer (move s8,sp) and keeps locals on the stack, which is typical of GCC at -O0. This agrees with the Dual Shock projects' report of -O0 overlays. No game code reads $gp, which agrees with -G0.

**Confirmed settings and why:**
- splat compiler GCC, not PSYQ. In splat 0.50.1 (splat/util/compiler.py) the GCC profile writes ".set noat" and ".set noreorder" at the top of every generated .s file; PSYQ does not. Without noreorder, GNU as may reorder instructions or fill delay slots and break the byte match.
- No gp_value in the config: only the start-up stub sets $gp.
- References to the main program's memory (for example 0x801FEA94) are resolved with splat's create_undefined_syms_auto and create_undefined_funcs_auto files, passed to ld with -T, as Silent Hill and SOTN do. Without them the first link failed with about 100 undefined references; this was expected.
- Assembler flags: -EL -Iinclude -march=r3000 -mtune=r3000 -no-pad-sections -G0. Linker: -EL -nostdlib --no-check-sections, then objcopy -O binary.

## Phase 2: main program (2026-11-30)

**Confirmed: SLUS_005.51 rebuilds byte for byte from assembly**, also from a fresh clone. Layout: read-only data 0x80010000 to 0x80011C9F (Sony debug strings and jump tables); code 0x80011CA0 to 0x8008AACB; data 0x8008AACC to the end of the file at 0x800AE7FF. The entry point 0x8005EF34 is start-up code (GUESS: Sony's, to be confirmed by signatures in phase 4): it clears 0x800AE090 to 0x800BA328 (the bss, 0xC298 bytes, overlapping the file's last 0x770 zero bytes), sets $gp to 0x800AE090, sets up the stack, and calls into the game. No instruction in the code range accesses memory through $gp, so the game was built with -G0 or equivalent (agrees with the Dual Shock reports; formal confirmation in phase 3). An isolated pair of jr $ra words at 0x800A560C is data (a table of 16-bit pairs), not code.

## Reusable lessons for any PS1 decomp

RE1 is the test project for RE2, RE3 and Dino Crisis. Every lesson, trick and pattern that is not specific to RE1 goes in this section, written so it makes sense for another game. Each lesson says whether it was confirmed here or came from a reference project.

### Setting up (confirmed here, 2026-11-30)

1. Check the disc image against Redump before anything else. Their search page takes a SHA-1 directly: redump.org/discs/quicksearch/<sha1>/. One exact match fixes the release, serial, EXE date and edition.
2. Pin Ubuntu to the release the reference projects test on (24.04 here), not the newest WSL default. A newer default can bring an untested Python and a pre-release binutils.
3. Install WSL with "wsl --install -d <Distro> --no-launch" from an elevated PowerShell. A non-elevated session gets only the "WSL is not installed" message. A Windows admin prompt cancels if nobody approves it, so trigger it only when the owner is at the desktop. In our case no reboot was needed.
4. Download every tool by its exact release, check it against the SHA-256 that GitHub (or PyPI) publishes, then check again after copying into WSL. Script: tools-setup/fetch_verified.ps1, tested on one good file, one deliberately wrong hash, and one re-run.
5. Ubuntu refuses pip outside a virtual environment. Make one project venv and record pip freeze. A loose dependency range can pull a version newer than another tool declares (watchdog 7 against asm-differ's ^6), so read each tool's own pyproject and pin into its range.
6. Old GCC cc1 programs (2.5 to 2.95) have no --version flag. They print "Invalid option" and then compile stdin anyway. The right check is "-version" plus compiling a one-line function and looking for the expected instruction. Ghidra's analyzeHeadless exits 1 by design when given no arguments; check for its usage banner instead.
7. Do not install pynacl for decomp-permuter. It only serves permuter@home, which uploads code to other machines.
8. A NAS share can be mounted in WSL with a drvfs line in /etc/fstab (for example: Z: /mnt/z drvfs metadata,uid=1000,gid=1000 0 0). A manual mount is lost whenever WSL shuts down when idle; the fstab line survives.
9. When driving WSL from PowerShell, put any shell command containing $ variables, quotes, or regex into a script file. PowerShell rewrites them inline, which silently produced broken commands three times here.
10. In bash scripts with "set -o pipefail", do not pipe a long listing into head. head closing early makes the script fail with exit 141 (SIGPIPE). Store the listing first, then print part of it.

### Reading a disc (confirmed here)

11. dumpsxiso -x <dir> -s <layout.xml> <image.bin> extracts every file and writes a layout for rebuilding with mkpsxiso.
12. Find every program by the "PS-X EXE" magic at offset 0, not by file name. The header gives the load address (0x18), text size (0x1C), entry point (0x10) and gp (0x14). File size should equal text size plus 0x800.
13. To prove no code hides in data files, count the aligned word 0x03E00008 (jr $ra) per KB. Calibrate on the known programs and known image files first. Here code scored 1.8 to 2.6 per KB and all data scored zero.
14. Overlays that share one load address must each have their own splat config and their own link. They are given the main program's symbol addresses through linker -T files. All three reference projects do this.

### Assembly round trip (confirmed here, 2026-11-30)

23. Read the entry stub first. On PS1 programs built this way, the header's entry point is a tiny 16-byte stub (lui gp / addiu gp / j <first function> / nop) that is the LAST thing in the code. The jump target gives the start of code (anything before it is read-only data), and the end of the stub gives the end of code (data follows). Corrected 2026-11-30: do NOT use the $gp value as the end of code. In LOGO, PROLOGUE and TITLE it happened to equal the stub's end, but in SELECT and ENDING it points into the data (SELECT: code ends 0x800E4D90, $gp 0x800E4DB4).
24. A zero-filled tail is not automatically padding. Check whether the code references addresses inside it before calling it pad; if it does, make it a data segment.
25. Use splat's GCC compiler profile for PS1 GCC code (it emits .set noreorder and .set noat), and pass splat's undefined_syms_auto and undefined_funcs_auto files to ld with -T for overlays that reach into the main program.
26. Make the round-trip script compare twice: against the pinned checksum, and byte for byte against the original on disk after re-checking the original's own hash. Wipe the program's asm and build output at the start of every run and refuse any output older than the run.

27. For a main program whose entry is Sony start-up code, read the start-up routine: its clear loop gives the bss range and the $gp value. Then map jr $ra density per 4 KB block to find the code range, and confirm the exact ends by disassembly (first function prologue; last jr ra plus its delay slot). An isolated jr ra inside a data area can be coincidence; look at its neighbours.
28. Build a config generator for overlays once the layout rule is proven, and test it by having it reproduce the hand-written configs exactly before letting it write new ones. Here it generated all seven stage configs, which matched first time.
29. Before declaring an assembly round trip done, rebuild from a fresh clone with only the disc files added (tools-setup/clean_build_check.sh). It proves nothing depends on leftover files in the working copy.

### From the reference projects (unconfirmed here until used)

15. Prove the build with a checksum file kept in the repo, and make the default build depend on it, so a broken base cannot pass quietly (Silent Hill, SOTN). Do the first round trip with everything still as assembly.
16. Identify Sony library code with the lab313ru PSY-Q signatures through the Ghidra PSX loader. Keep it as named assembly segments, so no Sony files are committed (Soul Reaver's approach). Spot-check the automatic labels by hand; one wrong label was reported for RE1 Dual Shock.
17. Sony's linker psylink left random padding bytes and ordered uninitialised globals by a hash of the name. GNU ld reproduces neither. Expect to handle these explicitly; under our rules, as raw data in the config rather than patching the output (pending the owner's decision).
18. One game can mix compilers, assembler versions, optimisation levels, -G values and char signedness, file by file. Record each exception with its evidence, for example in a comment at the top of the file (SOTN's "//! PSYQ=3.3 O=1" style).
19. Identify the compiler by writing about 15 small functions once and compiling them under every candidate. Count the exact matches. Look at the binary first: gp-relative accesses decide -G, and a frame pointer (move $fp,$sp) with every local on the stack signals -O0.
20. Delete object files before a checking build. A stale object can make a broken function look matched.
22. Credibility (decided here 2026-11-30, from studying which projects are trusted): choose an open licence at the start (projects without one cannot legally be built on, however complete they claim to be); make the match reproducible by anyone with their own disc through a one-command build that fails on a checksum mismatch; publish honest progress from objdiff; organise configs by game version from day one so a second release can be added later.
21. Process habits: one matched function per commit; comment any line that exists only to force a match; keep a game-neutral pattern list (array indexing, abs, loops, power-of-two division, GTE macros) as in Soul Reaver's DECOMPILATION.MD.

## Sources used

(Every outside source relied on: project name or site, what was taken from it, and the date.)

- 2026-11-30, checked directly through the GitHub API: ThePerfectVale/Resident-Evil-Directors-Cut-Dualshock-Decompilation (created 2026-10-17, no licence file). Its README claims 100 percent matched for SLUS_007.47 (962 functions) and the separate overlay programs LOGO, PROLOGUE, TITLE, SELECT, ENDING and STAGE1 to STAGE6 .EXE (and more). Not built or verified here. No licence means all rights reserved: study only, no copying.
- 2026-11-30, checked directly through the GitHub API: MeganGrass/bio1-ds (created 2026-11-27, no licence file). README claims the main executables and all overlays are completely decompiled and byte-matching, built with gcc-2.6.3-psx. Not built or verified here. Study only, no copying.
- 2026-11-30: Silent Hill decomp (GPL-3.0), sotn-decomp (AGPL-3.0), soul-re (MIT): local read-only shallow clones in a reference folder on the Windows side, studied for setup, pipeline and library handling. Details and file paths in research/reference_projects_study_20261130.md.
- 2026-11-30, checked directly through the GitHub API (script tools-setup/check_other_decomps.ps1): state of decomps for the roadmap games. RE2: MeganGrass/bio2-ds (Dual Shock 1998, claims complete, created 2026-10-14, no licence) and MeganGrass/bio2-proto (1996-11-06 prototype, claims complete, created 2026-11-29, no licence). RE3 (PS1): none found. Dino Crisis 1: none found, but one search was refused by GitHub's rate limit, so this is less certain. Dino Crisis 2: anzaldoivan/dino-crisis-2-decomp, MIT, early stage. RE1 PC: ecruells/resident-evil-pc-decomp, GPL-3.0, functional rather than matching. Nearly all of these appeared between October and November 2026, so re-check before starting each later game.
- 2026-11-30, checked through the GitHub API: sources for Sony library code and PC porting. sozud/psy-q-decomp, MIT, a matching decompilation of the PSY-Q libraries themselves, currently targeting PSY-Q 3.5 with preparation scripts for 3.3, 3.5, 3.6 and 4.0 (README, top-level files). Druthulu/BFM-decomp, AGPL-3.0, Brave Fencer Musashi (SLUS-00726), "218 binaries rebuild byte-identical from C". Xeeynamo/go-psyq-signatures, MIT, a tool to discover PSY-Q version and symbols. gascarcella/psxstack, MIT, a reusable PC-port stack with a PSY-Q replacement layer (relevant to the later PC port). Not yet checked: which library versions each covers in detail.
- Phase 1 hint, now confirmed (see Game systems): the Dual Shock README lists the game as one main program plus separate overlay programs per stage. Our disc probably has a similar layout; phase 1 checks this on our own files.
