#!/usr/bin/env bash
# tests/test_zip_max.sh — `emz zip --max` (ultra-DEFLATE .zip).
#
# --max alone stays in the .zip format: just turns the DEFLATE knobs up
# to their hard limits (mx=9, fb=258, pass=15). the output is still a
# perfectly standard .zip that macOS Archive Utility / `unzip` opens.
source "$(dirname "$0")/lib.sh"
setup "emz zip --max (ultra-DEFLATE .zip)"

mkdir -p proj/src
# highly-compressible content so --max genuinely beats the -mx=5 default
i=0
while [ $i -lt 4000 ]; do
    printf 'the quick brown fox jumps over the lazy dog %d\n' "$i"
    i=$((i + 1))
done > proj/src/big.txt

i=0
while [ $i -lt 800 ]; do
    printf 'same same same same same same same\n'
    i=$((i + 1))
done > proj/src/repeat.txt

printf 'just a readme\n' > proj/README.md

it "creates proj.zip from a directory"
emz_quiet zip --max proj
assert_file_exists proj.zip

it "file(1) identifies it as a Zip archive (still plain DEFLATE)"
assert_file_type_contains proj.zip "Zip archive"

it "system unzip can read the --max archive"
mkdir verify
assert_cmd_ok "system unzip ok" unzip -q proj.zip -d verify

it "extracted contents match the source tree"
assert_trees_equal proj verify/proj

it "--max archive is smaller than the plain -mx=5 zip on compressible input"
emz_quiet zip -o proj-plain.zip proj
plain=$(stat -f %z proj-plain.zip)
maxed=$(stat -f %z proj.zip)
printf '         %splain=%s bytes   max=%s bytes%s\n' "$DIM" "$plain" "$maxed" "$RST"
if [ "$maxed" -lt "$plain" ]; then
    pass "max is smaller than plain"
else
    fail "max should be smaller" "plain=$plain maxed=$maxed"
fi

it "only DEFLATE / Store methods appear inside the archive"
listing=$(7zz l -slt proj.zip 2>/dev/null)
assert_contains "$listing" "Method = Deflate"
assert_not_contains "$listing" "Method = LZMA"

it "emz unzip round-trips a --max archive"
emz_quiet unzip proj.zip
assert_file_exists proj-1/proj/src/big.txt
assert_trees_equal proj proj-1/proj

it "single-file input with --max derives <file.ext>.zip (still .zip)"
printf 'alone\n' > only.txt
emz_quiet zip --max only.txt
assert_file_exists only.txt.zip

test_summary
