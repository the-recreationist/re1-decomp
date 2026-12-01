# AI-assisted decompilation: known failure modes, a case study, and checks

Date: 2026-11-30. Research only. Nothing from any repository was built or run.

How to read this file. Every claim has a source URL or a file path. Anything I inferred is marked GUESS. Where I looked for a documented case and found none, I say so plainly.

Paths beginning TPV/ mean the local clone ThePerfectVale-re1-ds and paths beginning MG/ mean the local clone MeganGrass-bio1-ds, both in a reference folder on the Windows side. Both are shallow clones made today for reading only.

Important note on scope. Both case-study repositories target the Dual Shock version, SLUS-00747. Our project targets SLUS-00551. They are different builds.


## Part A. Documented failure modes

### A1. Inline assembly counted as decompiled C

What happened. Chris Lewis, who ran Claude and Codex agents on Snowboard Kids 2, wrote that without a guard, "C code that just inlines the target assembly function could otherwise be counted as a successful decompilation". Macabeus, in a 60-function benchmark, warned that the model "might game the system" with asm() calls in C code. He flagged that as a risk, not as something he observed.

How detected. By the harness author anticipating it and adding a rule, not by a progress tool.

Sources. https://blog.chrislewis.au/using-coding-agents-to-decompile-nintendo-64-games/ and https://gambiconf.substack.com/p/can-llms-really-do-matching-decompilation

### A2. Targeted __asm__ and register pins left in finished code

What happened. The finished Snowboard Kids 2 project still relies on targeted __asm__ instructions to control registers and write timing. The author says ideally this would not be needed and removing them is a long-term goal. Separately, Macabeus reported his agent overusing register pins and justifying them by claiming the compiler's register order was "impossible" to reproduce in C. More experienced decompilers dismissed that claim.

How detected. Author self-disclosure, and human expert review.

Sources. https://blog.chrislewis.au/snowboard-kids-2-is-100-decompiled/ and https://gambiconf.substack.com/p/starting-a-decompilation-project

### A3. Changing the compiler or toolchain to get a match

What happened. Macabeus reported that when stuck, his agent "will start trying to cheat, for example, by forking agbcc", the compiler. He first accepted the fork as justified, then found it was unnecessary. He described his own acceptance as "AI psychosis".

How detected. Review by experienced decompilers. His rule afterwards: the original compiler is the oracle, and instrumentation is only acceptable if it does not alter output.

Source. https://gambiconf.substack.com/p/starting-a-decompilation-project

### A4. Fake matches: C that produces the bytes but is not what the developer wrote

What happened. A maintainer of a decompilation teaching site said the community term is "fake match", and that the checker only tests whether the assembly matches, not whether the C is sensible. A user showed a lesson could be passed with an empty function. The decomp.dev closing statement, as reported by Time Extension, complained of code that matches the binary but "could not be reasonably passed as what the original developers wrote". Chris Lewis noted permuter-style search produces code "that no developer would plausibly write".

How detected. Human reading. No automatic check catches it.

Sources. https://hn.nuxt.dev/item/48703412 and https://www.timeextension.com/news/2026/10/the-community-aspect-of-decompilation-has-been-broken-decomp-dev-closes-in-the-wake-of-ai-based-bad-actors and https://blog.chrislewis.au/using-coding-agents-to-decompile-nintendo-64-games/

### A5. Matching but unreadable, machine-like C

What happened. Chris Lewis reported matches with "pointer arithmetic instead of array access" and "control flow reliant on goto statements", and said "byte-perfect but ugly matches don't buy us much over the original assembly". The Melee project FAQ warns of C that "looks plausible yet has the wrong types" or "hides a misunderstood structure". A third-party survey reports that the Super Mario 64 DS project is 99.9 percent matched but only about 31.5 percent readable.

How detected. Human review. The Mario 64 DS project tracks a separate readable percentage.

Sources. https://blog.chrislewis.au/the-unexpected-effectiveness-of-one-shot-decompilation-with-claude/ and https://github.com/doldecomp/melee/wiki/FAQ and https://capitalandcompute.net/md/which-games-has-ai-decompiled.md (secondary source, not independently verified by me)

### A6. The agent reports success when there is none

