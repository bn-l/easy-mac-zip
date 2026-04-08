#!/usr/bin/env bash
# tests/test_output_naming.sh — default output filename derivation.
source "$(dirname "$0")/lib.sh"
setup "derived output filenames"

it "directory input → <name>.zip"
mkdir mydir
printf 'x\n' > mydir/file
emz_quiet zip mydir
assert_file_exists mydir.zip

it "trailing slash on directory input is ignored → <name>.zip"
emz_quiet zip -f mydir/
assert_file_exists mydir.zip

it "single file input → <file.ext>.zip (keeps the extension)"
printf 'x\n' > note.md
emz_quiet zip note.md
assert_file_exists note.md.zip

it "--max directory → <name>.zip (still .zip, just ultra DEFLATE)"
emz_quiet zip --max -f mydir
assert_file_exists mydir.zip

it "--max single file → <file.ext>.zip"
emz_quiet zip --max -f note.md
assert_file_exists note.md.zip

it "--7zip directory → <name>.7z"
emz_quiet zip --7zip mydir
assert_file_exists mydir.7z

it "--7zip single file → <file.ext>.7z"
printf 'y\n' > memo.md
emz_quiet zip --7zip memo.md
assert_file_exists memo.md.7z

it "--7zip --max directory → <name>.7z (7zip format wins the extension)"
emz_quiet zip --7zip --max -f mydir
assert_file_exists mydir.7z

it "--7z alias also derives .7z"
emz_quiet zip --7z -f mydir
assert_file_exists mydir.7z

it "absolute path input → uses the basename for the archive name"
abs=$_TEST_DIR/faraway
mkdir "$abs"
printf 'z\n' > "$abs/blob"
emz_quiet zip "$abs"
assert_file_exists faraway.zip

it "explicit -o overrides the derivation"
emz_quiet zip -o totally-custom.zip mydir
assert_file_exists totally-custom.zip

it "explicit -o is respected for --max too (still a .zip)"
emz_quiet zip --max -o custom.zip mydir
assert_file_exists custom.zip

it "explicit -o is respected for --7zip too"
emz_quiet zip --7zip -o custom.7z mydir
assert_file_exists custom.7z

test_summary
