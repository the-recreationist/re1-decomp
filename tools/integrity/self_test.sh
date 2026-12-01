#!/usr/bin/env bash
# self_test.sh - prove every integrity check on planted known-bad and known-clean samples.
# Part A runs each check on sample files (--extra) beside an empty temporary git repo.
# Part B builds a temporary copy of the integrity setup as its own git repo (with small fake
# "original programs" and a small fake tools folder), installs the hooks THERE, and makes
# real commits that must be accepted or refused.
# Part C runs run_all.sh on the real repo.
# Nothing is written to the real repo, and the hooks are never installed into it.
# Prints PASS or FAIL per case and an overall result. Exit 0 only if every case passed.
set -uo pipefail
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit 2
REAL=$(cd "$HERE/../.." && pwd) || exit 2
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
PY=(python3 -I -B)
fail=0
cases=0

ok() { echo "PASS  $1"; cases=$((cases + 1)); }
bad() {
    echo "FAIL  $1"
    cases=$((cases + 1))
    fail=1
    echo "${2:-}" | tail -6 | sed 's/^/        | /'
}
# expect LABEL WANTED_EXIT NEEDLE COMMAND... : exit code must match and NEEDLE (if not empty)
# must appear in the output.
expect() {
    local label=$1 want=$2 needle=$3 out rc
    shift 3
    out=$("$@" 2>&1)
    rc=$?
    if [[ $rc -eq $want ]] && { [[ -z $needle ]] || grep -qF -- "$needle" <<<"$out"; }; then
        ok "$label"
    else
        bad "$label (exit $rc, wanted $want${needle:+, wanted text '$needle'})" "$out"
    fi
}

# ---------------------------------------------------------------- Part A: sample files
echo "== Part A: each check on planted samples"
C="$T/clean"
mkdir -p "$C" "$T/s"
git -C "$C" init -q
echo "clean repo" > "$C/README.md"
git -C "$C" add README.md
git -C "$C" -c user.name=selftest -c user.email=selftest@example.invalid commit -q -m base
AL="$T/empty_allowlist.txt"
cp "$HERE/allowlist.txt" "$AL"
S="$T/s"

# --- check_incbin
inc() { "${PY[@]}" "$HERE/check_incbin.py" "$C" --allowlist "$AL" --extra "$@"; }
printf '.section .data\n.incbin "orig.bin"\n' > "$S/pos_incbin.s"
printf '#define INCBIN(name, file) __asm__(".incbin \\"" file "\\"")\n' > "$S/pos_incbin_macro.h"
printf 'all:\n\tmips-linux-gnu-objcopy -I binary -O elf32-tradlittlemips a.dat a.o\n' > "$S/pos_objcopy.mk"
printf 'objcopy \\\n  --input-target=binary x.dat x.o\n' > "$S/pos_objcopy_cont.sh"
printf 'SECTIONS { .text : { BYTE(0x12) LONG(0x12345678) } }\n' > "$S/pos_linker_data.ld"
printf 'INPUT(orig.o)\n' > "$S/pos_linker_input.ld"
printf '.word 1\n# objcopy -O binary out.elf out.dat  (binary OUTPUT is fine)\n' > "$S/neg_plain.s"
printf 'int GET_INPUT(void);\nlong x = (long)(3);\n' > "$S/neg_code.c"
printf 'Our rule: no .incbin and no INPUT( lines.\n' > "$S/rev_doc.md"
printf 'run check_incbin on the tree\n' > "$S/neg_checkname.sh"
printf 'run check_incbin, then .incbin "x.bin"\n' > "$S/pos_checkname_and_incbin.sh"
expect "incbin: the check's own name check_incbin passes" 0 "0 FAIL" inc "$S/neg_checkname.sh"
expect "incbin: a real .incbin next to the check's name is still flagged" 1 "pos_checkname_and_incbin.sh:1" inc "$S/pos_checkname_and_incbin.sh"
expect "incbin: flags .incbin directive" 1 "pos_incbin.s:2" inc "$S/pos_incbin.s"
expect "incbin: flags upper-case INCBIN macro" 1 "pos_incbin_macro.h:1" inc "$S/pos_incbin_macro.h"
expect "incbin: flags objcopy -I binary" 1 "objcopy with binary input" inc "$S/pos_objcopy.mk"
expect "incbin: flags objcopy --input-target=binary over a continued line" 1 "pos_objcopy_cont.sh:1" inc "$S/pos_objcopy_cont.sh"
expect "incbin: flags linker BYTE( and LONG(" 1 "linker INPUT/data command" inc "$S/pos_linker_data.ld"
expect "incbin: flags linker INPUT(" 1 "pos_linker_input.ld:1" inc "$S/pos_linker_input.ld"
expect "incbin: clean assembly with objcopy -O binary passes" 0 "0 FAIL" inc "$S/neg_plain.s"
expect "incbin: clean C with GET_INPUT( and (long)( passes" 0 "0 FAIL" inc "$S/neg_code.c"
expect "incbin: .md mention is REVIEW, not a failure" 0 "REVIEW check_incbin" inc "$S/rev_doc.md"
printf 'check_incbin\t%s\tself-test sample\tapproved 2026-11-30 by owner\n' "$S/pos_incbin.s" > "$T/allow_one.txt"
expect "allow-list: listed file is ALLOWED, not failed" 0 "ALLOWED check_incbin" \
    "${PY[@]}" "$HERE/check_incbin.py" "$C" --allowlist "$T/allow_one.txt" --extra "$S/pos_incbin.s"
