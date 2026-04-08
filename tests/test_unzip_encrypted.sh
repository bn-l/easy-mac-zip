#!/usr/bin/env bash
# tests/test_unzip_encrypted.sh — `emz unzip` on an AES-256 encrypted zip,
# driven through the interactive password prompt via expect(1).
source "$(dirname "$0")/lib.sh"
setup "emz unzip on encrypted archives (interactive)"

mkdir -p secret_tree
printf 'pretend key material\n' > secret_tree/key.txt
printf 'another secret\n'        > secret_tree/other.txt

PASSWORD='hunter2-hunter2'

it "creates an encrypted zip (setup step)"
rc=0
run_with_password "$PASSWORD" "$EMZ" zip --enc -o enc.zip secret_tree || rc=$?
assert_eq "$rc" "0" "emz zip --enc exit code"
assert_file_exists enc.zip

it "emz unzip with the correct password extracts OK"
rc=0
run_with_password "$PASSWORD" "$EMZ" unzip enc.zip || rc=$?
assert_eq "$rc" "0" "emz unzip exit code"
assert_file_exists enc/secret_tree/key.txt
assert_file_exists enc/secret_tree/other.txt
assert_trees_equal secret_tree enc/secret_tree

it "emz unzip with the wrong password fails"
rc=0
run_with_password "not-the-password" "$EMZ" unzip -o bad-out enc.zip || rc=$?
assert_ne "$rc" "0" "wrong password should fail"

it "emz unzip -o into a fresh dir with the correct password"
rc=0
run_with_password "$PASSWORD" "$EMZ" unzip -o picked enc.zip || rc=$?
assert_eq "$rc" "0" "emz unzip -o exit code"
assert_file_exists picked/secret_tree/key.txt
assert_trees_equal secret_tree picked/secret_tree

test_summary
