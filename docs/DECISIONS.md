# Decisions

Newest first. Each entry: date, the decision, who decided, and why.

---

## 2026-11-30: Capcom code first; Sony matching moves to the end (decided by the owner)

1. **New order:** finish chunks 4.1 to 4.3 (find and name the Sony code, record library versions, split the assembly at module boundaries), then go straight to Capcom's code: phase 3 (Capcom compiler identification), phase 5 (10-function pilot), then the main work (small programs first, then the main program). Chunks 4.4 (C pipeline and remaining checks) moves with the first C, into phase 3. Chunks 4.5 to 4.7 (Sony compiler settings, reuse, matching) move to the end of the project, possibly largely by reuse from sozud/psy-q-decomp, sotn-decomp or BFM-decomp.
2. **Why:** the owner's goals are the accessibility mod and a PC port. Both need Capcom's game code understood and in C; Sony's libraries are replaced in a port anyway (psxstack provides a replacement layer), and the PSY-Q decomp project is already matching them for the community. This replaces the earlier "full Sony match first" decision and the checkpoint after 4.2.
3. **Meanwhile:** Sony code stays as clearly labelled assembly, counted openly in every progress statement as "Sony library, not yet C". The full match of Sony code remains required before the project is called complete (Gate 8).

## 2026-11-30: Phase 4 plan and the no-sampling rule (decided by the owner)

1. **Phase 4 chunks approved** (see PLAN.md): 4.1 find Sony code, 4.2 versions, 4.3 split assembly, 4.4 C pipeline and remaining checks, 4.5 Sony compiler settings pilot, 4.6 reuse sotn-decomp C, 4.7 match the rest.
2. **Rule: never sample where a full check is possible.** Added to CLAUDE.md section 2 and INTEGRITY.md item 22. Raised by the owner's concern that spot-checking agent work could let errors linger.
3. **Hand-written assembly** stays as assembly only with evidence (instructions the compiler never emits, no compiler prologue, or shipped as assembly), counted openly as such. Optionally a plain C description may sit beside it, clearly marked as documentation, never built, never counted.
4. **Everything else becomes C**, Capcom's code included; Sony first by the earlier order decision.
5. **Decision checkpoint after chunk 4.2.** Once RE1's Sony library versions are known, report how much is already matched by sozud/psy-q-decomp (MIT, targets PSY-Q 3.5, scripts for 3.3, 3.6, 4.0), sotn-decomp (AGPL-3.0, 3.3 and 3.5) and Druthulu/BFM-decomp (Brave Fencer Musashi, AGPL-3.0, fully matched); the owner then chooses between keeping "full Sony match first" and moving to Capcom's code first with Sony later. Also noted for the PC port: gascarcella/psxstack (MIT), a PC-port runtime with a PSY-Q replacement layer.

## 2026-11-30: Public release preparation (decided by the owner)

1. **Disc note reworded neutrally:** the public documents say only that the owner owns the retail disc and the image used is verified byte-identical to the Redump dump. The original note is kept in private/PRIVATE_NOTES.md (ignored by git, backed up to the NAS).
2. **Fresh public start:** the public repository begins from a cleaned snapshot; the full earlier history stays only in the NAS bare repository, unchanged.
3. **"The owner" instead of the owner's first name**, everywhere, including the approval marker, which is now "Approved-by: owner". Gendered pronouns for the owner were also replaced with neutral wording.
4. **Machine details and personal paths removed** from tracked files (moved to private notes); scripts take paths from environment variables or private/local_env.sh.
5. **Speech-reader mention removed** from the public rules; the rule itself stays: reports are plain sentences, key information never only in a code block or table.
6. **Public commit identity:** the owner's GitHub username with GitHub's no-reply email address.
7. Verified by the main session after the redaction: no-game-bytes self-test passed; suite self-test 128 of 128 planted cases; all 7 checks pass; full build 13 of 13; no trace of the owner's name, machine name, paths, NAS model or the download note in tracked files.

## 2026-11-30: Gate 2 and publishing (decided by the owner)

1. **Gate 2 passed.** All 13 programs rebuild byte for byte from assembly only (SHA-1 and cmp), also from a fresh clone with only the disc files added (commit c2962a5).
2. **Public host: GitHub, with the NAS kept as backup.** Before anything is published: scan the whole git history (every version of every file) for game data, and review the documents for private details. Publishing waits until both are done and the owner has seen the review.
3. **INTEGRITY.md status update approved:** check 10 (clean build) and the two-way comparison part of check 9 are marked BUILT.

## 2026-11-30: Sony library code and integrity exceptions (decided by the owner)

