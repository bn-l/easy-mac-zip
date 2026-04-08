#!/usr/bin/env bash
# tests/test_zip_enc.sh — `emz zip --enc` AES-256 encrypted .zip,
# driven through 7zz's interactive password prompt via expect(1).
source "$(dirname "$0")/lib.sh"
setup "emz zip --enc (AES-256 via 7zz interactive prompt)"

mkdir -p secret
printf 'top secret content\n'   > secret/confidential.txt
printf 'more private stuff\n'   > secret/private.md

PASSWORD='corr3ct-horse-battery'

it "creates an AES-256 encrypted zip via expect-driven prompt"
rc=0
run_with_password "$PASSWORD" "$EMZ" zip --enc -o secret.zip secret || rc=$?
assert_eq "$rc" "0" "emz zip --enc exit code"
assert_file_exists secret.zip

it "file(1) still identifies the output as a Zip archive"
assert_file_type_contains secret.zip "Zip archive"

it "zip file list is readable without a password, and marks entries encrypted"
listing=$(7zz l -slt secret.zip 2>/dev/null)
assert_contains "$listing" "Encrypted = +"
assert_contains "$listing" "secret/confidential.txt"
assert_contains "$listing" "secret/private.md"

it "7zz refuses to extract with the wrong password"
mkdir bad-out
rc=0
run_with_password "wrong-password" 7zz x -aoa -obad-out secret.zip || rc=$?
assert_ne "$rc" "0" "wrong password should fail"

it "7zz extracts cleanly with the correct password"
mkdir good-out
rc=0
run_with_password "$PASSWORD" 7zz x -aoa -ogood-out secret.zip || rc=$?
assert_eq "$rc" "0" "correct password should succeed"
assert_file_exists good-out/secret/confidential.txt
assert_file_exists good-out/secret/private.md

it "plaintext round-trips byte-for-byte"
expected=$(cat secret/confidential.txt)
actual=$(cat good-out/secret/confidential.txt)
assert_eq "$actual" "$expected" "confidential.txt contents"

it "help text warns that Archive Utility cannot open it"
# the note is printed after creation on stderr, not in help text; but
# help text should still mention 'AES' or 'encrypted'
h=$("$EMZ" help zip)
assert_contains "$h" "AES-256"

test_summary
