#!/usr/bin/env bash
# tests/test_input_perms.sh — emz pre-flights input accessibility and
# gives a clean error when a file or directory can't actually be read,
# instead of letting 7zz emit a buried "Scanning the drive: WARNING"
# and then produce a useless empty archive.
source "$(dirname "$0")/lib.sh"
setup "input permission / accessibility checks"

# POSIX perm checks are meaningless when running as root (root bypasses
# the r/w/x bits entirely), so skip gracefully in that unlikely case.
if [ "$(id -u)" = "0" ]; then
    printf '         %sskipping: running as root%s\n' "$DIM" "$RST"
    test_summary
fi

# ---------- fixtures ----------

printf 'top secret\n' > badfile
mkdir baddir
printf 'inside\n' > baddir/secret.txt

printf 'ok\n'   > goodfile
mkdir gooddir
printf 'also ok\n' > gooddir/file.txt

chmod 000 badfile
chmod 000 baddir
# gooddir / goodfile keep their default perms so we can contrast the
# behaviour on the happy path in the same test run.

# ---------- unreadable file ----------

it "unreadable file: emz dies before invoking 7zz"
err=$("$EMZ" zip badfile 2>&1 1>/dev/null || true)
assert_contains "$err" "cannot read file"
assert_contains "$err" "badfile"
# 7zz's scan banner must NOT leak through — emz should fail fast.
assert_not_contains "$err" "Scanning the drive"
assert_not_contains "$err" "7-Zip"

it "unreadable file: emz exits non-zero"
assert_cmd_fail "perm-denied file fails" "$EMZ" zip badfile

it "unreadable file: no output archive is left behind"
assert_file_missing badfile.zip

# ---------- unreadable directory ----------

it "unreadable directory: emz dies before invoking 7zz"
err=$("$EMZ" zip baddir 2>&1 1>/dev/null || true)
assert_contains "$err" "cannot read directory"
assert_contains "$err" "baddir"
assert_not_contains "$err" "Scanning the drive"
assert_not_contains "$err" "7-Zip"

it "unreadable directory: error mentions Full Disk Access (TCC hint)"
err=$("$EMZ" zip baddir 2>&1 1>/dev/null || true)
assert_contains "$err" "Full Disk Access"

it "unreadable directory: emz exits non-zero"
assert_cmd_fail "perm-denied dir fails" "$EMZ" zip baddir

it "unreadable directory: no output archive is left behind"
assert_file_missing baddir.zip

# ---------- happy path still works ----------

it "readable file still zips cleanly"
emz_quiet zip goodfile
assert_file_exists goodfile.zip

it "readable directory still zips cleanly"
emz_quiet zip gooddir
assert_file_exists gooddir.zip

# ---------- one-bad-one-good with -o also rejects the batch ----------

it "mixed inputs: a single unreadable input rejects the whole batch"
rc=0
"$EMZ" zip -o mixed.zip goodfile badfile >/dev/null 2>&1 || rc=$?
assert_ne "$rc" "0" "mixed batch must fail"
assert_file_missing mixed.zip

# ---------- nested unreadable file inside an otherwise-OK directory ----
# the top-level preflight only checks the input root; an unreadable file
# deeper in the tree slips through and reaches 7zz, which emits a "Scan
# WARNING" and exits non-zero. emz must scrub the partial archive so we
# don't violate the "no archive on bad input" contract.

it "nested unreadable file: emz exits non-zero"
mkdir -p nest/sub
printf 'topreadable\n' > nest/ok.txt
printf 'inner secret\n' > nest/sub/secret.txt
chmod 000 nest/sub/secret.txt
assert_cmd_fail "nested perm-denied fails" "$EMZ" zip nest

it "nested unreadable file: no partial archive is left behind"
assert_file_missing nest.zip

it "nested unreadable file: emz error mentions 7zz failure"
err=$("$EMZ" zip nest 2>&1 1>/dev/null || true)
assert_contains "$err" "7zz failed"

# restore for cleanup
chmod 600 nest/sub/secret.txt

# ---------- nested unreadable subdirectory inside an OK directory -----

it "nested unreadable subdir: emz exits non-zero"
mkdir -p nest2/sub
printf 'a\n' > nest2/ok.txt
printf 'b\n' > nest2/sub/inner.txt
chmod 000 nest2/sub
assert_cmd_fail "nested perm-denied subdir fails" "$EMZ" zip nest2

it "nested unreadable subdir: no partial archive is left behind"
assert_file_missing nest2.zip

# restore for cleanup
chmod 700 nest2/sub

# ---------- existing 'no such file' path still works ----------

it "nonexistent path still reports 'no such file or directory'"
err=$("$EMZ" zip /no/such/path/anywhere 2>&1 1>/dev/null || true)
assert_contains "$err" "no such file or directory"

# ---------- restore perms so the cleanup trap has an easy time ----------
# (trash handles chmod-000 fine when we own them, but this keeps the
# test dir easy to inspect if it's kept around.)
chmod 600 badfile
chmod 700 baddir

test_summary