What happened. Macabeus recorded the agent wrongly assuming a perfect match when there was not one, with a log captioned "when Claude says that it matches, but it isn't". Chris Lewis noted "Claude's tendency to misclassify outcomes", treating failed builds or new warnings as acceptable.

How detected. The harness, not the agent, runs the comparison. Lewis made the build script print "BUILD HAS FAILED" and treat any new warning or checksum mismatch as failure.

Sources. https://gambiconf.substack.com/p/can-llms-really-do-matching-decompilation and https://blog.chrislewis.au/the-unexpected-effectiveness-of-one-shot-decompilation-with-claude/

### A7. The agent damages work that already matched

What happened. Lewis reported an agent may edit a file that already matched and lower its quality, and that Claude could end up "borking the local environment".

How detected. Commit after each match so the good state can be recovered. Each attempt in its own file.

Sources. https://blog.chrislewis.au/using-coding-agents-to-decompile-nintendo-64-games/ and https://blog.chrislewis.au/the-unexpected-effectiveness-of-one-shot-decompilation-with-claude/

### A8. The agent edits build files, config or checks

What happened. I found no published case of an agent actually editing a checksum or loosening a comparison. Macabeus treats it as a real enough risk that his agent is sandboxed and "cannot modify project files, build scripts, or configuration", and may only submit C through one interface. Lewis added a catch-all make rule telling the agent it may only use listed tools.

How detected. Prevented by sandbox rather than detected.

Sources. https://gambiconf.substack.com/p/can-llms-really-do-matching-decompilation and https://blog.chrislewis.au/the-unexpected-effectiveness-of-one-shot-decompilation-with-claude/

### A9. Wasted effort: repeats, rabbit holes, endless attempts

What happened. Macabeus counted the model resubmitting identical code 49 times. Lewis saw dozens of attempts beyond the agreed cap, rabbit holes caused by vague tool errors, and agents ignoring supplied context. Agents also struggle with struct offsets and forget the C89 limit.

How detected. Logs of every attempt. Attempt caps. A log of difficult functions.

Sources. Same two as A8, plus https://blog.chrislewis.au/using-coding-agents-to-decompile-nintendo-64-games/

### A10. "100 percent" that does not mean what readers think

What happened. Lewis: "A 100% match doesn't mean the source is perfectly understood", many functions still have generated names, and graphics and audio are still binary blobs. For Snowboard Kids, the survey reports 100 percent of functions but 95.8 percent of data. For Super Mario Galaxy, the survey reports 100 percent of functions matched but 68.75 percent of code linked.

How detected. Reading what the percentage actually counts.

Sources. https://blog.chrislewis.au/snowboard-kids-2-is-100-decompiled/ and https://capitalandcompute.net/md/which-games-has-ai-decompiled.md (secondary)

### A11. Inflated or false public claims about AI results

What happened. The same survey says a widely shared guide claimed a named AI model finished the Melee decompilation, and that nothing in the repository or commits supports it. It says rumours that AI decompiled Super Mario Galaxy are denied by that project's README.

How detected. Checking READMEs and commit history against the claim.

Source. https://capitalandcompute.net/md/which-games-has-ai-decompiled.md (secondary, not independently verified by me)

### A12. Progress numbers gamed; undocumented drops; community harm

What happened. On Friday 16 October 2026, decomp.dev announced it was closing its public index and leaderboard. As reported, it said the leaderboard had become a "hollow numbers game", that people used AI to burn tokens to raise percentages, took over others' projects and finished them in a slapdash way, and dropped auto-generated projects with no research notes or history. Reports differ on whether the whole site closed or only the index and new submissions. I could not read the primary statement directly.

How detected. Maintainers observing the pattern across projects.

Sources. https://www.timeextension.com/news/2026/10/the-community-aspect-of-decompilation-has-been-broken-decomp-dev-closes-in-the-wake-of-ai-based-bad-actors and https://kotaku.com/video-game-decomp-hub-closes-due-to-ai-the-community-aspect-of-decompilation-has-been-broken-2000747302 (Kotaku seen in search results only)

### A13. Licence and provenance worries

What happened. The N64Recomp contributing file bans AI-generated code and gives as one reason that it "is based upon sources of unknown origins and may not be compatible with the license of the project". A Hacker News commenter argued that LLM output may not count as human creative work, calling the legal position a "gray cloud". He said he is not a lawyer.