expect "allow-list: entry does not cover a different file" 1 "pos_linker_input.ld:1" \
    "${PY[@]}" "$HERE/check_incbin.py" "$C" --allowlist "$T/allow_one.txt" --extra "$S/pos_linker_input.ld"
printf 'check_incbin\t%s\tno approval field\n' "$S/pos_incbin.s" > "$T/allow_bad.txt"
expect "allow-list: malformed entry stops the check with exit 2" 2 "malformed allow-list entry" \
    "${PY[@]}" "$HERE/check_incbin.py" "$C" --allowlist "$T/allow_bad.txt" --extra "$S/pos_incbin.s"

# --- check_asm_in_c
asmc() { "${PY[@]}" "$HERE/check_asm_in_c.py" "$C" --allowlist "$AL" --extra "$@"; }
printf 'void f(void) {\n    __asm__("addiu $sp, $sp, -8");\n}\n' > "$S/pos_inst.c"
printf 'int g(void) {\n    register int x asm("$4");\n    return x;\n}\n' > "$S/pos_pin.c"
printf 'extern int foo __asm__("bar");\n' > "$S/pos_alias.c"
printf 'void h(void) {\n    __asm__("");\n}\n' > "$S/pos_empty.c"
printf 'void h2(void) {\n    asm("# marker here");\n}\n' > "$S/pos_marker.c"
printf 'void k(void) {\n    __asm { nop }\n}\n' > "$S/pos_block.c"
printf '#define NOP_HERE __asm__("nop")\n' > "$S/pos_define.h"
printf '#ifndef A\n#define A(X) \\\n    foo(X)\n#endif\n#define INC(NAME) \\\n    __asm__( \\\n        ".include \\"" #NAME ".s\\"\\n" \\\n    )\n#if 1\n__asm__(".include \\"labels.inc\\"\\n");\n#endif\n' > "$S/pos_multiline.h"
printf '/* no asm here: __asm__("nop") is only in this comment */\n// asm too\nconst char *s = "asm __asm__";\nint asm_count, my__asm__x, plasma;\n' > "$S/neg_clean.c"
printf '__asm__("nop") in a text file, not C\n' > "$S/neg_notc.txt"
printf 'volatile int v; /* FAKEMATCH: a fake match trick */\n' > "$S/rev_volatile.c"
expect "asm: flags instruction text" 1 "pos_inst.c:2: __asm__ token, class: instruction text" asmc "$S/pos_inst.c"
expect "asm: flags register pin" 1 "pos_pin.c:2: asm token, class: register pin" asmc "$S/pos_pin.c"
expect "asm: flags label alias" 1 "pos_alias.c:1: __asm__ token, class: label alias" asmc "$S/pos_alias.c"
expect "asm: flags empty string" 1 "pos_empty.c:2: __asm__ token, class: empty-or-marker string" asmc "$S/pos_empty.c"
expect "asm: flags marker string" 1 "pos_marker.c:2: asm token, class: empty-or-marker string" asmc "$S/pos_marker.c"
expect "asm: flags __asm { } block" 1 "pos_block.c:2: __asm token, class: instruction text" asmc "$S/pos_block.c"
expect "asm: flags asm inside a #define" 1 "pos_define.h:1: __asm__ token, class: instruction text" asmc "$S/pos_define.h"
expect "asm: flags asm in a multi-line #define" 1 "pos_multiline.h:6: __asm__ token, class: instruction text" asmc "$S/pos_multiline.h"
expect "asm: flags file-scope asm after #if" 1 "pos_multiline.h:10: __asm__ token, class: instruction text" asmc "$S/pos_multiline.h"
expect "asm: comments, strings and look-alike names pass" 0 "0 FAIL, 0 REVIEW" asmc "$S/neg_clean.c"
expect "asm: non-C file is not scanned" 0 "0 FAIL" asmc "$S/neg_notc.txt"
expect "asm: volatile is REVIEW only" 0 "rev_volatile.c:1: volatile keyword" asmc "$S/rev_volatile.c"
expect "asm: FAKEMATCH is REVIEW only" 0 "the words 'FAKEMATCH'" asmc "$S/rev_volatile.c"
expect "asm: 'fake match' is REVIEW only" 0 "the words 'fake match'" asmc "$S/rev_volatile.c"

