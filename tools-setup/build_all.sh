#!/usr/bin/env bash
# build_all.sh - the full build check (docs/TESTING.md): round-trip every program that has a config
# and report PASS/FAIL per program. Programs without a config yet are listed as NOT YET BUILT,
# never as passing. Exit 0 only if every configured program matches.
set -uo pipefail
R="${RE1_REPO:-$HOME/re1-decomp}"   # RE1_REPO lets a fresh clone be built (clean build check)
fail=0; built=0
declare -A have
for cfg in "$R"/config/us_dc/*.yaml; do have["$(basename "$cfg" .yaml)"]=1; done
while read -r sha path; do
    base=$(basename "$path"); n=$(echo "${base%%.*}" | tr A-Z a-z)
    [[ "$base" == SLUS_* ]] && n="main"
    if [[ -z "${have[$n]:-}" ]]; then echo "NOT YET BUILT  $base (no config/us_dc/$n.yaml)"; continue; fi
    if bash "$R/tools-setup/roundtrip.sh" "$n" > "/tmp/rt_$n.log" 2>&1; then
        echo "MATCH          $base"; built=$((built+1))
    else
        echo "FAIL           $base (log /tmp/rt_$n.log)"; tail -5 "/tmp/rt_$n.log"; fail=1
    fi
done < "$R/checksums/original_programs.sha1"
total=$(grep -c . "$R/checksums/original_programs.sha1")
echo "FULL BUILD CHECK: $built of $total programs match; $([[ $fail -eq 0 ]] && echo 'no failures' || echo 'FAILURES')"
exit $fail
