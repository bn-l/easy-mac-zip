# easy-mac-zip — justfile
#
# usage:
#   just             → run the full test suite (default)
#   just test        → run the full test suite
#   just test-one N  → run a single test file by its short name (e.g. N=zip_max)
#   just check       → sanity-check that emz is executable and prints help

default: test

# run the full test suite under ./tests/
test:
    @bash tests/run.sh

# run one test file by its short name, with verbose expect/ems output
test-one NAME:
    @EMS_TEST_VERBOSE=1 bash tests/test_{{NAME}}.sh

# run one test file with normal (quiet) output
test-one-quiet NAME:
    @bash tests/test_{{NAME}}.sh

# sanity-check that emz is present and runnable
check:
    @./emz help