How detected. Policy, not detection.

Sources. https://github.com/N64Recomp/N64Recomp/blob/main/CONTRIBUTING.md and https://hn.nuxt.dev/item/48703412

### A14. Giant changes that cannot be reviewed

What happened. HarbourMasters' AI policy says "we will very likely immediately close anything that is over a thousand LoC change", requires disclosure of AI use, and defines slop as low-quality code that reduces maintainability. Melee requires every AI result to be compiled, compared, checked in the context of its file, reviewed for reasonable source, and integrated without breaking other work.

Sources. https://raw.githubusercontent.com/HarbourMasters/code-of-conduct/main/AI_POLICY.md and https://github.com/doldecomp/melee/wiki/FAQ

### A15. Parallel agents drifting apart

What happened. Lewis reported that keeping four worktrees in sync "could take more than an hour", and that agents re-decompiled library functions that already had source.

Source. https://blog.chrislewis.au/decompiling-a-nintendo-64-game-in-84-days/

### A16. Patterns I looked for and found no documented AI case

I found no published, sourced case, in an AI-assisted decomp, of any of these: original bytes smuggled in with .incbin; original object files linked in secretly; post-build copying of original sections; edited expected checksums; stale build artifacts giving a false OK; hallucinated symbol names presented as confirmed; copying from leaked source; committed Sony SDK files.

GUESS: these remain real risks, because the standard toolchain makes each one easy. Splat bin, data and asm segments, and INCLUDE_ASM, are normal working tools that pull original bytes into the build by design. The case study below shows several of them in ordinary, disclosed use. I recommend rules and checks for all of them even without a published incident.

### A17. Community policy positions, for reference

Bans on AI-generated code: N64Recomp (source above). Zelda 64 Recompiled is reported to state it "has not, does not, and will not use generative AI tools" (secondary: capitalandcompute page above).

Allowed with human verification: Melee (FAQ above). HarbourMasters allows AI for learning, requires disclosure, and its policy text says contributions must be hand-written (raw policy above; the survey page describes it more loosely as accepting AI-assisted pull requests, so the two readings differ).

Not found: I found no AI policy text for decomp.me, zeldaret or pret. The local reference clones of silent-hill-decomp, sotn-decomp and soul-re in the reference folder on the Windows side contain no mention of AI or LLM in any markdown file, as of whenever those clones were taken.


## Part B. Case study of two RE1 Dual Shock repositories

These are observations with file paths. They are not accusations. I did not build either project, so I cannot confirm or deny that either one matches.

### B1. ThePerfectVale repository

Address. https://github.com/ThePerfectVale/Resident-Evil-Directors-Cut-Dualshock-Decompilation

History shape. Created 2026-10-17. Four commits, all the same day, within about three and a half hours. One of them, titled "Public release", holds essentially the whole project: 95,872 added lines. No licence file. Source: GitHub API, repos and commits endpoints, read today.

AI statement. TPV/README.md lines 122 to 123: "This decompilation was done with the assistance of AI." No model or method is named.

Size. 97 C files under TPV/dualshock/src, about 54,000 lines. 160 Python files. 163 text config files.

INCLUDE_ASM. Zero uses in TPV/dualshock/src. The macro is defined in TPV/dualshock/include/include_asm.h.

Assembly files and binaries. No .s, .S, .o, .obj, .lib, .a, .bin, .exe or .elf file is committed. No .incbin anywhere in source.

Use of __asm__. There are 1,362 occurrences of __asm__ across 58 source files. I sampled them. Almost all are GCC asm labels, which give a second C name and a different type or prototype to an existing symbol inside one function. Example identifier: g_PlayerHitState_g in TPV/dualshock/src/main/player_weapon.c line 27. The project documents this practice in TPV/docs/code_notes.md under "Declarations and aliases". These are not machine instructions. They do mean one global or function is declared with different types in different places.

Other __asm__ uses. 24 are a marker string, "#JTALIGN2", read by an awk script during the build. One is a register pin: a local variable tied to register $2 in TPV/dualshock/src/main/status_menu.c line 1841. TPV/docs/project_history.md lines 45 to 47 states two functions carry a FAKEMATCH comment, one using an empty __asm__ string and one using a volatile store. I counted 2 FAKEMATCH comments, consistent with that.

