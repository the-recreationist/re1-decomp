# Sony PSY-Q library identification, US Director's Cut (SLUS-00551)

Phase 4.1. Written 2026-11-30. Not committed yet.

Status in one line. All four controls passed. 687 Sony function addresses are named in the main program. Every one of the 1314 exported rows was re-checked by a separate script with 0 mismatches. Five gaps (19,380 bytes) inside the library area are not identified. One tool defect was found and worked around, and it needs the owner's decision.

Everything here is signature evidence. It is not yet confirmed by matching. Version numbers are what the signatures say, nothing more.

All working files are in scratch/ghidra_41/ (ignored by git). No game bytes are in this file.

## 1. Method

Tools used. Ghidra 12.2 headless with the ghidra_psx_ldr extension. OpenJDK 25. Python 3 standard library. binutils objdump for the hand checks. Nothing was installed.

What the documentation says. The extension README is short. The file name PSYQ_LIBNAME_XXX it mentions is only for importing Sony LIB and OBJ files. It is not used for a game program. For a game program the rules are in the extension's source (lib/ghidra_psx_ldr-src.zip), which I read:

- The loader is chosen in headless mode with "-loader PsxLoader". The log then says "Using Loader: PSX Executables Loader".
- The loader looks for a Sony version tag in the program and stores it as the option "PsyQ Version". If it finds none, the analyzer silently uses 4.7.0.
- The analyzer "PsyQ Signatures" applies the signature files of that ONE version only. They are JSON files in the extension's data/psyq/<version>/ folder. There are 16 versions, 2.6 to 4.7.
- One signature is one whole Sony object file (for example SYS.OBJ of LIBGPU). Bytes that the linker fills in (addresses) are wildcards. Each signature carries the function names and their offsets.
- A signature with low entropy (below 3.0, and not a BIOS call stub) is not applied. It only gets a "Possible" comment. Only the first place a signature matches gets names.
- Scripts run headless with -postScript. Java scripts work out of the box. Python scripts need PyGhidra, which is not installed, so I used Java.

How it was actually run. Two ways, checked against each other.

1. Ghidra. Import with the PSX loader. Then a Java script (scratch/ghidra_41/scripts/ApplySigs41.java) calls the extension's own signature class (psyq.SigApplier) over the program's code range, with the extension's default settings. A second script (ExportPsx41.java) exports functions, symbols, comments and the control results.
2. Python (scratch/ghidra_41/psyq_match.py). The same matching rule, written again, run over all 16 versions and all 13 programs. This is needed because Ghidra applies one version only, and the task asks which version matched.

Proof that the Python matcher equals Ghidra. For 14 Ghidra runs the list of matched objects and addresses was compared with the Python result. All 14 were identical. Main program with 3.7: 260 objects, identical. Main program with 3.3: 175 objects, identical. Each of the 12 overlays with 3.7: 1 object each, identical.

Why the extension's analyzer was not used directly. See section 9, tool defect.

How the export was built (scratch/ghidra_41/consolidate.py). A match counts as "high" if it passes the extension's own entropy filter. High matches are accepted longest first. A shorter match that overlaps an accepted one is rejected and listed. Low matches are kept only inside the library area, and are marked low. The raw export is scratch/ghidra_41/sony_functions_raw.tsv.

## 2. Step 2: the loader works headless

Confirmed. For all 13 programs the log line is "Using Loader: PSX Executables Loader" and the language is PSX:LE:32:default. For SLUS_005.51 the loader detected PSY-Q version 3.7.0 from the version tag. For the 12 overlays it detected no version.

## 3. Controls (step 3)

Each control is a Sony debug string. The function that uses the string must get the right name. Version 3.7 signatures, Ghidra run.

- ResetGraph. String at 80010E90. Used at 80062DF0. Function at 80062D9C. Name given: ResetGraph. PASS.
- DrawSync. String at 80010F4C. Used at 80063280. Function at 8006325C. Name given: DrawSync. PASS.
- ClearOTag. String at 80010FB4. Used at 800636E0. Function at 800636AC. Name given: ClearOTag. PASS.
- CdSearchFile. String at 800116B0. Used at 80079B40. The signature names CdSearchFile at 80079984, and the next named function (_cmp) is at 80079C50, so the string is used inside CdSearchFile. PASS, with one remark. Ghidra reported the containing function as "ISO9660_OBJ_F8" at 80079A7C. That is a "text_" label from the signature which the extension turns into a function. Disassembly shows 80079A7C is the middle of a loop, with no function start. So "text_" labels are not reliable function starts. They are kept in the export as kind "text_label", separate from named functions.

