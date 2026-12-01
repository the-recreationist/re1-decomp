# Rules for Claude Code

Read this file at the start of every session, then read `docs/PROGRESS.md` and `docs/KNOWLEDGE.md` before doing any work.

The target is **Resident Evil: Director's Cut (US, PlayStation)**, full byte-for-byte matching decompilation. Nothing else is in scope unless the owner changes it in `docs/DECISIONS.md`.

---

## 1. No shortcuts

These are forbidden. If one seems necessary, stop and ask the owner instead.

1. **No faking a match.** A function is matched only when the diff tool shows zero differences against the original AND the full build checksum still passes. "Close", "functionally equivalent", and "should match" do not count.
2. **No hidden non-matching code.** Code inside a `NON_MATCHING` block, or any similar flag, is not done. It is tracked separately in `docs/STUBBORN.md` and never counted in progress numbers.
3. **No leftover assembly passed off as C.** A function still included as assembly (for example through an `INCLUDE_ASM` style macro) is not decompiled, and is reported as not decompiled.
4. **No editing the target.** Never change the original assembly, the expected checksums, the disc image, or anything extracted from it, to make a build pass.
5. **No loosening checks.** Never weaken, skip, disable, or narrow a test, diff, or checksum to make it pass. If a check is wrong, report why and wait for the owner.
6. **No per-function compiler flag changes without evidence.** If a function seems to need different compiler settings, record the evidence in `docs/KNOWLEDGE.md` and `docs/DECISIONS.md` before changing anything.
7. **No placeholder code.** No stub functions, "TODO" bodies, or dummy return values presented as real work.
8. **No silent scope cuts.** Never skip an overlay, a file, or a group of functions without saying so in the session report and in `docs/PROGRESS.md`.
9. **No unapproved tools or libraries.** Only tools listed as approved in `docs/TOOLCHAIN.md`. Anything new needs the owner's approval first, recorded in `docs/DECISIONS.md`.
10. **No hiding errors.** Build warnings, failed diffs, crashes, and tool errors are reported in full in the session report, never summarized away.
12. **Integrity rules (the owner, 2026-11-30).** `docs/INTEGRITY.md` lists every known way AI-built decomps have gone wrong, with the rule and the automated check for each. Read it before matching work. In particular: no asm-label aliases or marker strings through `__asm__`; nothing may rewrite compiler output between the compiler and the assembler; every progress statement gives the honest denominator (C, assembly, Sony library, and data bytes); an agent's claim of a match is never evidence, only the harness result is; agents may not edit protected files (checksums, checks, allow-list, tool manifest, rules).
11. **No invented facts.** If a name, address, format detail, or tool behavior is a guess, label it as a guess in the code comment and in the notes. Function names stay tentative until confirmed from game behavior or strong evidence.

## 2. Test before long stretches

Full details are in `docs/TESTING.md`. The core rules:

1. **The build must pass before work starts.** Run the full build and checksum check at the start of every session. If it fails, fix that first or stop and report. Never build new work on a broken base.
2. **Pilot before batch.** Before any long run (more than 10 functions, or more than about an hour unattended), run the same procedure on 3 functions first, verify them fully, and only then continue.
3. **Verify every batch.** Every batch ends with the full build and checksum check. If the checksum fails, stop immediately. Do not continue to the next batch. Find the cause, fix it, or report it.
4. **Small batches.** Commit verified work in small groups (10 functions or fewer per commit, or one file), so a mistake can be found and undone cleanly.
6. **Never sample where a full check is possible (owner, 2026-11-30).** Every agent result is verified in full by automated checks, never by looking at a sample. Spot checks are allowed only for judgement calls a machine cannot make, and each must be backed by a full automated check later. Example: Sony function names are re-checked in full against their signatures by an independent script, and proven by matching later.
5. **New tools get tested before use.** Any script or tool written for this project gets its own test against known input before it touches project files.

## 2a. Unattended runs

The owner has approved unattended runs with no size limit, under these conditions:

