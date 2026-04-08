#!/usr/bin/env bash
# tests/test_errors.sh — exit codes and error message paths.
source "$(dirname "$0")/lib.sh"
setup "error paths"

printf 'content\n' > real.txt

it "zip with no inputs errors"
assert_cmd_fail "no inputs fails" "$EMZ" zip

it "zip with a nonexistent input errors"
assert_cmd_fail "missing file fails" "$EMZ" zip does-not-exist

it "zip --max with no inputs errors"
assert_cmd_fail "--max no input fails" "$EMZ" zip --max

it "zip --enc with no inputs errors"
assert_cmd_fail "--enc no input fails" "$EMZ" zip --enc

it "-o without a value errors"
assert_cmd_fail "-o bare fails" "$EMZ" zip -o

it "unknown long option errors"
assert_cmd_fail "--nope fails" "$EMZ" zip --nope real.txt

it "unknown short option errors"
assert_cmd_fail "-Z fails" "$EMZ" zip -Z real.txt

it "unzip with a nonexistent archive errors"
assert_cmd_fail "missing archive fails" "$EMZ" unzip nope.zip

it "unzip with no archive errors"
assert_cmd_fail "unzip no args fails" "$EMZ" unzip

it "unzip with multiple archives errors"
touch foo.zip bar.zip
assert_cmd_fail "unzip 2 args fails" "$EMZ" unzip foo.zip bar.zip

it "unzip -o without a value errors"
assert_cmd_fail "unzip -o bare fails" "$EMZ" unzip -o

it "error messages go to stderr (not stdout)"
out=$("$EMZ" zip 2>/dev/null || true)
err=$("$EMZ" zip 2>&1 1>/dev/null || true)
assert_eq "$out" "" "stdout is empty on error"
assert_contains "$err" "error"

it "error messages start with the program name 'emz:'"
err=$("$EMZ" zip does-not-exist 2>&1 1>/dev/null || true)
assert_contains "$err" "emz:"

it "double-dash stops option parsing"
# emz zip -- --max  should treat --max as a filename (which doesn't exist)
assert_cmd_fail "-- + nonexistent input fails" "$EMZ" zip -- --max-pretend

test_summary