# --- check_sony_and_assets
sony() { "${PY[@]}" "$HERE/check_sony_and_assets.py" "$C" --allowlist "$AL" --extra "$@"; }
EX="$REAL/game/extracted"
echo "notes" > "$S/pos_ext.LIB"
echo "notes" > "$S/pos_ext.o"
echo "notes" > "$S/pos_ext.tim"
printf 'LNK\002sample' > "$S/pos_lnk.dat"
printf 'LIB\001sample' > "$S/pos_lib.dat"
head -c 2048 "$EX/SLUS_005.51" > "$S/pos_real_psx_header.dat"
cp "$EX/PSX/ITEM_M2/MAP03.TIM" "$S/pos_real_tim.dat"
head -c 4096 "$EX/PSX/MOVIE/STFC.STR" > "$S/pos_real_str.dat"
printf 'pBAV\007\000\000\000' > "$S/pos_vab.dat"
printf 'RIFF\044\000\000\000CDXAfmt ' > "$S/pos_xa.dat"
printf '\100\001\000\070\001\000\002\000' > "$S/pos_bs.dat"
{ printf '\000\377\377\377\377\377\377\377\377\377\377\000'; echo sector; } > "$S/pos_rawcd.dat"
{ head -c 32769 /dev/zero; printf 'CD001'; } > "$S/pos_iso.dat"
printf '\177ELF\001\001\001' > "$S/pos_elf.dat"
printf '!<arch>\nmember' > "$S/pos_ar.dat"
printf 'abc\000def' > "$S/pos_nul.dat"
printf 'caf\351 in Latin-1\n' > "$S/pos_notutf8.txt"
{ head -c 1048576 /dev/zero | tr '\0' 'a'; echo; } > "$S/pos_big.txt"
head -c 1048576 /dev/zero | tr '\0' 'a' > "$S/neg_exactly_1mb.txt"
printf '\020\000\000\000\377\377\377\377\014\000\000\000' > "$S/neg_weak_tim.dat"
printf 'Library notes: plain text that merely starts with the letters Lib.\n' > "$S/neg_text.txt"
printf 'Sony Computer Entertainment America\nPSY-Q and Psy-Q by SN Systems\n#include <libgpu.h>\n' > "$S/rev_words.md"
echo "/* our own prototypes */" > "$S/LIBGTE.H"
expect "sony: flags extension .LIB" 1 "forbidden file extension .lib" sony "$S/pos_ext.LIB"
expect "sony: flags extension .o" 1 "forbidden file extension .o" sony "$S/pos_ext.o"
expect "sony: flags extension .tim" 1 "forbidden file extension .tim" sony "$S/pos_ext.tim"
expect "sony: flags LNK magic" 1 "PSY-Q object file" sony "$S/pos_lnk.dat"
expect "sony: flags LIB magic" 1 "PSY-Q library file" sony "$S/pos_lib.dat"
expect "sony: flags PS-X EXE magic (real game header)" 1 "PlayStation executable" sony "$S/pos_real_psx_header.dat"
expect "assets: flags TIM (real game TIM file)" 1 "TIM image" sony "$S/pos_real_tim.dat"
expect "assets: flags STR (real game movie sectors)" 1 "STR movie sector" sony "$S/pos_real_str.dat"
expect "assets: flags VAB magic pBAV" 1 "VAB sound bank" sony "$S/pos_vab.dat"
expect "assets: flags RIFF CDXA" 1 "CD-XA" sony "$S/pos_xa.dat"
expect "assets: flags BS frame header" 1 "BS movie frame" sony "$S/pos_bs.dat"
expect "assets: flags raw CD sector sync" 1 "raw CD image" sony "$S/pos_rawcd.dat"
expect "assets: flags ISO 9660 CD001" 1 "ISO 9660" sony "$S/pos_iso.dat"
expect "assets: flags ELF object" 1 "ELF object" sony "$S/pos_elf.dat"
expect "assets: flags ar archive" 1 "ar archive" sony "$S/pos_ar.dat"
expect "assets: flags binary file with NUL byte" 1 "pos_nul.dat: binary (non-text) file" sony "$S/pos_nul.dat"
expect "assets: flags non-UTF-8 file as binary" 1 "pos_notutf8.txt: binary (non-text) file" sony "$S/pos_notutf8.txt"
expect "assets: flags file over 1 MB" 1 "over the 1048576 byte limit" sony "$S/pos_big.txt"
expect "assets: text file of exactly 1 MB passes" 0 "0 FAIL" sony "$S/neg_exactly_1mb.txt"
expect "sony: plain text starting with 'Lib' passes" 0 "0 FAIL, 0 REVIEW" sony "$S/neg_text.txt"
out=$(sony "$S/neg_weak_tim.dat" 2>&1)
if grep -q "TIM image" <<<"$out"; then bad "assets: 0x10 id with invalid flags must not be called a TIM" "$out"
else ok "assets: 0x10 id with invalid flags is not called a TIM (still fails as binary)"; fi
expect "sony: 'Sony Computer Entertainment' is REVIEW only" 0 "phrase 'Sony Computer Entertainment', 1 time" sony "$S/rev_words.md"
expect "sony: 'Psy-Q' in any case is REVIEW only" 0 "phrase 'Psy-Q', 2 time" sony "$S/rev_words.md"
expect "sony: 'SN Systems' is REVIEW only" 0 "phrase 'SN Systems'" sony "$S/rev_words.md"
expect "sony: SDK header name in text is REVIEW only" 0 "rev_words.md:3: SDK header name LIBGPU.H" sony "$S/rev_words.md"
expect "sony: file named like an SDK header is REVIEW only" 0 "file is named like a Sony SDK header" sony "$S/LIBGTE.H"