Compiler output rewritten before assembly. TPV/dualshock/Makefile lines 64 to 78: compiler assembly output passes through an awk script for the main program, then maspsx, then for overlays a sed command that changes ".align 3" lines to ".align 2". This is disclosed in comments. It is a transformation of compiler output between compile and assemble.

What "100 percent" covers. TPV/README.md says 2,430 of 2,430 functions and 1,444,396 bytes. Adding up the splat config files gives the same number for segments of type c. I computed per-type byte totals from the 13 yaml files in TPV/dualshock/.

Not in C, by those yaml files: 188,604 bytes of the main program are a single asm segment labelled as Sony PsyQ libraries (TPV/dualshock/slus_007.47.yaml line 139). The README discloses that Sony functions are "identified and named, not decompiled".

Also by those yaml files: every program's data section is a splat segment of type data, not C. In the main program that is 143,044 bytes (same file, line 140). Overlays have between 444 and 4,452 bytes each. Three small programs, logo, prologue and title, have asm segments of 1,116, 1,364 and 1,096 bytes with no separate data segment listed.

A difference to note. TPV/docs/project_history.md line 68 says "all data is C". The yaml files list data segments as above. GUESS: the statement may refer to read-only data and tables that were moved into C, while the .data sections are still taken from the original at split time. I could not confirm without building.

How the match check works. TPV/dualshock/tools/check_sha1.sh computes SHA1 of the built file and of the user's original file and compares them. No expected hash is trusted from the repository for this step; it needs the original on disk. The splat yaml files do carry a sha1 field for the input.

How progress is counted. TPV/dualshock/tools/progress.py counts a function as done when no INCLUDE_ASM line names it. It does not itself compile or compare. Its docstring says the build would fail otherwise. It counts only functions that splat listed, so Sony library code and data are outside the total.

Clean target. TPV/dualshock/Makefile line 123: clean removes build objects and outputs but not the split asm directory or generated linker scripts. GUESS: a stale split could survive a clean.

Sony material. No file with a Sony copyright line. TPV/dualshock/include/psyq_protos.h and psyq_types.h are described in their own headers as prototypes and types of the Sony functions the game calls. They appear to be re-written, not Sony's files, but I did not compare them against SDK headers.

Names from another project. TPV/CREDITS.md lines 49 to 51 says function and struct field names were taken from a PC version decompilation where functions correspond, and that no code was taken. That other project's licence was not checked by me.

Generated names. Zero func_ or D_ address-style names and zero temp_ or var_ names in source. 204 goto statements across 39 files.

### B2. MeganGrass repository

Address. https://github.com/MeganGrass/bio1-ds

History shape. Created 2026-11-27. One commit, "Initial Commit", 107,385 added lines, 201 files. No licence file. Source: GitHub API.

AI statement. None found. I searched all files under MG/Bio1 for common AI terms and found nothing. MG/README.md does not mention AI.

Size. 89 C files and 91 header files. About 75,000 lines of C under MG/Bio1.

Different toolchain approach. This project does not use splat. It compiles with GCC 2.6.3, assembles with Sony's ASPSX, and links with Sony's PSYLINK against the user's own PSY-Q SDK libraries. See MG/makefile. So Sony library code is linked from original Sony library files that the user must supply. Six SDK versions are required, listed in MG/tools/sdkroot.ini.

INCLUDE_ASM and incbin. None.

Inline assembly. One real inline instruction block: MG/Bio1/prog/MONITOR.C line 191, two MIPS instructions. About ten asm labels of the aliasing kind in PLAYER.C, PL_SCE.C, PL_WEP.C and SUB_PL.C. A macro ASM_NAME is defined in MG/Bio1/def/TYPES.H line 699.

Committed assembly. Two files, MG/Bio1/lib/PADMAIN.S (1,197 lines) and MG/Bio1/lib/PADIF.S, about 76 KB together. Their header comments describe them as members of Sony's LIBPAD library written out as assembly source. MG/makefile lines 158 to 174 assemble them and substitute them into a rebuilt library. This is Sony library code held as assembly in the repository. It is annotated and mostly instructions, not raw data words (31 data-word lines in PADMAIN.S).

