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

test_summary
