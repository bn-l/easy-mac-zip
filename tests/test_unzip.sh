#!/usr/bin/env bash
# tests/test_unzip.sh — `emz unzip` on unencrypted archives.
source "$(dirname "$0")/lib.sh"
setup "emz unzip (plain archives, -o, --here, unique naming)"

mkdir -p tree/a/b
printf 'alpha\n' > tree/a/alpha.txt
printf 'bravo\n' > tree/a/b/bravo.txt

# pre-make a plain .zip and a .7z from the same source
emz_quiet zip tree
emz_quiet zip --7zip tree

it "unzips a plain .zip into a unique new dir"
# source 'tree' already exists → destination bumps to tree-1
emz_quiet unzip tree.zip
assert_file_exists tree-1/tree/a/alpha.txt
assert_trees_equal tree tree-1/tree

it "unzips a .7z (LZMA2) archive"
emz_quiet unzip tree.7z
assert_file_exists tree-2/tree/a/alpha.txt
assert_trees_equal tree tree-2/tree

it "unique-path suffix keeps growing when previous choices exist"
emz_quiet unzip tree.zip
assert_file_exists tree-3/tree/a/alpha.txt

it "-o DIR extracts into the given dir (created if missing)"
emz_quiet unzip -o chosen tree.zip
assert_file_exists chosen/tree/a/alpha.txt

it "--here extracts into the current directory (from a fresh subdir)"
mkdir here-test
cp tree.zip here-test/
( cd here-test && "$EMZ" unzip --here tree.zip >/dev/null 2>&1 )
assert_file_exists here-test/tree/a/alpha.txt

it "-C is an alias for --here"
mkdir c-test
cp tree.zip c-test/
( cd c-test && "$EMZ" unzip -C tree.zip >/dev/null 2>&1 )
assert_file_exists c-test/tree/a/alpha.txt

it "nonexistent archive errors out"
assert_cmd_fail "missing archive fails" "$EMZ" unzip does-not-exist.zip

it "zero archive args errors out"
assert_cmd_fail "no-arg unzip fails" "$EMZ" unzip

it "multiple archive args errors out"
assert_cmd_fail "two-arg unzip fails" "$EMZ" unzip tree.zip tree.7z

# ---------- -o into a non-empty dir is refused without -f ----------
# regression guard for the silent-overwrite bug: pointing -o at an
# existing populated directory used to merge new files on top of the
# existing tree, clobbering anything that collided.

it "-o into a non-empty dir is refused without -f"
mkdir -p populated
printf 'stale\n' > populated/alpha.txt
printf 'unrelated\n' > populated/keep.txt
assert_cmd_fail "non-empty -o without -f fails" \
    "$EMZ" unzip -o populated tree.zip

it "the refusal does not touch existing files"
actual=$(cat populated/alpha.txt)
assert_eq "$actual" "stale" "alpha.txt unchanged"
actual=$(cat populated/keep.txt)
assert_eq "$actual" "unrelated" "keep.txt unchanged"

it "the refusal mentions -f"
err=$("$EMZ" unzip -o populated tree.zip 2>&1 1>/dev/null || true)
assert_contains "$err" "-f"

it "-f replaces a non-empty -o directory in full"
emz_quiet unzip -f -o populated tree.zip
assert_file_exists populated/tree/a/alpha.txt
# the old non-collision file (keep.txt) should be GONE — -f means
# "replace the directory", not "merge on top".
assert_file_missing populated/keep.txt

it "-o into an empty existing dir is allowed without -f"
mkdir -p emptydest
emz_quiet unzip -o emptydest tree.zip
assert_file_exists emptydest/tree/a/alpha.txt

it "-o into a brand new dir is allowed without -f"
emz_quiet unzip -o newdest tree.zip
assert_file_exists newdest/tree/a/alpha.txt

it "--here merges into a non-empty cwd without complaint"
# -C/--here is the explicit "merge here" gesture and is not guarded.
mkdir merge-here
cp tree.zip merge-here/
printf 'cwd file\n' > merge-here/preexisting.txt
( cd merge-here && "$EMZ" unzip --here tree.zip >/dev/null 2>&1 )
assert_file_exists merge-here/tree/a/alpha.txt
assert_file_exists merge-here/preexisting.txt

test_summary