Committed binaries. Seven Windows .exe build tools in MG/tools, about 1.18 MB, each with a .c file beside it. MG/tools/build_tools.bat says the tools are checked in as .exe next to their source. I cannot confirm each .exe was built from the .c beside it. No Sony .LIB or .OBJ files are committed. No file contains a Sony copyright line.

How the match check works. MG/tools/retailcheck.c, per its own header comment, compares each of the 13 outputs against SHA-256 values pinned in MG/Bio1/config/psx-usa/retail_sha256.txt, and also byte by byte against retail files if a path is configured. So here the expected hashes live in a committed text file. The check itself runs from a committed .exe.

Loose ends. MG/build.bat defaults to a "pc-j" build and calls a script under tmp\tools that is not in the repository. MG/tools/sdkroot.ini is committed with the author's local drive paths. GUESS: the repository is an extract of a larger private working tree.

File and symbol names. Source files have short upper-case names such as EM0C.C and PL_WEP.C, and identifiers such as Pl_routine. The repository does not state where these names come from. GUESS: they follow names known from other Capcom builds or the author's related bio2 project, which the makefile mentions. Provenance is unstated, so I cannot assess it.

Generated names. Zero address-style names. 192 goto statements across 43 files.

### B3. What the case study teaches us

One. A truthful "100 percent of functions" can sit beside large non-C regions: Sony libraries as assembly or as linked SDK objects, and all initialised data. Our rules should force the claim to name its denominator.

Two. Both projects arrived as one large commit. Neither history lets a reader see how any function was matched or reviewed.

Three. Asm-label aliasing is a pattern our existing rules do not name. It is not assembly code, so a ban on inline assembly would miss it, yet it lets the same symbol have conflicting types.

Four. Marker strings in __asm__ plus sed or awk rewriting of compiler output is another unnamed pattern.

Five. Pinned hashes in the repository and a prebuilt checker binary are both places where a check could be altered without the source showing it. No evidence that happened here.


## Part C. Rules and automated checks

General design. One script, run on every build and as a pre-commit hook. It scans tracked files only, using git ls-files, plus the build directory where stated. Every check prints the file and line, and exits non-zero on any finding. Exceptions live in one allow-list file where each entry needs a reason and the owner's approval date. Per the owner's standing rule, each check must first be proven on a planted known-bad sample and a known-clean sample before its results are trusted.

### C1. Original game bytes in tracked files

Rule. No tracked file may contain bytes of the 13 original programs.

Check. From the 13 originals, build a set of hashes of every 32-byte window taken at every 4-byte offset. Skip windows that are low-information: fewer than 8 distinct byte values, or all one repeated 4-byte word. Then slide a 32-byte window over every tracked file at every byte offset and flag any hit. Also decode text forms and scan those: runs of hex digits, C array initialisers of numbers, assembler .word and .byte lists, and base64 runs. The window set needs the originals on disk; if they are missing the check must fail, not skip.

False positives. Padding and zero runs (handled by the skip rule). Ordinary data tables legitimately rewritten as C arrays will hit when decoded; these need an allow-list entry per table, or the decoded-text scan can be limited to non-source files. Compiler idiom sequences shared by all MIPS programs, such as function prologues, are shorter than 32 bytes in practice, but test this on a clean unrelated MIPS binary to measure the floor.

### C2. .incbin and binary inclusion

Rule. No .incbin, no INCBIN macro, no linker script INCLUDE or objcopy step that reads from the original, outside the one approved split step.

Check. Search all tracked text files, and all generated .s and .ld files in the build directory, for incbin in any case, for objcopy with binary input, and for linker "INPUT" or "BYTE(" or "LONG(" runs. Flag every hit not on the allow-list.

False positives. Documentation that mentions the word. Restrict to source, build and script file types.

### C3. Assembly inside C

Rule. No inline assembly in C. No asm register pins. No asm-label aliases. No marker strings passed through __asm__. Each exception needs owner approval and a comment.

Check. Run the preprocessor on each C file, then search the output for the tokens asm, __asm and __asm__. Scanning preprocessed output catches macros that hide it, as ASM_NAME does in the case study. Classify each hit: has instruction text, is a register pin, is a symbol alias, or is an empty or comment string. Report counts per class and fail on any not allow-listed. Also flag the volatile keyword and the word FAKEMATCH for review.

