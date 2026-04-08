#!/usr/bin/env bash
# tests/test_help.sh — usage banners, help topics, unknown subcommands.
source "$(dirname "$0")/lib.sh"
setup "help / usage output"

it "emz with no args prints the banner and exits non-zero"
output=$("$EMZ" 2>&1 || true)
assert_contains "$output" "easy mac zip"
assert_contains "$output" "emz zip"
assert_cmd_fail "no-args exits non-zero" "$EMZ"

it "emz help prints the main banner"
output=$("$EMZ" help)
assert_contains "$output" "easy mac zip"
assert_contains "$output" "emz zip"
assert_contains "$output" "emz unzip"

it "emz help zip lists the zip modes"
output=$("$EMZ" help zip)
assert_contains "$output" "--max"
assert_contains "$output" "--enc"
assert_contains "$output" "--7zip"
assert_contains "$output" "OUTPUT"

it "emz help zip mentions the --7z / --7zz aliases"
output=$("$EMZ" help zip)
assert_contains "$output" "--7z"
assert_contains "$output" "--7zz"

it "emz help unzip mentions ARCHIVE and -o"
output=$("$EMZ" help unzip)
assert_contains "$output" "ARCHIVE"
assert_contains "$output" "-o"

it "--help shows the main banner"
output=$("$EMZ" --help)
assert_contains "$output" "easy mac zip"

it "zip --help shows zip usage"
output=$("$EMZ" zip --help)
assert_contains "$output" "--max"

it "unzip --help shows unzip usage"
output=$("$EMZ" unzip --help)
assert_contains "$output" "ARCHIVE"

it "unknown subcommand errors"
assert_cmd_fail "unknown sub fails" "$EMZ" not-a-real-subcommand

it "unknown subcommand mentions the program name"
err=$("$EMZ" nonsense 2>&1 1>/dev/null || true)
assert_contains "$err" "emz:"

test_summary
