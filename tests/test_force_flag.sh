#!/usr/bin/env bash
# tests/test_force_flag.sh — -f / --force replaces existing outputs via trash.
source "$(dirname "$0")/lib.sh"
setup "-f / --force overwrite semantics"

if ! command -v trash >/dev/null 2>&1; then
    printf '         %sskipping: trash not installed%s\n' "$DIM" "$RST"
    test_summary
fi

mkdir proj
printf 'x\n' > proj/file

it "first zip succeeds"
emz_quiet zip proj
assert_file_exists proj.zip

it "second zip without -f errors out"
assert_cmd_fail "second zip without -f fails" "$EMZ" zip proj

it "error message mentions -f"
err=$("$EMZ" zip proj 2>&1 1>/dev/null || true)
assert_contains "$err" "-f"

it "-f replaces the existing file and succeeds"
emz_quiet zip -f proj
assert_file_exists proj.zip

it "-f leaves exactly one proj.zip under cwd"
count=$(find . -maxdepth 1 -name 'proj.zip' | wc -l | tr -d ' ')
assert_eq "$count" "1" "exactly one proj.zip"

it "--force is a long-form alias for -f"
emz_quiet zip --force proj
assert_file_exists proj.zip

it "-f also works with --max (still a .zip)"
# --max now stays in the .zip format, so it collides with the existing
# proj.zip created above — -f should replace it cleanly.
emz_quiet zip --max -f proj
assert_file_exists proj.zip

it "-f also works with --7zip"
emz_quiet zip --7zip proj
emz_quiet zip --7zip -f proj
assert_file_exists proj.7z

it "-f also works with --7zip --max"
emz_quiet zip --7zip --max -f proj
assert_file_exists proj.7z

test_summary