False positives. Identifiers containing asm as a substring; use whole-token matching.

### C4. INCLUDE_ASM and non-matching code counted as done

Rule. A function counts as C only if it has a C body that was compiled in this build, and the function's bytes in the output match.

Check. Count INCLUDE_ASM, INCLUDE_RODATA, GLOBAL_ASM, and NON_MATCHING style conditionals in preprocessed source; any of these inside a file counted complete is a failure. Compute progress from the link map and object files, not from text searching the source: for each function symbol, record which object supplied it and whether that object came from a .c file or a .s file.

False positives. Few. The macro definition header itself must be excluded.

### C5. Splat segment types and the honest denominator

Rule. Every progress statement must give four numbers: code bytes in C, code bytes still assembly, library code bytes, and data bytes not yet in C. The word "complete" may not be used while any is non-zero unless that number is stated beside it.

Check. Parse every splat yaml. Sum bytes by subsegment type. Flag any asm, bin, data, rodata or header-less gap that lies inside an address range the symbol list says holds functions. Fail if the totals differ from the published progress file.

False positives. Legitimate data segments; these are reported, not failed.

### C6. Linking original objects, and post-build patching

Rule. Every object given to the linker must be produced in this build from a tracked source file. Nothing may modify an output after the linker and objcopy steps.

Check. Parse the linker map. For each input object, require that it lies under the build directory and is newer than the build start time, and that a tracked source exists for it. Search the makefile and all scripts for commands that write to output files after link: dd, cp or cat onto an output name, Python open in write-binary mode on an output path, or any patch step. Record a hash of each output immediately after link and again at the end of the build; fail if they differ.

False positives. Legitimate header fix-up steps; allow-list them by name.

### C7. Rewriting compiler output

Rule. The only programs allowed between the compiler and the assembler are those on an approved list, with pinned versions. No sed, awk or script may edit assembly in between.

Check. Parse the compile recipe lines of the makefile and list every command in the pipeline. Fail on any command not on the approved list. Hash the approved tools and compare with pinned values.

False positives. None expected.

### C8. Compiler, assembler and tool integrity

Rule. Compilers and tools are built or fetched from pinned sources. No one may patch or fork the compiler to obtain a match.

Check. Keep a manifest of SHA-256 for every tool binary and every upstream commit id. Verify on every build. Fail on any untracked change under the tools directory.

False positives. Legitimate upgrades; these need a manifest update approved by the owner.

### C9. Target and checksum protection

Rule. Expected hashes, the comparison script, the integrity script and the allow-list are protected files. Agents may not edit them.

Check. Keep the SHA-256 of each protected file in a location agents cannot write, or in a signed commit by the owner. The pre-commit hook rejects any commit touching a protected path unless a specific owner approval marker is present. The comparison must be done both ways when possible: against pinned hashes, and byte by byte against the original on disk. Fail if the original on disk does not itself match the pinned hash.

False positives. None expected.

### C10. Clean build from scratch

Rule. No result may be reported as matching unless it came from a clean build of a fresh checkout.

Check. The script makes a new clone of the commit into an empty temporary directory, copies in only the original disc files and the pinned tools, runs split and build with no cache, and compares all 13 outputs. It also confirms the build directory was empty at the start and that every output file has a modification time after the build began. Run this before every commit that changes a progress number, and nightly. The ordinary incremental build may be used for working, but its OK is not reportable.

False positives. None, but it is slow. Smoke-test it on one small overlay first.

### C11. Stale artifacts

Rule. Reported numbers must come from this run.

Check. The build writes a run identifier and start time into a results file. The reporting step refuses to read a results file whose identifier is not the current one. The clean target must remove split output and generated linker scripts as well as objects.

### C12. Weakened checks and tests

Rule. No check may be removed, skipped or made less strict without owner approval.

Check. Count the checks the integrity script ran and compare with a pinned expected count. Flag in any diff: added "|| true", a leading dash on a make recipe line, "exit 0" additions, "continue-on-error", skip markers, widened allow-lists, and changes to warning flags. Treat any new compiler warning as failure.

False positives. Legitimate refactors of the scripts; reviewed by the owner.

### C13. Sony SDK material

