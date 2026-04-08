#!/usr/bin/env bash
# tests/test_multi_input.sh — multiple input files in a single zip call.
source "$(dirname "$0")/lib.sh"
setup "multiple input files"

printf 'alpha\n'   > a.txt
printf 'bravo\n'   > b.txt
printf 'charlie\n' > c.txt
mkdir extradir && printf 'd\n' > extradir/d.txt

it "multi-input without -o is rejected"
assert_cmd_fail "multi-input no -o fails" "$EMZ" zip a.txt b.txt

it "multi-input error message mentions -o"
err=$("$EMZ" zip a.txt b.txt 2>&1 1>/dev/null || true)
assert_contains "$err" "-o"

it "multi-input with -o creates the archive"
emz_quiet zip -o bundle.zip a.txt b.txt c.txt
assert_file_exists bundle.zip

it "all inputs land in the archive"
listing=$(7zz l -ba bundle.zip)
assert_contains "$listing" "a.txt"
assert_contains "$listing" "b.txt"
assert_contains "$listing" "c.txt"

it "unzip brings them all back"
emz_quiet unzip bundle.zip
assert_file_exists bundle/a.txt
assert_file_exists bundle/b.txt
assert_file_exists bundle/c.txt

it "--max supports multi-input with -o (still a .zip)"
emz_quiet zip --max -o maxed.zip a.txt b.txt c.txt extradir
assert_file_exists maxed.zip
assert_file_type_contains maxed.zip "Zip archive"

it "--7zip --max supports multi-input with -o"
emz_quiet zip --7zip --max -o bundle.7z a.txt b.txt c.txt extradir
assert_file_exists bundle.7z

it "multi-input .7z with a mix of files and dirs extracts cleanly"
emz_quiet unzip bundle.7z
assert_file_exists bundle-1/a.txt
assert_file_exists bundle-1/extradir/d.txt

test_summary
