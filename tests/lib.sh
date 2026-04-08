#!/usr/bin/env bash
#
# tests/lib.sh — shared helpers for the emz test suite
#
# each test_*.sh file should do:
#
#   source "$(dirname "$0")/lib.sh"
#   TEST_NAME=short_name          # optional; inferred from filename otherwise
#   setup "one-line description of the file"
#   it "thing under test"
#   assert_...
#   ...
#   test_summary
#
# assertions are fatal: on the first failure, the script exits 1 and the
# runner marks the file as failed.

set -euo pipefail

# ---------- locate emz ----------
if [ -z "${EMZ:-}" ]; then
    EMZ=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/emz
fi
export EMZ

if [ ! -x "$EMZ" ]; then
    printf 'lib.sh: emz not executable at %s\n' "$EMZ" >&2
    exit 2
fi

# ---------- test name (defaults to basename of caller) ----------
if [ -z "${TEST_NAME:-}" ]; then
    _caller=${BASH_SOURCE[1]:-unknown}
    TEST_NAME=$(basename -- "$_caller" .sh)
    TEST_NAME=${TEST_NAME#test_}
fi

# ---------- colours ----------
if [ -t 1 ] || [ "${FORCE_COLOR:-0}" = 1 ]; then
    RED=$(printf '\033[31m'); GRN=$(printf '\033[32m')
    YLW=$(printf '\033[33m'); CYA=$(printf '\033[36m')
    DIM=$(printf '\033[2m');  BLD=$(printf '\033[1m')
    RST=$(printf '\033[0m')
else
    RED=""; GRN=""; YLW=""; CYA=""; DIM=""; BLD=""; RST=""
fi

# ---------- counters + current test description ----------
TEST_PASS=0
CURRENT_IT=""

it() {
    CURRENT_IT=$*
    printf '  %s·%s %s\n' "$DIM" "$RST" "$*"
}

pass() {
    TEST_PASS=$((TEST_PASS + 1))
    printf '    %sok%s   %s\n' "$GRN" "$RST" "${1:-$CURRENT_IT}"
}

# fatal: print the failure and exit 1 so the runner flags this file
fail() {
    printf '    %sFAIL%s %s\n' "$RED" "$RST" "${1:-assertion failed}" >&2
    if [ -n "${2:-}" ]; then
        # indent extra lines for readability
        printf '         %s%s%s\n' "$DIM" "$2" "$RST" >&2
    fi
    exit 1
}

# ---------- lifecycle ----------
_TEST_DIR=""

setup() {
    _TEST_DIR=$(mktemp -d -t "emz-test-${TEST_NAME}")
    cd "$_TEST_DIR"
    printf '%s[%s]%s %s\n' "$BLD" "$TEST_NAME" "$RST" "${1:-}"
}

_cleanup() {
    # best-effort; don't crash the exit path
    cd / 2>/dev/null || true
    if [ -n "$_TEST_DIR" ] && [ -d "$_TEST_DIR" ]; then
        if command -v trash >/dev/null 2>&1; then
            trash "$_TEST_DIR" >/dev/null 2>&1 || true
        fi
    fi
}
trap _cleanup EXIT

test_summary() {
    printf '%s[%s]%s %s%d passed%s\n' \
        "$BLD" "$TEST_NAME" "$RST" "$GRN" "$TEST_PASS" "$RST"
    exit 0
}

# ---------- assertions ----------

assert_eq() {
    local actual=$1 expected=$2 msg=${3:-$CURRENT_IT}
    if [ "$actual" = "$expected" ]; then
        pass "$msg"
    else
        fail "$msg" "expected='$expected'  actual='$actual'"
    fi
}

assert_ne() {
    local actual=$1 forbidden=$2 msg=${3:-$CURRENT_IT}
    if [ "$actual" != "$forbidden" ]; then
        pass "$msg"
    else
        fail "$msg" "value was the forbidden '$forbidden'"
    fi
}

assert_file_exists() {
    local p=$1 msg=${2:-"$1 exists"}
    if [ -e "$p" ]; then
        pass "$msg"
    else
        fail "$msg" "missing path: $p"
    fi
}

assert_file_missing() {
    local p=$1 msg=${2:-"$1 missing"}
    if [ ! -e "$p" ]; then
        pass "$msg"
    else
        fail "$msg" "unexpected path: $p"
    fi
}

# runs the command and asserts exit 0
assert_cmd_ok() {
    local msg=$1; shift
    if "$@" >/dev/null 2>&1; then
        pass "$msg"
    else
        fail "$msg" "command failed: $*"
    fi
}

# runs the command and asserts non-zero exit
assert_cmd_fail() {
    local msg=$1; shift
    if ! "$@" >/dev/null 2>&1; then
        pass "$msg"
    else
        fail "$msg" "command unexpectedly succeeded: $*"
    fi
}

assert_contains() {
    local haystack=$1 needle=$2 msg=${3:-$CURRENT_IT}
    case $haystack in
        *"$needle"*) pass "$msg" ;;
        *) fail "$msg" "substring not found: '$needle' in: ${haystack:0:200}" ;;
    esac
}