The same four names come out of the Python matcher.

## 4. Counts per program (step 4)

SLUS_005.51. 275 Sony objects identified with high confidence, 158,464 bytes. 26 more with low confidence, 1,228 bytes. 687 distinct named function addresses: 654 high, 33 low. Export rows: 1254 (688 named rows, 566 text_label rows; two names can share one address).

Each of the 12 overlays (LOGO, PROLOGUE, TITLE, SELECT, ENDING, STAGE1 to STAGE7). No high-confidence match in any version. One low-confidence object each: NONE2.OBJ, 24 bytes, at the very end of the code. It gives 5 names on 3 addresses: __main (the empty function), __SN_ENTRY_POINT with stup2 and stup1 (the header's entry point), and stup0. Export rows: 5 per overlay, 60 in total.

Total export rows: 1314.

## 5. Libraries and versions (signature evidence, not yet confirmed)

The main program mixes two generations. Most libraries match 3.7. The two sound libraries match 3.3. "Best version" below is the version whose signatures cover the most identified bytes of that library.

- Start-up object 2MBYTE.OBJ. 1 object, 196 bytes. Same in every version, so it says nothing about the version.
- LIBAPI. 38 objects, 1,840 bytes. Best 3.7. PAD.OBJ matches 3.7 only. Most of the rest are 16-byte BIOS call stubs that match every version.
- LIBC. 1 object (sprintf), 2,140 bytes. 3.7 and 4.0 equal. The same bytes also match LIBC2's sprintf.
- LIBC2. 15 objects, 2,912 bytes. 3.7 and 4.0 equal.
- LIBCARD. 9 objects, 584 bytes. Best 3.7.
- LIBPRESS. 2 objects, 2,808 bytes. 3.7 and 4.0 equal.
- LIBGPU. 4 objects, 18,140 bytes. Best 3.7. All 4 match 3.7. Only 2 match 4.0.
- LIBGS. 35 objects, 21,752 bytes. 3.7 and 4.0 equal.
- LIBGTE. 88 objects, 50,316 bytes. Best 3.7 (87 of 88). 4.0 matches 86. One object (MSC00.OBJ at 8006B694) matches only 3.3 to 3.5.
- LIBCD. 14 objects, 16,100 bytes. Best 3.7. All 14 match 3.7. Only 9 match 4.0.
- LIBETC. 5 objects, 3,420 bytes. 3.7 and 4.0 equal.
- LIBSN. 4 objects, 284 bytes. Same in 3.3 to 4.6. No version information.
- LIBSND. 35 objects, 24,624 bytes. Best 3.3 (33 of 35). Two objects match only later versions: VM_PROG.OBJ at 80085E10 (3.6 to 4.0) and UT_PB.OBJ at 80086E50 (3.6 only).
- LIBSPU. 24 objects, 13,348 bytes. Best 3.3 (all 24). 3.4 matches 22.

Reading of this. Where 3.7 and 4.0 differ (LIBGPU, LIBCD, LIBCARD, LIBAPI, LIBGTE), 3.7 always wins. This agrees with the version tag the loader found (3.7.0). The sound libraries are older (3.3). GUESS: the true LIBSND is a build that is not in the signature set (between 3.3 and 3.6), because two of its objects match only 3.6 and large parts of it match nothing (section 6). This needs real PSY-Q library files to settle.

Libraries with no match at all: LIBMATH, LIBCOMB, LIBSIO, LIBGUN, LIBTAP, LIBMCRD, LIBDS (only tiny coincidences).

## 6. Address ranges (step 6)

Main program code is 80011CA0 to 8008AACB.

Capcom code: 80011CA0 to 8005EF2B. Sony code: 8005EF2C to 8008AACB (179,104 bytes), to the end of the code. It is one block. The boundary is exact: a normal function ends at 8005EF2B, the empty function __main is at 8005EF2C, and the start-up routine is at 8005EF34, which is the header's entry point.

No high-confidence match lies below 8005EF2C.

Calls across the boundary. 1033 calls go from the Capcom area into the library area. One real call goes back: the start-up code at 8005EFD4 calls 8003124C. So 8003124C is the game's main function (the call is certain; the name "main" is the usual meaning of that call).

Order of libraries inside the block: start-up object, LIBAPI, LIBC2 and LIBC, LIBCARD, LIBPRESS, LIBGPU, LIBGS, LIBGTE, LIBCD, LIBETC, LIBSN, LIBSND, LIBSPU. A few small objects of LIBAPI and LIBC2 sit inside other libraries' ranges, pulled in where they are needed.

Coverage. 159,692 of the 179,104 bytes are identified. 19,412 bytes are not, in 9 gaps.

Four tiny gaps of 8 bytes each: 8006B68C, 8006B714, 8007C380, 8007C398. Two hold zeros. Two hold words that are not sensible code. GUESS: linker padding between objects (the known psylink padding).

Five large gaps, all inside the LIBSND range:
- 800827CC to 80083B33, 4,968 bytes.
- 80083B44 to 80085A2F, 7,916 bytes.
- 80085A40 to 80085E0F, 976 bytes.
- 80085FA0 to 80086E4F, 3,760 bytes.
- 80086EE0 to 800875BF, 1,760 bytes.

These contain code (41 function returns). They are called from identified library code (39 calls), from each other (30 calls) and from Capcom code (7 calls). They never call Capcom code. GUESS: they are LIBSND objects (the voice manager) from a build the signatures do not cover. They are not identified. They are 19,380 bytes of Sony-area code with no names.

Overlays. No overlay contains Sony library code that the signatures can see, except the 24-byte start-up object NONE2.OBJ at the end of each one. This answers the earlier GUESS in KNOWLEDGE.md: the empty function and the entry stub at the end of each overlay are Sony's NONE2.OBJ. Evidence: the bytes match that signature in versions 2.6 to 3.6.11, and its entry label sits exactly on the header's entry point in all 12 overlays. Caution: the signature is short and low in entropy, and 3.7 and 4.0 do not ship a NONE2 signature, so the version is unknown.

## 7. Full verification of every identification

Script: scratch/ghidra_41/verify_signatures.py. Output: scratch/ghidra_41/verify_signatures.out. It does not use Ghidra and does not share code with the matcher. For every export row it reads the signature from the extension's JSON files and compares the program's bytes with it, skipping the wildcard positions. It also checks the name and its offset.

Tested first. Known match (LIBGPU SYS.OBJ at 80062D9C, name ResetGraph): reported match. Same signature 4 bytes later: reported mismatch. A LIBCD signature at ResetGraph's address: reported mismatch. Right bytes with the wrong name: reported mismatch. All self-tests passed.

Result. Rows re-checked: 1314. Confirmed: 1314. Mismatches: 0.

Limit of this check. It proves the bytes agree with the signatures. It reads the same signature data as the matcher, so it cannot catch a wrong name inside the signature data, or two names with the same bytes. Those are the ambiguities below.

Ambiguities found (all in SLUS_005.51 unless stated).

Same bytes, two different function names, decided by hand:
- 8008A12C. S_R.OBJ (SpuRead) and S_W.OBJ (SpuWrite) have identical signatures. The export's first name was SpuRead. Disassembly: the function's only call goes to 80088884, which the LIBSPU SPU.OBJ signature names _spu_write. So it is SpuWrite. This is the same trap as the known mislabel in the Dual Shock project. There is no SpuRead in the program.
- 8007C89C. READ.OBJ (PCread) and WRITE.OBJ (PCwrite) have identical signatures. It calls _SN_read at 8007C95C, which is the break instruction with code 0x105. So it is PCread.
- 8006FE6C and 80070194. GsTMDdivF3L or GsTMDdivF3LFG. The two copies differ in one call only. The first calls RotAverageNclipColorCol3, the second RotAverageNclipColorDpq3. INFERENCE: first is GsTMDdivF3L, second is GsTMDdivF3LFG (Dpq is depth cue, FG is fog).
- 800715E4 and 80071828. GsTMDdivG3L or GsTMDdivG3LFG. Same pattern. INFERENCE: first G3L, second G3LFG.
- 80071F60 and 800721D8. GsTMDdivTG3L or GsTMDdivTG3LFG. Same pattern. INFERENCE: first TG3L, second TG3LFG.
These hand decisions are in the export columns hand_resolved_name and hand_evidence.

Same bytes, two different function names, NOT decided:
- 80069814, 4,568 bytes. GsSortObject5 (PRESET2.OBJ) or GsSortObject5J (PRESET3.OBJ).
- 800681F0, 1,448 bytes. GsSetRefView2 (GS_131.OBJ, 3.7 and 4.0) or GsSetRefViewUnit (RVWUNIT.OBJ, 4.0 only). Likely GsSetRefView2, since the library is 3.7.

Same bytes, same function name, two libraries (harmless for naming):
- 80060010 sprintf, LIBC or LIBC2. 8006086C memmove, LIBC or LIBC2. 8005F000 (BIOS stub C112), LIBAPI or LIBCARD.
- 800608D8, 800608E8, 80060930, 80060940, 80060A0C, 80060A1C, 80060A2C. Card BIOS stubs. LIBCARD in 3.0 and later, LIBAPI in 2.6.
- 800875C0 SpuInit (LIBSPU S_I.OBJ) also matches LIBSND UT_ROFF.OBJ (SsUtReverbOff) of 3.5 and later. 80088B5C SpuInitHot (S_IH.OBJ) also matches UT_RON.OBJ (SsUtReverbOn). Kept as the LIBSPU names, because the library is 3.3 and these objects are in the LIBSPU range.

Same bytes, object renamed between versions (same function):
- 8007C974, 8007C9F4, 8007CA44, 8007CACC, 8007F030 (LIBSND object names differ between 3.3 and 3.6).

Same function, different name by version. The export uses the best version's name and lists the others in the column other_names_same_bytes:
- 8005F0E0 firstfile or firstfile2. 8005F590 InitPAD2 or InitPAD. 8005F5A0 StartPAD2 or StartPAD. 8005F5B0 StopPAD2 or StopPAD. 8005F5C0 PAD_init2 or PAD_init. 8005F614 DesablePAD or DisablePAD.
- 80060A0C InitCARD2 or InitCARD. 80060A1C StartCARD2 or StartCARD. 80060A2C StopCARD2 or StopCARD.
- 8007F428 seq_close or _SsClose. 80080B90 Snd_pause or _SsSndPause. 80080C30 Snd_nextpause or _SsSndNextPause. 80080C94 Snd_play or _SsSndPlay. 80080CC0 Snd_replay or _SsSndReplay. 80080F5C Snd_SetReplayMode or _SsSndSetReplayMode. 800810F4 Snd_stop or _SsSndStop. 80081FB0 SpuVmDamperOff or _SsVmDamperOff.
- 80085E10, 80085E84, 80085ED8, 80085F4C. SpuVmSetProgVol, SpuVmGetProgVol, SpuVmSetProgPan, SpuVmGetProgPan, or the same with the prefix _SsVm.

A shorter signature also matches at the start of an accepted object (12 objects). The longer one was kept:
- 80079984 ISO9660.OBJ: 3.7 signature (2,496 bytes) kept; the 4.0 one (2,444 bytes) also matches as a prefix. This shows that a match in a version does not prove that version.
- 80080B90 PAUSE.OBJ and 80080D28 SSPLAY.OBJ: 3.3 kept, shorter 3.5 and 3.6 variants also match.
- 8006BA4C, 8006D29C, 8006DCBC, 8006E82C, 8006F29C: LIBGTE objects that 4.6 splits into smaller ones.
- 8005F298, 8006708C, 80077AE0, 800823F4: a 16 or 32 byte low-entropy signature matches the first small function of a large object. Coincidence.

Tiny low-entropy signatures that match inside larger accepted objects. The verification output lists 99 addresses where some signature puts another name. Apart from the cases above, all of them are 16 to 48 byte signatures (for example the group CdSync, CdReady, CdFlush, CdDataSync, GsSetProjection, PadStop, SsQuit and others, which share one 32-byte shape) matching small functions inside big objects. The big object's name was kept every time. The full list with addresses is in verify_signatures.out under "AMBIGUITY C".

Low-confidence identifications in the main program (26 objects, 33 named addresses). These pass only the weak filter. Treat each as a hint. The weakest: 80067850 and 800681E0 (GsSetNearClip, or GsSetFarClip, or GsSetWorkBase: one 16-byte shape that matches 12 places), 800679F0 (GsSetProjection or 15 other names), 80083B34 and 80085A30 (SsUtVibrateOn and Off: two empty functions, a shape that matches 16 places; both lie in the unidentified gaps). The stronger ones sit exactly between identified objects of their own library, for example EnterCriticalSection at 8005F070 and ExitCriticalSection at 8005F080.

Low-entropy matches outside the library area, not exported: 75 in the Capcom area of the main program, and 1 per overlay. All are tiny shapes (empty functions and one-instruction getters). List: scratch/ghidra_41/low_outside.tsv.

## 8. Hand spot-checks (step 5)

Done by disassembly with objdump. 17 checks.

1. ResetGraph, 80062D9C. Loads the address of its debug string. Correct.
2. DrawSync, 8006325C. Checks the debug level, loads its string, calls the print routine through a pointer. Correct.
3. ClearOTag, 800636AC. Same pattern with its own string. Correct.
4. CdSearchFile, 80079984. Its string is passed to printf at 80079B44. Correct. The label at 80079A7C is not a function start.
5. SpuWrite, 8008A12C. Limits the size to 0x7F000 and calls _spu_write. The first export name SpuRead was wrong. Corrected by hand.
6. PCread, 8007C89C. Calls _SN_read. Correct, and PCwrite ruled out.
7. _SN_read, 8007C95C. Is the break instruction with code 0x105, then returns minus one on failure. Correct.
8. rand, 8005F6D0. Multiplies by 0x41C64E6D, adds 12345, shifts right 16, masks 0x7FFF. Correct. srand at 8005F700 stores its argument in the same variable. Correct.
9. strlen, 8005FFE0. Counts bytes up to a zero. Correct.
10. memcpy, 80065E40. Byte copy loop, returns the destination. Correct.
11. EnterCriticalSection, 8005F070 (low confidence). Sets the first argument to 1 and makes a system call. Correct.
12. InitPAD2, 8005F590. BIOS table B call number 0x12, which is the BIOS pad init call. Correct.
13. Start-up, 8005EF34 (2MBYTE.OBJ). Clears the bss range already recorded in KNOWLEDGE.md. Correct. 8005EF2C is an empty function (__main).
14. VSync, 8007BA7C. Reads two hardware pointers and a counter at its start. Plausible. Not checked to the end.
15. GsTMDdivF3L pair, 8006FE6C and 80070194. The two copies differ in one call instruction. See section 7.
16. SsUtVibrateOn and Off, 80083B34. Two empty functions. The match is trivial. Stays low confidence.
17. Overlay start-up, LOGO.EXE 800E03A4. Empty function, then set gp, then jump to the first function. Fits NONE2.OBJ.

Result: 15 correct, 1 wrong first name (SpuRead, fixed to SpuWrite), 1 trivial (item 16). The one error was exactly the kind the task warned about: two Sony objects with identical bytes.

## 9. Problems and uncertainties

Tool defect (needs the owner's decision). In this Ghidra install the native programs have no execute permission: the decompiler (Ghidra/Features/Decompiler/os/linux_x86_64/decompile), sleigh in the same folder, and the two GNU demangler programs. The log says "Permission denied". Effects: no decompiler in Ghidra at all, and the extension's "PsyQ Signatures" analyzer stops with an error after its first address range, because its last step needs the decompiler. On the first try it named none of the control functions. I did not change the install. Workaround used: call the extension's signature class directly from a script, which needs no decompiler. The fix is probably one chmod on those four files (GUESS, not tried). Ghidra's function discovery was also weaker without the decompiler, so Ghidra's own function sizes were not used; sizes in the export come from the signature label offsets.

The analyzer still ran once inside each Ghidra run, in spite of being switched off in the script. It failed the same way each time. It does not affect the results used here, which come from the SigApplier log and the Python matcher.

Sizes. The export has two size columns. Both are distances to the next label inside the same object, so they include any padding and any unnamed static functions. Real function sizes must come from splat later.

"text_" labels. 566 rows. Some are real static functions, some are jump targets inside a function (proved for 80079A7C). Do not use them as function starts without checking.

Versions. Many objects are byte-identical across versions. A match never proves a version. The 3.7 and 3.3 statements rest on the objects that differ between versions. The sound library version is uncertain.

Not identified: the five gaps in section 6 (19,380 bytes).

Game-specific patches. The extension ships patches for three other games only. None applies here.

Ghidra was run on the overlays with the 3.7 signatures only. The Python matcher covered all 16 versions for them.

## 10. Files (all under scratch/ghidra_41/)

- sony_functions_raw.tsv: the raw export, 1314 rows. Columns: program, address, two sizes, name, kind, library, object, object address and size, label offset, confidence, entropy, versions matched, number of places the signature matched, aliases, other names for the same bytes, hand-resolved name and its evidence.
- objects_accepted.tsv: one row per identified object, with its range.
- verify_signatures.py and verify_signatures.out: the full re-check.
- all_matches.tsv: every signature hit, every version, every program. consolidate_report.txt: rejected overlaps, aliases, version tally, gaps.
- low_outside.tsv, gaps.out, resolutions.tsv.
- Scripts: run_one.sh, scripts/ApplySigs41.java, scripts/ExportPsx41.java, psyq_match.py, consolidate.py, cmp_ghidra.py, gaps.py, dis.py.
- Ghidra output per run: out/<label>/, logs/, proj/.
