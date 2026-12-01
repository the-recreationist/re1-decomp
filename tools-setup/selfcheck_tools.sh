#!/usr/bin/env bash
# selfcheck_tools.sh - phase 0 step 5: run each tool's own help/version command and report.
# Read-only apart from nothing; every check prints PASS/FAIL with its exit code and first lines.
T="$HOME/re1-tools"
PY="$T/venv/bin/python"
fails=0
check() {  # name, then command...
    local name="$1"; shift
    local out rc
    out=$("$@" 2>&1); rc=$?
    if [[ $rc -eq 0 ]]; then echo "PASS  $name"; else echo "FAIL  $name (exit $rc)"; fails=$((fails+1)); fi
    printf '%s\n' "$out" | sed -n '1,2p' | sed 's/^/      /'
}
check "mipsel as"        mipsel-linux-gnu-as --version
check "mipsel ld"        mipsel-linux-gnu-ld --version
check "mipsel objdump"   mipsel-linux-gnu-objdump --version
check "mipsel cpp"       mipsel-linux-gnu-cpp --version
check "python venv"      "$PY" --version
check "git"              git --version
check "make"             make --version
check "java"             java -version
check "mkpsxiso"         "$T/mkpsxiso/mkpsxiso-2.30-Linux/bin/mkpsxiso" -h
check "dumpsxiso"        "$T/mkpsxiso/mkpsxiso-2.30-Linux/bin/dumpsxiso" -h
check "spimdisasm"       "$T/venv/bin/spimdisasm" --help
check "splat"            "$PY" -m splat --help
check "maspsx"           "$PY" "$T/src/maspsx/maspsx.py" --help
check "m2c"              "$PY" "$T/src/m2c/m2c.py" --help
check "asm-differ"       "$PY" "$T/src/asm-differ/diff.py" --help
check "decomp-permuter"  "$PY" "$T/src/decomp-permuter/permuter.py" -h
check "objdiff-cli"      "$T/bin/objdiff-cli-linux-x86_64" --version
for g in "$T"/gcc/*/; do
    n=$(basename "$g")
    if [[ -x "$g/cc1" ]]; then c="$g/cc1"; elif [[ -x "$g/$n" ]]; then c="$g/$n"; else echo "FAIL  $n (no executable cc1 found)"; fails=$((fails+1)); continue; fi
    # Old cc1 has no --version. Real test: compile a known one-line function and check the
    # expected MIPS instruction appears; -version prints the compiler's own version banner.
    out=$(echo 'int f(int a){return a+1;}' | "$c" -version -O2 -quiet 2>&1)
    ver=$(printf '%s\n' "$out" | grep -m1 -E '^GNU C' || true)
    if printf '%s\n' "$out" | grep -qE 'addu[[:space:]]+\$2,\$4,1'; then
        echo "PASS  cc1 $n (compiled test function)"
    else
        echo "FAIL  cc1 $n (test function did not compile as expected)"; fails=$((fails+1))
    fi
    echo "      $ver"
done
# analyzeHeadless with no arguments prints its usage and exits 1 by design; pass on the usage banner.
gout=$("$T/ghidra/ghidra_12.2_PUBLIC/support/analyzeHeadless" 2>&1)
if printf '%s\n' "$gout" | grep -q 'Headless Analyzer Usage'; then
    echo "PASS  ghidra analyzeHeadless (usage banner printed)"
else
    echo "FAIL  ghidra analyzeHeadless"; fails=$((fails+1)); printf '%s\n' "$gout" | sed -n '1,5p'
fi
echo "FAILURES: $fails"
