#!/usr/bin/env bash
#
# tests/run.sh — discover and run every test_*.sh in this directory,
# aggregate results, and exit 0 / 1 accordingly.
#
# invoked by `just test`.

set -uo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
if [ -z "${EMZ:-}" ]; then
    EMZ=$(cd "$SCRIPT_DIR/.." && pwd)/emz
fi
export EMZ

if [ ! -x "$EMZ" ]; then
    printf 'run: emz not executable at %s\n' "$EMZ" >&2
    exit 2
fi

# prerequisite tools
missing=()
for t in 7zz expect trash unzip file diff stat; do
    command -v "$t" >/dev/null 2>&1 || missing+=("$t")
done
if [ ${#missing[@]} -gt 0 ]; then
    printf 'run: missing test prerequisites: %s\n' "${missing[*]}" >&2
    printf '     install with: brew install %s\n' "${missing[*]}" >&2
    exit 2
fi

if [ -t 1 ] || [ "${FORCE_COLOR:-0}" = 1 ]; then
    CYA=$(printf '\033[36m'); RED=$(printf '\033[31m')
    GRN=$(printf '\033[32m'); BLD=$(printf '\033[1m')
    DIM=$(printf '\033[2m');  RST=$(printf '\033[0m')
else
    CYA=""; RED=""; GRN=""; BLD=""; DIM=""; RST=""
fi

cd "$SCRIPT_DIR"
shopt -s nullglob
test_files=( test_*.sh )
shopt -u nullglob

if [ ${#test_files[@]} -eq 0 ]; then
    printf 'run: no test files found in %s\n' "$SCRIPT_DIR" >&2
    exit 2
fi

total=${#test_files[@]}
passed=0
failed=0
failed_names=()

printf '%s==>%s running %d test file(s)\n' "$CYA" "$RST" "$total"
printf '%s    emz   :%s %s\n' "$DIM" "$RST" "$EMZ"
printf '%s    7zz   :%s %s\n' "$DIM" "$RST" "$(command -v 7zz)"
printf '%s    expect:%s %s\n' "$DIM" "$RST" "$(command -v expect)"
echo

i=0
for t in "${test_files[@]}"; do
    i=$((i + 1))
    printf '%s[%d/%d]%s %s%s%s\n' "$CYA" "$i" "$total" "$RST" "$BLD" "$t" "$RST"
    if bash "$t"; then
        passed=$((passed + 1))
    else
        failed=$((failed + 1))
        failed_names+=("$t")
    fi
    echo
done

printf '%s==>%s total: %s%d passed%s, %s%d failed%s  (%d file(s))\n' \
    "$CYA" "$RST" \
    "$GRN" "$passed" "$RST" \
    "$RED" "$failed" "$RST" \
    "$total"

if [ "$failed" -gt 0 ]; then
    printf '%sfailed files:%s\n' "$RED" "$RST"
    for f in "${failed_names[@]}"; do
        printf '  - %s\n' "$f"
    done
    exit 1
fi