# --- check_tool_manifest
TOOLS="$T/tools"
for d in gcc src mkpsxiso bin venv ghidra ghidra-ext; do mkdir -p "$TOOLS/$d"; echo "tool $d" > "$TOOLS/$d/file.txt"; done
mkdir -p "$TOOLS/src/pkg/__pycache__"
echo "print(1)" > "$TOOLS/src/pkg/mod.py"
echo "cache" > "$TOOLS/src/pkg/__pycache__/mod.pyc"
ln -s file.txt "$TOOLS/venv/link"
TM="$T/tool_manifest.sha256"
tm() { "${PY[@]}" "$HERE/check_tool_manifest.py" "$C" --manifest "$TM" "$@"; }
expect "tools: missing manifest is exit 2" 2 "" tm
expect "tools: --generate writes the manifest" 0 "wrote 9 entries" tm --generate --tools "$TOOLS"
expect "tools: unchanged tools pass" 0 "0 FAIL" tm
echo "patched" >> "$TOOLS/gcc/file.txt"
expect "tools: flags a changed file" 1 "gcc/file.txt: changed" tm
echo "tool gcc" > "$TOOLS/gcc/file.txt"
echo "new" > "$TOOLS/bin/extra"
expect "tools: flags an added file" 1 "bin/extra: added" tm
rm "$TOOLS/bin/extra"
mv "$TOOLS/ghidra/file.txt" "$T/held.txt"
expect "tools: flags a removed file" 1 "ghidra/file.txt: removed" tm
mv "$T/held.txt" "$TOOLS/ghidra/file.txt"
ln -sfn /bin/sh "$TOOLS/venv/link"
expect "tools: flags a re-pointed symbolic link" 1 "venv/link: changed" tm
ln -sfn file.txt "$TOOLS/venv/link"
echo "more cache" > "$TOOLS/src/pkg/__pycache__/other.pyc"
expect "tools: restored tools pass; __pycache__ is ignored as documented" 0 "0 FAIL" tm
# Ghidra's runtime lock files are ignored (owner-approved 2026-11-30); other added files are not.
echo "lock" > "$TOOLS/ghidra/x.sla.lock"
expect "tools: a Ghidra .sla.lock file is ignored" 0 "0 FAIL" tm
echo "lock" > "$TOOLS/gcc/x.sla.lock"
expect "tools: a .sla.lock outside ghidra is still flagged" 1 "gcc/x.sla.lock: added" tm
rm "$TOOLS/gcc/x.sla.lock"
echo "new" > "$TOOLS/ghidra/x.sla"
expect "tools: any other added file under ghidra is still flagged" 1 "ghidra/x.sla: added" tm
rm "$TOOLS/ghidra/x.sla" "$TOOLS/ghidra/x.sla.lock"
mv "$TOOLS/mkpsxiso" "$T/held_dir"
expect "tools: --generate with a tool folder missing is exit 2" 2 "tool directory missing" tm --generate --tools "$TOOLS"
mv "$T/held_dir" "$TOOLS/mkpsxiso"
# A tools folder under the home directory is recorded as ~/..., and verify expands it again.
HT="$T/home"
mkdir -p "$HT"
cp -a "$TOOLS" "$HT/re1-tools"
TMH="$T/tool_manifest_home.sha256"
tmh() { env HOME="$HT" "${PY[@]}" "$HERE/check_tool_manifest.py" "$C" --manifest "$TMH" "$@"; }
expect "tools: --generate with the default tools folder under the home directory" 0 "wrote 9 entries" tmh --generate
expect "tools: the root line is recorded as ~/re1-tools, with no user name" 0 "" grep -qx '# root: ~/re1-tools' "$TMH"
expect "tools: verify expands the ~ root; unchanged tools pass" 0 "0 FAIL" tmh
echo "patched" >> "$HT/re1-tools/gcc/file.txt"
expect "tools: verify through the ~ root still flags a changed file" 1 "gcc/file.txt: changed" tmh

