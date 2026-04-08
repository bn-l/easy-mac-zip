#!/usr/bin/env bash
# tests/test_zip_7zip.sh — `emz zip --7zip` and its aliases/combinations.
#
# --7zip switches the output format to .7z (LZMA2). it composes with
# --max (LZMA2 ultra + biggest-dict-RAM-allows) and --enc (AES-256
# including file-name encryption via -mhe=on).
source "$(dirname "$0")/lib.sh"
setup "emz zip --7zip (LZMA2 .7z format)"

mkdir -p proj/src
i=0
while [ $i -lt 1500 ]; do
    printf 'highly compressible line %d\n' "$i"
    i=$((i + 1))
done > proj/src/data.txt
printf 'readme\n' > proj/README.md

# ---------- basic --7zip behaviour ----------

it "--7zip creates a .7z file"
emz_quiet zip --7zip proj
assert_file_exists proj.7z

it "file(1) identifies the output as a 7-zip archive"
assert_file_type_contains proj.7z "7-zip"

it "--7z alias works (short form)"
emz_quiet zip --7z -f proj
assert_file_exists proj.7z
assert_file_type_contains proj.7z "7-zip"

it "--7zz alias works (matches the binary name)"
emz_quiet zip --7zz -f proj
assert_file_exists proj.7z
assert_file_type_contains proj.7z "7-zip"

it "--7zip archives use LZMA2"
listing=$(7zz l -slt proj.7z 2>/dev/null)
assert_contains "$listing" "Method = LZMA2"

it "--7zip round-trips cleanly via emz unzip"
emz_quiet unzip proj.7z
assert_file_exists proj-1/proj/src/data.txt
assert_trees_equal proj proj-1/proj

# ---------- --7zip --max ----------

it "--7zip --max creates a .7z and beats --7zip alone on compressible input"
mkdir -p squeeze
i=0
while [ $i -lt 3000 ]; do
    printf 'compressible line %d\n' "$i"
    i=$((i + 1))
done > squeeze/data.txt
emz_quiet zip --7zip         -o squeeze-plain.7z squeeze
emz_quiet zip --7zip --max   -o squeeze-max.7z   squeeze
plain=$(stat -f %z squeeze-plain.7z)
maxed=$(stat -f %z squeeze-max.7z)
printf '         %splain=%s bytes   max=%s bytes%s\n' "$DIM" "$plain" "$maxed" "$RST"
# ultra should be at least as small as plain on trivially compressible data
if [ "$maxed" -le "$plain" ]; then
    pass "--7zip --max ≤ --7zip"
else
    fail "--7zip --max should be ≤ --7zip" "plain=$plain maxed=$maxed"
fi

# ---------- --7zip --enc ----------

PASSWORD='seven-zip-secret-7z'

it "--7zip --enc creates an encrypted .7z via expect-driven prompt"
rc=0
run_with_password "$PASSWORD" "$EMZ" zip --7zip --enc -o secret.7z proj || rc=$?
assert_eq "$rc" "0" "emz zip --7zip --enc exit code"
assert_file_exists secret.7z
assert_file_type_contains secret.7z "7-zip"

it "-mhe=on hides file names: listing without a password needs -p"
# with -mhe=on, listing the archive without the password fails (the
# central directory is encrypted too). we just confirm the command
# errors out when no password is supplied.
if 7zz l secret.7z </dev/null >/dev/null 2>&1; then
    fail "listing should require a password with -mhe=on"
else
    pass "listing without password fails (filenames encrypted)"
fi

it "7zz refuses to extract with the wrong password"
mkdir bad-out
rc=0
run_with_password "definitely-wrong" 7zz x -aoa -obad-out secret.7z || rc=$?
assert_ne "$rc" "0" "wrong password should fail"

it "7zz extracts cleanly with the correct password"
mkdir good-out
rc=0
run_with_password "$PASSWORD" 7zz x -aoa -ogood-out secret.7z || rc=$?
assert_eq "$rc" "0" "correct password should succeed"
assert_file_exists good-out/proj/src/data.txt
assert_file_exists good-out/proj/README.md

it "plaintext round-trips byte-for-byte through encrypted .7z"
expected=$(cat proj/src/data.txt)
actual=$(cat good-out/proj/src/data.txt)
assert_eq "$actual" "$expected" "data.txt contents"

# ---------- --7zip single-file name derivation ----------

it "--7zip single-file input derives <file.ext>.7z"
printf 'alone\n' > only.txt
emz_quiet zip --7zip only.txt
assert_file_exists only.txt.7z

test_summary