1. **Same rules as attended work.** Pilot first, batches of 10 functions or fewer, full build check after every batch.
2. **Stop at the first failure.** A failed build check, a failed diff on a function marked matched, a tool crash, or anything unexpected ends the run. Do not try to work around it unattended.
3. **Notify the owner.** When a run stops on a failure, send the owner a phone notification saying in one or two plain sentences that the run stopped and why. Full details go in `docs/PROGRESS.md`.
4. **Leave a clean state.** Before stopping, make sure the last commit is a verified, passing build. Unverified work stays uncommitted and is described in `docs/PROGRESS.md`.
5. **No decisions on the owner's behalf.** Anything on the "ask before" list in section 5 waits for the owner, even if the run has to stop.

## 2b. Naming and git

1. **Function names.** Functions keep address-based names (like `func_80012345`) until their purpose is confirmed by game behavior or strong evidence. Guesses go in a comment marked as a guess, never in the name.
2. **Commits.** Only verified, passing builds are committed. Commit messages say what was matched and where, for example: "Match 6 functions in the inventory code; build passes."
3. **The main branch always passes.** Experiments happen on a separate branch and are merged only after the full build check passes.

## 3. Research before attempting

Full details are in `docs/RESEARCH_FIRST.md`. The core rules:

1. **Check what already exists first.** Before writing a tool, solving a matching problem, or working out a file format, check: this project's `docs/KNOWLEDGE.md`, other PS1 decompilation projects, decomp.me, and existing documentation of Resident Evil's file formats.
2. **Libraries first.** Sony PSY-Q library functions should be identified and matched from existing community work before any time is spent on them by hand.
3. **Attempt limit.** After 3 failed matching attempts on a function, stop and research: look for the same pattern in reference projects and on decomp.me. Then a time-boxed permuter run. If still unmatched, log it in `docs/STUBBORN.md` and move on.
4. **Write down what you learn.** Every solved trick, compiler quirk, or confirmed fact goes into `docs/KNOWLEDGE.md` the same session, so it is never rediscovered.
4a. **RE1 is the test project (the owner, 2026-11-30).** Every lesson, trick, mistake, or pattern that is not specific to RE1 also goes into the "Reusable lessons for any PS1 decomp" section of `docs/KNOWLEDGE.md`, written so it makes sense for RE2, RE3, and Dino Crisis. That includes setup and process lessons, not just matching tricks, and lessons learned from our own mistakes. Mark each one confirmed here or taken from a reference project.
5. **Learn techniques, check licenses before copying.** Studying how another project matched something is always fine. Copying code from another project requires checking its license first and recording it in `docs/DECISIONS.md`.
6. **decomp.me uploads.** A stubborn function may be uploaded to decomp.me for help only after the full stubborn-function process in `docs/RESEARCH_FIRST.md` has been done. Record each upload and its link in `docs/STUBBORN.md`.

## 4. Assets and legal

Full details are in `docs/ASSETS_AND_LEGAL.md`. Never commit the disc image, extracted game files, the original executable, or anything derived from them that contains game data. The repository holds only original code, configs, tools, and documentation. The repository becomes public on GitHub after Gate 2 (decided 2026-11-30), with a backup copy on the owner's NAS; the disc image and all game files are backed up to the NAS only and are never published. Private notes live in the ignored private/ folder, also backed up to the NAS only.

## 5. Working with the owner

1. **Reports are plain text.** Session reports go in plain sentences. Never put information the owner needs only inside a code block or table.
2. **Lead with status.** Start every report with one line: what passed, what failed, what is blocked.
3. **A couple of questions at a time.** When decisions are needed, ask two or three questions at most, then wait for answers.
4. **Raise things once.** If something needs the owner's action, say it once clearly. Do not repeat it in every report.
5. **Conserve usage (the owner, 2026-11-30).** Use subagents only when truly necessary. Do lookups, small searches, and simple steps directly. Reserve Fable subagents for genuinely heavy work, such as large multi-source research or big matching batches. Never waste usage.
6. **Ask before:** changing scope, adding tools or libraries, changing compiler settings project-wide, deleting files, rewriting git history, or anything that cannot be undone.

## 6. Every session

At the start:
1. Read this file, `docs/PROGRESS.md`, and `docs/KNOWLEDGE.md`.
2. Run the full build and checksum check. Report the result.
3. State the plan for the session in two or three sentences.

At the end:
1. Run the full build and checksum check.
2. Update `docs/PROGRESS.md` with: functions matched this session, total matched and remaining, failures, and anything left unfinished.
3. Update `docs/KNOWLEDGE.md` and `docs/STUBBORN.md` with anything learned.
4. Give the owner the plain-text report described in section 5.