# --- crashes and setup errors must exit 2, never 0 or 1
for chk in check_incbin check_asm_in_c check_sony_and_assets check_tool_manifest check_protected check_weakening; do
    expect "crash: $chk on a folder that is not a repo exits 2" 2 "" "${PY[@]}" "$HERE/$chk.py" "$T/no_such_repo"
done
expect "crash: check_commit with a missing message file exits 2" 2 "CHECK CRASHED" \
    "${PY[@]}" "$HERE/check_commit.py" "$C" --msg "$T/no_such_message"

# ---------------------------------------------------------------- Part B: temporary repo with hooks
echo "== Part B: temporary repo copy, hooks installed there, real commits"
F="$T/repo"
mkdir -p "$F/tools/integrity" "$F/tools-setup" "$F/docs" "$F/checksums" "$F/game/extracted"
git -C "$F" init -q
git -C "$F" config user.name selftest
git -C "$F" config user.email selftest@example.invalid
cp "$HERE"/*.py "$HERE"/*.sh "$F/tools/integrity/"
cp "$REAL/tools-setup/integrity_no_game_bytes.py" "$REAL/tools-setup/test_integrity_no_game_bytes.sh" "$F/tools-setup/"
cp "$REAL/CLAUDE.md" "$REAL/LICENSE" "$F/"
cp "$REAL/docs/INTEGRITY.md" "$REAL/docs/TESTING.md" "$F/docs/"
echo "/game/" > "$F/.gitignore"
for i in 01 02 03 04 05 06 07 08 09 10 11 12 13; do head -c 4096 /dev/urandom > "$F/game/extracted/P$i.EXE"; done
(cd "$F" && sha1sum game/extracted/P*.EXE > checksums/original_programs.sha1)
# The copied checks name the words they search for, so the copy needs allow-list entries,
# exactly as the real repo will once these files are tracked.
cp "$HERE/allowlist.txt" "$F/tools/integrity/allowlist.txt"
printf 'check_incbin\ttools/integrity/*\tself-test fixture: the checks name what they search for\tapproved 2026-11-30 by owner\n' >> "$F/tools/integrity/allowlist.txt"
FI="$F/tools/integrity"
expect "setup: tool manifest generated in the copy" 0 "wrote 9 entries" "${PY[@]}" "$FI/check_tool_manifest.py" "$F" --generate --tools "$TOOLS"
expect "setup: protected manifest generated in the copy" 0 "wrote" "${PY[@]}" "$FI/check_protected.py" "$F" --generate
git -C "$F" add -A
git -C "$F" commit -q -m "base state (made before the hooks are installed)"
expect "setup: install_hook.sh installs both hooks in the copy" 0 "commit-msg" bash "$FI/install_hook.sh"
expect "setup: install_hook.sh run twice is harmless" 0 "pre-commit" bash "$FI/install_hook.sh"
echo "# someone else's hook" > "$T/other_hook"
cp "$F/.git/hooks/pre-commit" "$T/our_hook"
cp "$T/other_hook" "$F/.git/hooks/pre-commit"
expect "setup: install_hook.sh refuses to replace a foreign hook" 1 "not replaced" bash "$FI/install_hook.sh"
cp "$T/our_hook" "$F/.git/hooks/pre-commit"
expect "run_all: clean copy passes, 7 of 7 checks" 0 "INTEGRITY PASS: 7 of 7 checks ran, 0 failed" bash "$FI/run_all.sh"
expect "run_all: --pre-commit form passes, 6 of 6 checks" 0 "INTEGRITY PASS: 6 of 6 checks ran, 0 failed" bash "$FI/run_all.sh" --staged --pre-commit

restore() { git -C "$F" reset -q --hard HEAD; git -C "$F" clean -fdq; }
# commit_case LABEL accept|reject NEEDLE MESSAGE_PARAGRAPH... : commit what is staged in the copy.
commit_case() {
    local label=$1 want=$2 needle=$3 args=() m before after out rc
    shift 3
    for m in "$@"; do args+=(-m "$m"); done
    before=$(git -C "$F" rev-parse HEAD)
    out=$(git -C "$F" commit -q "${args[@]}" 2>&1)
    rc=$?
    after=$(git -C "$F" rev-parse HEAD)
    if [[ $want == accept && $rc -eq 0 && $before != "$after" ]]; then
        ok "$label"
    elif [[ $want == reject && $rc -ne 0 && $before == "$after" ]] && grep -qF -- "$needle" <<<"$out"; then
        ok "$label"
    else
        bad "$label (git exit $rc, wanted $want${needle:+, wanted text '$needle'})" "$out"
    fi
    restore
}
put() { mkdir -p "$(dirname "$F/$1")"; printf '%b' "$2" > "$F/$1"; git -C "$F" add -- "$1"; }
lines_c() { local i; mkdir -p "$(dirname "$F/$1")"; for ((i = 1; i <= $2; i++)); do echo "int v$i;"; done > "$F/$1"; git -C "$F" add -- "$1"; }
many_c() { local i; mkdir -p "$F/lib"; for ((i = 1; i <= $1; i++)); do echo "int w$i;" > "$F/lib/f$i.c"; done; git -C "$F" add lib; }
touch_protected() {
    echo "one more rule" >> "$F/CLAUDE.md"
    "${PY[@]}" "$FI/check_protected.py" "$F" --generate > /dev/null
    git -C "$F" add CLAUDE.md tools/integrity/protected_manifest.sha256
}

put notes.md 'plain notes\n'
commit_case "hook: small clean commit is accepted" accept "" "Add notes"
put asm/x.s '.incbin "orig.dat"\n'
commit_case "hook: commit with .incbin is refused" reject "FAIL  check_incbin: asm/x.s:1" "Add x"
put lib/a.c 'void f(void) { __asm__("nop"); }\n'
commit_case "hook: commit with inline asm in C is refused" reject "FAIL  check_asm_in_c: lib/a.c:1" "Add a"
put data/x.dat 'PS-X EXE header text\n'
commit_case "hook: commit with a PS-X EXE file is refused" reject "FAIL  check_sony_and_assets: data/x.dat" "Add x"
cp "$F/game/extracted/P03.EXE" "$F/sneaky.txt"
git -C "$F" add sneaky.txt
commit_case "hook: commit holding original program bytes is refused (check 1)" reject "GAME BYTES: sneaky.txt" "Add sneaky"

lines_c src/big.c 401
commit_case "hook: 401 changed lines in src/ is refused" reject "401 changed lines under src/" "Add big"
lines_c src/big.c 401
commit_case "hook: 401 lines with a Mechanical line is accepted" accept "" "Add big" "Mechanical: gen_tables.py --all"
lines_c src/ok.c 400
commit_case "hook: exactly 400 changed lines in src/ is accepted" accept "" "Add ok"
lines_c other/big.c 401
commit_case "hook: 401 lines outside src/ is accepted (limit covers source folders only)" accept "" "Add other"
many_c 11
commit_case "hook: 11 .c files is refused" reject "11 .c files touched" "Add many"
many_c 11
commit_case "hook: 11 .c files with a Mechanical line is accepted" accept "" "Add many" "Mechanical: split_files.sh"
many_c 10
sed -i 's/int/long/' "$F"/lib/f{1..10}.c
git -C "$F" add lib
commit_case "hook: 10 .c files is accepted" accept "" "Change ten"

touch_protected
commit_case "hook: protected file touched without approval is refused" reject "CLAUDE.md: protected path touched" "Edit rules"
touch_protected
commit_case "hook: 'Approved-by: ownership' is not an approval" reject "CLAUDE.md: protected path touched" "Edit rules" "Approved-by: ownership"
touch_protected
commit_case "hook: '# Approved-by: owner' (comment line) is not an approval" reject "CLAUDE.md: protected path touched" "Edit rules" "# Approved-by: owner"
echo "one more rule" >> "$F/CLAUDE.md"
git -C "$F" add CLAUDE.md
commit_case "hook: protected file changed but manifest not updated is refused even with approval" reject \
    "FAIL  check_protected: CLAUDE.md: protected file changed" "Edit rules" "Approved-by: owner"
touch_protected
lines_c src/small.c 3
commit_case "hook: source and protected files together are refused even with approval" reject \
    "touches both source" "Edit both" "Approved-by: owner"
touch_protected
commit_case "hook: protected file with 'Approved-by: owner' and updated manifest is accepted" accept "" "Edit rules" "Approved-by: owner"

put build.sh 'make all || true\n'
commit_case "hook: added '|| true' is refused" reject "FAIL  check_weakening: build.sh:1" "Add build"
put build.sh 'make all || true\n'
commit_case "hook: added '|| true' with 'Approved-by: owner' is accepted" accept "" "Add build" "Approved-by: owner"
expect "weakening: --range finds the '|| true' in the last commit" 1 "build.sh:1: '|| true' swallows an error" \
    "${PY[@]}" "$FI/check_weakening.py" "$F" --range "HEAD~1..HEAD"

# weak_case LABEL WANTED_EXIT NEEDLE PATH CONTENT : stage one file, run the weakening check directly.
weak_case() {
    put "$4" "$5"
    expect "$1" "$2" "$3" "${PY[@]}" "$FI/check_weakening.py" "$F"
    restore
}
weak_case "weakening: flags make recipe line starting with '-'" 1 "Makefile:2: make recipe line starts with '-'" Makefile 'clean:\n\t-rm -f out\n'
weak_case "weakening: flags added 'exit 0'" 1 "run.sh:2: forced success exit" run.sh 'make\nexit 0\n'
weak_case "weakening: flags added sys.exit(0)" 1 "run.py:1: forced success exit" run.py 'import sys; sys.exit(0)\n'
weak_case "weakening: flags continue-on-error" 1 "ci.yml:2: continue-on-error" ci.yml 'steps:\n  continue-on-error: true\n'
weak_case "weakening: flags SKIP_CHECK" 1 "skip marker" env.sh 'export SKIP_CHECK=1\n'
weak_case "weakening: flags SKIP_ASM" 1 "skip marker" cfg.mk 'SKIP_ASM := 1\n'
weak_case "weakening: flags --no-verify" 1 "skip marker" push.sh 'git commit --no-verify -m x\n'
weak_case "weakening: clean script and makefile lines pass" 0 "0 FAIL" ok.mk 'all:\n\t$(CC) -c a.c\n\texit 1\n'
weak_case "weakening: the same words in a .md document pass" 0 "0 FAIL" doc.md 'never write || true or exit 0\n'
printf 'check_incbin\tasm/*\twiden\tapproved 2026-11-30 by owner\n' >> "$FI/allowlist.txt"
git -C "$F" add tools/integrity/allowlist.txt
# Line number of the planted entry is computed, not hard-coded, so real approved entries above it
# do not break the test (fixed 2026-11-30 after the first three approved entries moved it).
AL_LINE=$(wc -l < "$FI/allowlist.txt")
expect "weakening: flags a new allow-list entry" 1 "allowlist.txt:$AL_LINE: allow-list entry added" "${PY[@]}" "$FI/check_weakening.py" "$F"
restore

# --- staged mode reads the index, not the working tree
put asm/y.s '.incbin "orig.dat"\n'
echo ".word 1" > "$F/asm/y.s"
expect "staged: --staged sees the bad staged content" 1 "asm/y.s:1" "${PY[@]}" "$FI/check_incbin.py" "$F" --staged
expect "staged: without --staged the clean working-tree content passes" 0 "0 FAIL" "${PY[@]}" "$FI/check_incbin.py" "$F"
restore

# --- check_protected directly
prot() { "${PY[@]}" "$FI/check_protected.py" "$F"; }
expect "protected: untouched copy passes, 13 originals checked" 0 "checked 13 original programs: 0 FAIL" prot
echo "extra" >> "$F/LICENSE"
expect "protected: flags a changed protected file" 1 "LICENSE: protected file changed" prot
restore
echo "x = 1" > "$FI/new_check.py"
expect "protected: flags a file added under tools/integrity" 1 "tools/integrity/new_check.py: protected file added" prot
restore
rm "$F/docs/TESTING.md"
expect "protected: flags a removed protected file" 1 "docs/TESTING.md: protected file removed" prot
restore
cp "$F/game/extracted/P05.EXE" "$T/P05.keep"
echo "patched" >> "$F/game/extracted/P05.EXE"
expect "protected: flags an original that no longer matches its SHA-1" 1 "does not match its pinned SHA-1: game/extracted/P05.EXE" prot
cp "$T/P05.keep" "$F/game/extracted/P05.EXE"
mv "$F/game/extracted/P07.EXE" "$T/P07.keep"
expect "protected: flags a missing original" 1 "original program missing on disk: game/extracted/P07.EXE" prot
mv "$T/P07.keep" "$F/game/extracted/P07.EXE"
sed -i '13d' "$F/checksums/original_programs.sha1"
expect "protected: flags a checksum list with 12 entries" 1 "lists 12 original programs, expected 13" prot
restore
expect "protected: restored copy passes again" 0 "0 FAIL" prot

# --- run_all: failure, crash and count handling
echo "patched" >> "$TOOLS/gcc/file.txt"
expect "run_all: a changed tool makes the run FAIL" 1 "FAIL  8 tool manifest (exit 1)" bash "$FI/run_all.sh"
echo "tool gcc" > "$TOOLS/gcc/file.txt"
echo "broken line" >> "$FI/allowlist.txt"
expect "run_all: a check that stops with exit 2 is reported as ERROR and fails the run" 1 "ERROR 2 binary inclusion (exit 2)" bash "$FI/run_all.sh"
restore
grep -v 'check_incbin.py' "$FI/run_all.sh" > "$FI/run_all_cut.sh"
expect "run_all: a removed check is caught by the pinned count" 1 "COUNT MISMATCH: 6 checks ran, 7 expected" bash "$FI/run_all_cut.sh"
restore
expect "run_all: unknown argument is exit 2" 2 "unknown argument" bash "$FI/run_all.sh" --skip
expect "run_all: restored copy passes again" 0 "INTEGRITY PASS: 7 of 7" bash "$FI/run_all.sh"

if [[ -e "$REAL/.git/hooks/pre-commit" || -e "$REAL/.git/hooks/commit-msg" ]]; then
    echo "NOTE  the real repo has hooks installed (not by this test, which never installs them there)"
else
    echo "NOTE  the real repo has no hooks installed (this test never installs them there)"
fi

# ---------------------------------------------------------------- Part C: the real repo
echo "== Part C: run_all.sh on the real repo ($REAL)"
bash "$HERE/run_all.sh"
real_rc=$?
if [[ $real_rc -eq 0 ]]; then ok "real repo: run_all.sh passes"; else bad "real repo: run_all.sh exit $real_rc (see its output above)" ""; fi

echo "SELF-TEST $([[ $fail -eq 0 ]] && echo PASSED || echo FAILED): $cases cases"
exit $fail