1. **Reuse Castlevania's matched Sony library C, with credit, where versions match.** For Sony library functions where our game uses exactly the same library version as sotn-decomp, their matched C (AGPL-3.0) may be reused. Each reused file keeps its AGPL-3.0 notice and names its source (repository, path, commit) in a comment, and is listed in this file. Basis: GPL-3.0 section 13 in our LICENSE explicitly permits combining with AGPL-3.0 code; our own code stays GPL-3.0, and the AGPL network-interaction terms apply to the combination (not relevant to a game decomp). Checked against the licence text 2026-11-30.
2. **Match the remaining Sony functions ourselves**, the way sotn-decomp did, so the full match of the libraries (phase 4) is completed.
3. **Three integrity-check exceptions approved**, logged in tools/integrity/allowlist.txt: assembly in include/include_asm.h (splat's INCLUDE_ASM helper, needed while functions are still assembly; such functions still count as not decompiled); the integrity checks' own files under tools/integrity/ may contain the words they search for; tools/integrity/tool_manifest.sha256 may exceed the 1 MB size limit (it holds checksums of 9,245 tool files).
5. **Check fixes approved (protected files):** (a) the game-bytes check ignores 32-byte windows with fewer than 8 distinct byte values; evidence: all 8 false alarms were 2-value flag tables in SLUS_005.51, 11.6 percent of its windows have fewer than 8 distinct bytes, and real code windows have 15 to 20; a clean test case for a small-number list was added. (b) check_incbin no longer flags its own name "check_incbin"; test cases added. (c) The suite self-test computes the allow-list line number instead of assuming line 8 (the check itself unchanged).
4. **Explained to the owner before deciding:** leaving Sony code as assembly rebuilds the same bytes, so the checksum passes either way; the difference is readability, credibility of the progress numbers, and effort. A PC port replaces Sony's hardware libraries anyway.

## 2026-11-30: Making the project credible (decided by the owner)

1. **Licence: GPL-3.0.** The official text from gnu.org is in LICENSE (674 lines, SHA-256 3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986). Consequences to remember: GPL-3.0 code (for example from the Silent Hill decomp) may be reused with credit and a record here; MIT code (Soul Reaver) may be reused with its notice kept; AGPL-3.0 code (SOTN) may only be combined if those parts stay under AGPL, so it needs a separate decision; code with no licence (the two RE1 Dual Shock decomps) may never be copied.
2. **Going public: after Gate 2.** The repository becomes public once the assembly round trip builds and matches by checksum, so anyone with their own disc can verify it from the start. This changes the earlier "NAS only" decision from that point on. Where to host it publicly (for example GitHub, with the NAS kept as backup) is decided at Gate 2. Before publishing, check again that no game data is anywhere in the git history.
3. **Second version later: RE1 Dual Shock (SLUS-00747).** After the Director's Cut matches, add the 1998 Dual Shock version as a second build target from the same source, documenting every difference. This needs the owner's Dual Shock disc, checked against Redump the same way. Build files and configs should be organised by version from the start (for example config/us_dc/), so the second version slots in without restructuring.
4. **Credibility practices adopted:** one-command build that fails on a checksum mismatch; automatic checking of every commit once public; progress measured with objdiff and published honestly (assembly and non-matching code never counted as done); a decomp.me preset for RE1's compiler settings after phase 3; publishing the knowledge base and format notes.

## 2026-11-30: Direction after the survey of other decomps (decided by the owner)

1. **Continue RE1 (SLUS-00551) as the test project.** The owner was told that RE1 Dual Shock and RE2 Dual Shock (plus an RE2 prototype) already have claimed-complete but unlicensed and unverified decomps, that RE3 and Dino Crisis 1 have none found, and that Dino Crisis 2 has an early MIT-licensed project. The owner chose to keep going on RE1 as planned: every step verified under our rules, the result fully ours, and the method proven for the later games. The alternatives offered and not chosen were: verifying the Dual Shock decomps and asking their authors for a licence; switching to RE3 or Dino Crisis 1; or doing both RE1 and the verification.

2. **Gate 1 passed** (the owner, 2026-11-30).
3. **Sony library phase goal: full match first.** The moved-up phase 4 keeps its original Gate 4: every identified Sony library function is matched, or logged in STUBBORN.md with reasons, before compiler identification. Options explained to the owner: "name now, match later" (faster, gets to Capcom code sooner, deferred work) and "full match first" (weeks of work up front, about a third of the main program on the 1998 version, mixed library versions, but finished for good and reusable for the later games). The owner chose full match first. Note: Sony routines that were originally hand-written in assembly stay as assembly once that is shown with evidence (TESTING.md).

## 2026-11-30: Plan order changes (decided by the owner)

1. **Gate 0 passed.** All four conditions met: tools run with versions recorded, git refuses game data, NAS restore worked, phone alert received.
2. **Sony libraries before compiler identification.** Naming the Sony library code (old phase 4) now comes right after the assembly round trips and before compiler identification (old phase 3), so Sony code stays out of the compiler test. Reason: Sony's libraries were built with Sony's own settings and would confuse the test.
3. **Small programs first in the matching work.** The small stage programs (logo, prologue, title, select, ending, then the stages; smallest first) are matched before the main program, as quick wins that prove the whole pipeline end to end. Reason: the reference study reports these were compiled without optimisation on the 1998 release, which makes them easier; this is checked on our disc first.

## 2026-11-30: Setup decisions, third round (decided by the owner)

1. **Repository host:** NAS only. A bare repository on the owner's NAS plus the local working copy. Nothing is pushed to an outside service.
2. **Machine:** the owner's desktop PC. WSL was installed with the owner approving the admin prompt; no reboot turned out to be needed.
9. **NAS backup location:** a backup folder on the owner's NAS, holding the bare git repository (repo.git) and a copy of the game data folder (game/). Script: tools-setup/backup_to_nas.sh.
10. **Failure alerts:** Claude Code's built-in push notification to the Claude app on the owner's phone. No new tool or service.
3. **Disc image:** the owner owns the retail Director's Cut (US) disc. The image used is verified byte-identical to the Redump dump of that disc: it matches Redump disc 123 (SLUS-00551) exactly. The owner approved using it on that basis. This replaces the second-round "Disc source" wording below.
6. **Ubuntu release:** Ubuntu 24.04 LTS in WSL, not the newer default 26.04. Reason: the Castlevania decomp tests on 24.04, Silent Hill uses Python 3.12 (the 24.04 version), and 26.04's MIPS binutils looks like a pre-release snapshot. Research: research/toolchain_install_research_20261130.md.
7. **spimdisasm pin:** 1.42.5, the most recent (released 2026-11-30), with splat64 0.50.1. The owner chose it after hearing that 1.42.5 is 1.42.4 plus one narrow fix (duplicated align directives on user-provided align values). Both wheels downloaded and verified against PyPI's SHA-256.
8. **Existing Dual Shock decomps:** keep the target as SLUS-00551 and work from scratch. The two unlicensed Dual Shock (SLUS-00747) decomps by ThePerfectVale and MeganGrass are studied only: their findings (compiler, settings, file layout) are unconfirmed hints that we test ourselves. No code is copied from them.
5. **Conserve usage:** subagents only when truly necessary; small work is done directly. Added to `CLAUDE.md` section 5.
4. **Heavy lifting:** the owner asked that the heavy work (research, splitting, matching batches) be delegated to Fable model subagents, under the same rules in `CLAUDE.md`. The main session checks and verifies their results before anything counts.

## 2026-11-30: Setup decisions, second round (decided by the owner)

1. **Disc source:** the owner's own retail Director's Cut (US) disc. The image used must pass the fingerprint check in `docs/DISC_ID.md` before phase 2. (Wording replaced by the third-round "Disc image" entry above.)
2. **Repository:** private for now. Making it public is a later decision.
3. **Backups:** the repository and the disc image are both backed up to the owner's NAS.
4. **Unattended runs:** no size limit. Unattended work still runs in verified batches of 10 functions or fewer, and still stops at the first failure.
5. **Failure alerts:** when an unattended run stops on a failure, Claude Code sends the owner a phone notification, and writes the full details in `docs/PROGRESS.md`.
6. **Function naming:** functions keep address-based names (like `func_80012345`) until their purpose is confirmed. Guesses go in comments, not in names.
7. **decomp.me:** stubborn functions may be uploaded to decomp.me for help, after the research steps in `docs/RESEARCH_FIRST.md` have been done.
8. **Tools:** the toolchain list in `docs/TOOLCHAIN.md` is approved. Anything beyond it still needs the owner's approval.
9. **Usage:** use whatever Claude Code usage the plan allows. Other projects take priority if they need it.

## 2026-11-30: Project foundations (decided by the owner)

1. **Target game:** Resident Evil (1996), starting with RE1 before RE2, RE3, and Dino Crisis.
2. **Target release:** Director's Cut, North American PlayStation release. Exact printing to be confirmed by disc fingerprint in phase 1.
3. **Scope:** full byte-for-byte matching decompilation only. The accessibility mod and any PC port come later.
4. **Platform:** Windows with WSL.
5. **No shortcuts:** nothing counts as done unless verified by the diff tool and full build checksum. The forbidden list is in `CLAUDE.md`.
6. **Test before long stretches:** every long run of work starts with a verified pilot of 3 items, and every batch ends with a full build check.
7. **Research first:** check this project's notes, other decompilation projects, and decomp.me before attempting anything new, and after 3 failed matching attempts.

## Pending decisions

- **How phone notifications are sent.** Choose in phase 0. If it needs a tool or service not in `docs/TOOLCHAIN.md`, it needs the owner's approval.
- (Decided 2026-11-30: repository hosted on the NAS only. See third round above.)
