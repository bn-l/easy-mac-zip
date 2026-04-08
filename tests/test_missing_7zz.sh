#!/usr/bin/env bash
# tests/test_missing_7zz.sh — emz behaviour when 7zz isn't on PATH,
# with and without a brew available.
#
# we simulate "7zz missing" by running emz under `env -i PATH=...`
# with a stripped PATH that excludes /opt/homebrew/bin. a tiny shim
# directory fakes brew for the "brew is present but refuses" tests.
source "$(dirname "$0")/lib.sh"
setup "missing 7zz handling (brew prompt)"

printf 'file content\n' > real.txt

# minimal PATH: no homebrew, just the BSD/coreutils from the OS.
# this guarantees neither 7zz nor brew are reachable.
MIN_PATH="/usr/bin:/bin:/usr/sbin:/sbin"

# ---------- case 1: no 7zz, no brew ----------

it "no 7zz + no brew → error mentions homebrew and exits non-zero"
err=$(env -i PATH="$MIN_PATH" HOME="$HOME" TMPDIR="${TMPDIR:-/tmp}" \
    LANG=C "$EMZ" zip real.txt 2>&1 || true)
assert_contains "$err" "7zz is not installed"
assert_contains "$err" "homebrew"

it "no 7zz + no brew → non-zero exit"
if env -i PATH="$MIN_PATH" HOME="$HOME" TMPDIR="${TMPDIR:-/tmp}" \
        LANG=C "$EMZ" zip real.txt >/dev/null 2>&1; then
    fail "no-brew path should have errored"
else
    pass "no-brew path exited non-zero"
fi

# ---------- case 2: mock brew in PATH, user answers 'n' ----------

# build a tiny shim dir with a mock brew
shim=$_TEST_DIR/shim
mkdir "$shim"
cat > "$shim/brew" <<'BREW_MOCK'
#!/bin/bash
# mock brew for emz tests: accept any args, pretend to succeed.
exit 0
BREW_MOCK
chmod +x "$shim/brew"

MOCK_PATH="$shim:$MIN_PATH"

it "no 7zz + mock brew + user answers 'n' → exits non-zero"
rc=0
answer_prompt "install it now" "n" \
    env -i "PATH=$MOCK_PATH" "HOME=$HOME" "TMPDIR=${TMPDIR:-/tmp}" \
    LANG=C "$EMZ" zip real.txt || rc=$?
assert_ne "$rc" "0" "declining must fail"

it "no 7zz + mock brew + user answers 'y' (no-op install) → exits non-zero"
# the mock brew exits 0 but never actually installs 7zz, so emz
# should re-check, fail to find 7zz, and die.
rc=0
answer_prompt "install it now" "y" \
    env -i "PATH=$MOCK_PATH" "HOME=$HOME" "TMPDIR=${TMPDIR:-/tmp}" \
    LANG=C "$EMZ" zip real.txt || rc=$?
assert_ne "$rc" "0" "no-op install path must fail"

# ---------- case 3: mock brew that actually creates a 7zz shim on install ----------
#
# to test the happy path end-to-end we make the mock brew "install" 7zz
# by planting a tiny 7zz stub into the shim dir when called with
# 'install sevenzip'. the stub just exits 0 so emz's own a-command
# will run but obviously fail at the first real 7zz operation — what
# we care about here is that find_sevenzip() returns cleanly and
# hands off to the rest of the script.

shim2=$_TEST_DIR/shim2
mkdir "$shim2"
cat > "$shim2/brew" <<BREW_INSTALLER
#!/bin/bash
if [ "\$1" = "install" ] && [ "\$2" = "sevenzip" ]; then
    cat > "$shim2/7zz" <<'STUB'
#!/bin/bash
# mock 7zz: prints a banner and exits 0 for any subcommand
printf '7-Zip (stub)\n'
exit 0
STUB
    chmod +x "$shim2/7zz"
    exit 0
fi
exit 0
BREW_INSTALLER
chmod +x "$shim2/brew"

MOCK2_PATH="$shim2:$MIN_PATH"

it "no 7zz + mock brew that installs a stub + user 'y' → find_sevenzip succeeds"
rc=0
answer_prompt "install it now" "y" \
    env -i "PATH=$MOCK2_PATH" "HOME=$HOME" "TMPDIR=${TMPDIR:-/tmp}" \
    LANG=C "$EMZ" zip real.txt || rc=$?
# stub 7zz exits 0, so the whole emz zip call should exit 0 too
assert_eq "$rc" "0" "install-then-run should succeed"

test_summary
