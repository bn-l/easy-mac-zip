#!/usr/bin/env bash
# tests/test_unzip_formats.sh — `emz unzip` works on every format the
# local 7zz can extract: .zip, .7z, .tar.gz, .tar.bz2, .tar.xz, .tar.zst,
# .gz, .xz, .zst, and .rar.
#
# emz unzip is a thin shell over `7zz x`, which auto-detects the format
# from file magic — but the wrapper still owns the destination-name
# derivation (especially the .tar.* compound-extension handling), so
# we round-trip every common format here.
source "$(dirname "$0")/lib.sh"
setup "emz unzip across many formats"

# ---------- build a single source tree the fixtures all share ----------

mkdir -p src/sub
i=0
while [ $i -lt 200 ]; do
    printf 'line %d of payload data\n' "$i"
    i=$((i + 1))
done > src/data.txt
printf 'nested file\n' > src/sub/nested.txt

# ---------- build fixtures using the OS-native tooling per-format ------
# we deliberately use *external* tools (tar/gzip/bzip2/xz/zstd) here,
# not 7zz, so the test verifies real-world archives — not just
# 7zz-can-read-what-7zz-writes.

tar -czf  data.tar.gz   src
tar -cjf  data.tar.bz2  src
tar -cJf  data.tar.xz   src
tar --zstd -cf data.tar.zst src

# single-file streams (no tar wrapper)
gzip  -kc src/data.txt > data.txt.gz
xz    -kc src/data.txt > data.txt.xz
zstd  -kfqo data.txt.zst src/data.txt

# 7zz formats
7zz a -tzip data.zip src >/dev/null
7zz a -t7z  data.7z  src >/dev/null

# ---------- helper: extract and verify ----------

# verify_extracted FORMAT_LABEL ARCHIVE EXPECTED_PATH
# unzips ARCHIVE and asserts EXPECTED_PATH exists. paths are relative
# to the test cwd.
verify_extracted() {
    local label=$1 archive=$2 expected=$3
    it "$label: emz unzip $archive"
    emz_quiet unzip "$archive"
    assert_file_exists "$expected"
}

# ---------- archive-of-tree formats ----------

verify_extracted "zip"     data.zip      data/src/data.txt
verify_extracted "7z"      data.7z       data-1/src/data.txt
verify_extracted "tar.gz"  data.tar.gz   data-2/src/data.txt
verify_extracted "tar.bz2" data.tar.bz2  data-3/src/data.txt
verify_extracted "tar.xz"  data.tar.xz   data-4/src/data.txt
verify_extracted "tar.zst" data.tar.zst  data-5/src/data.txt

# ---------- single-file stream formats (gz/xz/zst with no tar) -------
# 7zz unwraps these to a single file named after the archive minus
# the compressor extension. our wrapper still creates a unique dir
# (data.txt, data.txt-1, ...) and drops the file inside it.

verify_extracted "gz"      data.txt.gz   data.txt/data.txt
verify_extracted "xz"      data.txt.xz   data.txt-1/data.txt
verify_extracted "zst"     data.txt.zst  data.txt-2/data.txt

it "extracted .tar.gz contents match the source byte-for-byte"
assert_trees_equal src data-2/src

it "extracted .7z contents match the source byte-for-byte"
assert_trees_equal src data-1/src

it "extracted single-file gzip stream is byte-identical to the source"
expected=$(cat src/data.txt)
actual=$(cat data.txt/data.txt)
assert_eq "$actual" "$expected" "data.txt contents (gz)"

# ---------- .rar (only if we can find one) ----------
# the rar format is proprietary and we have no creator on hand, so
# this case opportunistically uses homebrew's bundled test fixture
# when present. modern 7zz (>= 23.00, official Igor Pavlov build) has
# native RAR4/RAR5 support compiled in.

RAR_FIXTURE=/opt/homebrew/Library/Homebrew/test/support/fixtures/cask/container.rar
if [ -f "$RAR_FIXTURE" ]; then
    cp "$RAR_FIXTURE" sample.rar

    it "rar: file(1) confirms the fixture is a real RAR archive"
    assert_file_type_contains sample.rar "rar"

    it "rar: emz unzip extracts the rar fixture cleanly"
    emz_quiet unzip sample.rar
    # the homebrew fixture contains a single file named 'container'
    assert_file_exists sample/container
else
    printf '         %sskipping .rar case: no fixture at %s%s\n' \
        "$DIM" "$RAR_FIXTURE" "$RST"
fi

# ---------- -C / --here also works on every format ----------

it "--here works for a non-zip format too (.tar.xz)"
mkdir here-xz && cp data.tar.xz here-xz/
( cd here-xz && "$EMZ" unzip --here data.tar.xz >/dev/null 2>&1 )
assert_file_exists here-xz/src/data.txt

test_summary
