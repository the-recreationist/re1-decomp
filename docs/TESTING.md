# Testing and Verification

The purpose of this file is simple: nothing is called done unless a tool proves it, and no long stretch of work starts without a small proof first.

---

## What "matched" means

A function is matched only when all of these are true:
1. It is written in C. No assembly left inside it, except where the original game was itself written in assembly, which must be shown with evidence and recorded in `docs/KNOWLEDGE.md`.
2. The diff tool shows zero differences between the compiled function and the original.
3. It is not inside any non-matching flag.
4. The full build of the whole file still produces the original checksum.

If any one of these fails, the function is not matched.

## The full build check

The full build check rebuilds every file currently in the project and compares each checksum to the recorded original checksum from `docs/DISC_ID.md`. It reports pass or fail for each file.

The expected checksums are set once, in phase 1, from the owner's disc, and are never edited afterward. If they ever seem wrong, stop and report.

## When checks must run

1. **Start of every session.** Full build check. If it fails, fixing it is the only work allowed until it passes, or the session stops with a report.
2. **After every function marked matched.** Diff tool shows zero differences.
3. **After every batch.** Full build check. On failure, stop. No further batches until the cause is found.
4. **Before every commit.** Full build check passes.
5. **End of every session.** Full build check, with the result in the report.

## Pilot before any long stretch

A long stretch is anything over 10 functions, over about an hour of unattended work, or any new kind of task (a new overlay, a new tool, a new workflow step).

Before a long stretch:
1. Run the exact same procedure on 3 items first.
2. Verify all 3 fully.
3. Record in `docs/PROGRESS.md` that the pilot passed.
4. Only then start the long stretch.

If the pilot fails, the long stretch does not start. Fix the procedure, or report to the owner.

## Testing tools written for this project

Any script or tool written here (extractors, script readers, helpers):
1. Gets a test using known input with known correct output, before it touches project files.
2. Fails loudly on unexpected input. It never silently skips or guesses.
3. Gets re-tested after any change to it.

## Reproducibility

- Tool versions are pinned in `docs/TOOLCHAIN.md`. A clean setup following that file must produce the same build.
- At each phase gate, do a clean rebuild from a fresh copy of the repository to prove nothing depends on leftover files.

## What gets reported when something fails

The full error output, what was being done, the last known good state, and what will be tried next. Never "minor issue, fixed" without saying what it was.
