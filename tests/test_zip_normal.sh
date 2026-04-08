#!/usr/bin/env bash
# tests/test_zip_normal.sh — plain `emz zip` (standard DEFLATE .zip).
source "$(dirname "$0")/lib.sh"
setup "emz zip (default: standard .zip)"

# build a small, deterministic source tree
mkdir -p project/src
i=0
while [ $i -lt 200 ]; do printf 'hello world\n'; i=$((i + 1)); done > project/src/a.txt
i=0
while [ $i -lt 200 ]; do printf 'lorem ipsum\n';  i=$((i + 1)); done > project/src/b.txt
printf 'readme\n' > project/README.md

it "creates project.zip from a directory"
emz_quiet zip project
assert_file_exists project.zip

it "file(1) identifies it as a Zip archive"
assert_file_type_contains project.zip "Zip archive"

it "system unzip can read it"
mkdir verify
assert_cmd_ok "system unzip ok" unzip -q project.zip -d verify
assert_file_exists verify/project/src/a.txt
assert_file_exists verify/project/src/b.txt
assert_file_exists verify/project/README.md

it "system unzip output matches the source tree"
assert_trees_equal project verify/project

it "emz unzip round-trips the same tree"
mkdir roundtrip
cp project.zip roundtrip/
( cd roundtrip && "$EMZ" unzip project.zip >/dev/null 2>&1 )
assert_file_exists roundtrip/project/project/src/a.txt
assert_trees_equal project roundtrip/project/project

it "single-file input derives <file.ext>.zip"
printf 'just a file\n' > lone.txt
emz_quiet zip lone.txt
assert_file_exists lone.txt.zip

it "zipping a file via absolute path uses the basename"
printf 'x\n' > "$_TEST_DIR/alone.dat"
emz_quiet zip "$_TEST_DIR/alone.dat"
assert_file_exists alone.dat.zip

test_summary