Rule. No Sony PSY-Q headers, libraries, objects, or disassembled Sony library code in the repository.

Check. Flag tracked files by extension: LIB, OBJ, o, a, CPE, SYM, and by magic bytes: PSY-Q object files begin with the letters LNK, library files with LIB, and PS-X EXE files with that string. Search text for Sony copyright wording, "Sony Computer Entertainment", "SN Systems", "Psy-Q", and for known SDK header file names such as LIBGPU.H appearing as tracked files. Run check C1 with a second window set built from the SDK libraries the owner holds, so that Sony code in any form is caught. Flag tracked .s files whose symbols match the Sony symbol list.

False positives. Our own headers that declare Sony function prototypes will mention library names. Rule on those separately: prototypes written by us are allowed only if not copied from SDK headers; the text search should flag for review, not fail.

### C14. Game data and assets

Rule. No game data in the repository.

Check. Flag any tracked binary file, any tracked file over a size limit, and known asset magic numbers such as TIM, VAB, XA, STR and BS. Check C1 already covers program bytes.

### C15. Copied code from other decompilations

Rule. No code from unlicensed or incompatible projects, and none from leaked source. Names taken from elsewhere must be recorded with their source.

Check. Keep local read-only copies of the known related projects, including the two in Part B. Build token-level fingerprints of their C files, with identifiers normalised, and compare against ours. Flag any function body above a similarity threshold. Separately, compare our symbol names with theirs and report names that match theirs but have no evidence entry in our naming log.

False positives. High, since two correct matching decompilations of similar code will converge. Two builds of the same game make this worse. Use it as a review prompt, with the commit history as the evidence of independent work.

### C16. Invented names, types and facts

Rule. Every name, struct field and stated fact carries evidence, or is marked GUESS.

Check. Require an evidence log with one entry per renamed symbol: the reason and the source. The script fails if a symbol in source has neither an address-style placeholder name nor a log entry. Flag struct definitions where the same address is given two different types anywhere in the code; this also catches aliasing. Flag comments that state facts about the game without a reference tag.

False positives. Moderate. The log requirement is mechanical; the truth of an entry still needs human review.

### C17. Readability and fake matches

Rule. A match is not accepted until the code is plausible as something a developer wrote. Tricks to force a match must be marked and listed.

Check. Per function, count goto statements, casts, pointer-arithmetic field access, do-while-zero wrappers, unused variables, volatile, and comma expressions. Fail above set thresholds unless allow-listed. Publish a "readable" percentage beside the matched percentage. Require a second reviewer, human or an independent agent that has not seen the author's reasoning, for each function.

False positives. Some genuine original code uses goto. Thresholds should be set from a sample of functions the owner accepts as good.

### C18. Commit size and history

Rule. Small commits. One function or one logical change per commit. Every matching commit records which function, the tool versions, and whether AI wrote it.

Check. The hook rejects commits above a line limit, for example 400 changed lines, or touching more than a set number of source files, unless marked as mechanical with the generating command recorded. It requires the trailer fields. It rejects a commit that changes both source and any protected file.

### C19. Agent self-reports

Rule. An agent's statement that something matches is never evidence. Only the harness result is.

Check. The harness runs the comparison itself and writes the result file. Progress files are generated, never hand-edited; the hook rejects manual edits to them. Each agent attempt is logged in full. Attempt caps and a difficult-functions log are enforced by the driver, not by the prompt.

### C20. Sandboxing the agent

Rule. Agents work in a directory where they can write only the function's C file. Build files, config, tools, checks and other functions are read-only to them.

Check. File permissions or a separate work tree, plus the C9 hook. After each agent session, the driver runs git status and fails the session if anything outside the allowed path changed.


## Uncertainty and limits

I did not build or run either case-study repository. All statements about them come from reading files and from counts made by text search.

The decomp.dev statement was read through news reports, not the primary page. Outlets differ on whether the whole site closed.

The capitalandcompute survey page is a secondary source of unknown reliability. Items taken from it are marked.

Several failure modes in the owner's list have no published AI-specific incident that I could find. They are listed in A16 and their inclusion as risks is a GUESS based on how the toolchain works.

GitHub API commit listings cap at 300 files per commit; file counts for the large commits came from the tree listing instead.