assert_not_contains() {
    local haystack=$1 needle=$2 msg=${3:-$CURRENT_IT}
    case $haystack in
        *"$needle"*) fail "$msg" "substring unexpectedly found: '$needle'" ;;
        *) pass "$msg" ;;
    esac
}

# recursive tree comparison via diff -r
assert_trees_equal() {
    local a=$1
    local b=$2
    local msg=${3:-"$a == $b"}
    if diff -r "$a" "$b" >/dev/null 2>&1; then
        pass "$msg"
    else
        local details
        details=$(diff -r "$a" "$b" 2>&1 | head -5 | tr '\n' '|')
        fail "$msg" "diff -r $a $b → $details"
    fi
}

# file(1) type description contains a substring (case-insensitive)
assert_file_type_contains() {
    local path=$1
    local needle=$2
    local msg=${3:-"$path is $needle"}
    if [ ! -e "$path" ]; then
        fail "$msg" "no such file: $path"
    fi
    local desc
    desc=$(file -b -- "$path" 2>&1 | tr '[:upper:]' '[:lower:]')
    local lneedle
    lneedle=$(printf '%s' "$needle" | tr '[:upper:]' '[:lower:]')
    case $desc in
        *"$lneedle"*) pass "$msg" ;;
        *) fail "$msg" "file(1) said: $desc" ;;
    esac
}

# ---------- emz helpers ----------

emz_quiet() {
    "$EMZ" "$@" >/dev/null 2>&1
}

# ---------- interactive (expect) helpers ----------
#
# run_with_password PASSWORD CMD ARG1 ARG2 ...
# drives CMD (passed as argv, no shell) through expect(1), sending
# PASSWORD in response to any "Enter password" / "Verify password"
# prompts. returns the child's exit code.
#
# passwords used in tests must not contain TCL metacharacters
# (" $ \ [ ]); stick to alphanumerics + - _ : . , for safety.
run_with_password() {
    local password=$1; shift
    local log=${EMS_TEST_VERBOSE:-0}

    # brace-quote each arg for TCL so spaces/slashes are literal
    local spawn_args=""
    local a
    for a in "$@"; do
        spawn_args="$spawn_args {$a}"
    done

    expect <<EXPECT_EOF
        log_user $log
        set timeout 60
        spawn $spawn_args
        expect {
            -re "(Enter|Verify) password" {
                send -- "$password\r"
                exp_continue
            }
            eof { }
            timeout {
                puts stderr "expect: timeout waiting for password prompt"
                exit 99
            }
        }
        catch wait result
        if {[lindex \$result 2] != 0} { exit 97 }
        exit [lindex \$result 3]
EXPECT_EOF
}

# answer_prompt REGEX ANSWER CMD ARG1 ARG2 ...
# like run_with_password but with a user-specified regex and answer.
# useful for driving the brew-install prompt in test_missing_7zz.
answer_prompt() {
    local regex=$1 answer=$2; shift 2
    local log=${EMS_TEST_VERBOSE:-0}

    local spawn_args=""
    local a
    for a in "$@"; do
        spawn_args="$spawn_args {$a}"
    done

    expect <<EXPECT_EOF
        log_user $log
        set timeout 30
        spawn $spawn_args
        expect {
            -re {$regex} {
                send -- "$answer\r"
                exp_continue
            }
            eof { }
            timeout {
                puts stderr "expect: timeout waiting for prompt"
                exit 99
            }
        }
        catch wait result
        if {[lindex \$result 2] != 0} { exit 97 }
        exit [lindex \$result 3]
EXPECT_EOF
}
