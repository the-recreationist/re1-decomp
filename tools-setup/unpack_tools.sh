#!/usr/bin/env bash
# unpack_tools.sh - unpack the verified downloads in ~/re1-tools/downloads into ~/re1-tools.
# Usage: bash unpack_tools.sh list    -> only list archive contents (dry run)
#        bash unpack_tools.sh unpack  -> unpack (refuses to overwrite an existing target dir)
# Stops at the first error. Verifies SHA256SUMS before doing anything.
set -euo pipefail
MODE="${1:-}"
if [[ "$MODE" != "list" && "$MODE" != "unpack" ]]; then
    echo "usage: $0 list|unpack" >&2; exit 2
fi
DL="$HOME/re1-tools/downloads"
T="$HOME/re1-tools"
cd "$DL"
sha256sum --quiet -c SHA256SUMS
echo "checksums OK"

# target dir name -> archive
declare -a TARS=(
  "gcc/gcc-2.5.7-psx:gcc-2.5.7-psx.tar.gz"
  "gcc/gcc-2.6.0-psx:gcc-2.6.0-psx.tar.gz"
  "gcc/gcc-2.6.3-psx:gcc-2.6.3-psx.tar.gz"
  "gcc/gcc-2.7.2-psx:gcc-2.7.2-psx.tar.gz"
  "gcc/gcc-2.7.2-cdk:gcc-2.7.2-cdk.tar.gz"
  "gcc/gcc-2.8.0-psx:gcc-2.8.0-psx.tar.gz"
  "gcc/gcc-2.8.1-psx:gcc-2.8.1-psx.tar.gz"
  "gcc/gcc-2.91.66-psx:gcc-2.91.66-psx.tar.gz"
  "gcc/gcc-2.95.2-psx:gcc-2.95.2-psx.tar.gz"
  "gcc/cc1-psx-26:cc1-psx-26.tar.gz"
  "src/maspsx:maspsx-2ef6e9cd.tar.gz"
  "src/m2c:m2c-c632946b.tar.gz"
  "src/asm-differ:asm-differ-0dd09af8.tar.gz"
  "src/decomp-permuter:decomp-permuter-860b6d95.tar.gz"
)
declare -a ZIPS=(
  "mkpsxiso:mkpsxiso-2.30-Linux.zip"
  "ghidra:ghidra_12.2_PUBLIC_20261016.zip"
  "ghidra-ext:ghidra_12.2_PUBLIC_20261129_ghidra_psx_ldr.zip"
)

for e in "${TARS[@]}"; do
    dir="${e%%:*}"; arc="${e#*:}"
    listing=$(tar -tzf "$arc")
    n=$(printf '%s\n' "$listing" | wc -l)
    bad=$(printf '%s\n' "$listing" | grep -E '^/|(^|/)\.\.(/|$)' || true)
    if [[ -n "$bad" ]]; then echo "UNSAFE PATHS in $arc: $bad" >&2; exit 1; fi
    echo "== $arc -> $T/$dir ($n entries)"
    printf '%s\n' "$listing" | sed -n '1,5p'
    if [[ "$MODE" == "unpack" ]]; then
        if [[ -e "$T/$dir" ]]; then echo "REFUSING: $T/$dir already exists" >&2; exit 1; fi
        mkdir -p "$T/$dir"
        # GitHub source archives have one top folder (repo-commit/); strip it.
        if [[ "$dir" == src/* ]]; then
            tar -xzf "$arc" -C "$T/$dir" --strip-components=1
        else
            tar -xzf "$arc" -C "$T/$dir"
        fi
    fi
done

for e in "${ZIPS[@]}"; do
    dir="${e%%:*}"; arc="${e#*:}"
    bad=$(python3 -c 'import sys,zipfile; [print(n) for n in zipfile.ZipFile(sys.argv[1]).namelist() if n.startswith("/") or ".." in n.split("/")]' "$arc")
    if [[ -n "$bad" ]]; then echo "UNSAFE PATHS in $arc: $bad" >&2; exit 1; fi
    n=$(python3 -c 'import sys,zipfile; print(len(zipfile.ZipFile(sys.argv[1]).namelist()))' "$arc")
    echo "== $arc -> $T/$dir ($n entries)"
    python3 -c 'import sys,zipfile; [print(n) for n in zipfile.ZipFile(sys.argv[1]).namelist()[:5]]' "$arc"
    if [[ "$MODE" == "unpack" ]]; then
        if [[ -e "$T/$dir" ]]; then echo "REFUSING: $T/$dir already exists" >&2; exit 1; fi
        mkdir -p "$T/$dir"
        python3 -m zipfile -e "$arc" "$T/$dir"
    fi
done

if [[ "$MODE" == "unpack" ]]; then
    mkdir -p "$T/bin"
    for b in objdiff-cli-linux-x86_64 objdiff-linux-x86_64; do
        install -m 0755 "$DL/$b" "$T/bin/$b"
    done
    # python zipfile does not keep the executable bit; restore it on the tool binaries/launchers.
    chmod +x "$T"/mkpsxiso/mkpsxiso-2.30-Linux/bin/*
    find "$T/ghidra" -maxdepth 3 \( -name ghidraRun -o -name analyzeHeadless -o -name launch.sh -o -name pyghidraRun \) -exec chmod +x {} +
    echo "UNPACK DONE"
fi
