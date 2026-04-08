#!/usr/bin/env bash
# tests/test_arg_order.sh — flags and positional inputs may appear in
# any order, including flags after the input. only `-o` must be
# immediately followed by its value, and `--` ends option parsing.
source "$(dirname "$0")/lib.sh"
setup "free flag / input ordering"

mkdir -p somefolder/sub
printf 'one\n' > somefolder/a.txt
printf 'two\n' > somefolder/sub/b.txt
printf 'extra\n' > extra.txt

it "flag after input: emz zip somefolder/ --7zip"
emz_quiet zip somefolder/ --7zip
assert_file_exists somefolder.7z
assert_file_type_contains somefolder.7z "7-zip"

it "flag at end: emz zip somefolder/ --7zip --max -f"
emz_quiet zip somefolder/ --7zip --max -f
assert_file_exists somefolder.7z
assert_file_type_contains somefolder.7z "7-zip"

it "flags interleaved with input: --max FILE --7zip -f"
emz_quiet zip --max somefolder/ --7zip -f
assert_file_exists somefolder.7z

it "flag before, input in middle, flag after: -f somefolder/ --7zip"
emz_quiet zip -f somefolder/ --7zip
assert_file_exists somefolder.7z

it "long-form input then flag: emz zip --force somefolder --7zip"
emz_quiet zip --force somefolder --7zip
assert_file_exists somefolder.7z

it "-o value pair followed by input"
emz_quiet zip -o named.zip somefolder
assert_file_exists named.zip

it "input followed by -o value pair"
emz_quiet zip somefolder -o named2.zip
assert_file_exists named2.zip

it "-o value pair in the middle of inputs"
emz_quiet zip somefolder/a.txt -o multi.zip extra.txt
assert_file_exists multi.zip
listing=$(7zz l -ba multi.zip)
assert_contains "$listing" "a.txt"
assert_contains "$listing" "extra.txt"

it "-- stops option parsing: '-- --7zip' is treated as a filename, not a flag"
# there's no file named --7zip, so this must fail
assert_cmd_fail "-- + literal --7zip fails" "$EMZ" zip somefolder -- --7zip

it "-- stops option parsing even with -f present"
assert_cmd_fail "-- + literal --max-pretend fails" "$EMZ" zip -f -- --max-pretend

test_summary
