#!/bin/bash

# Runs every test suite in this directory and fails if any of them fail.
#
# Each suite is self-contained (it sources ptc-cli.sh and stubs curl), so this
# just executes them in turn and tallies the results. A per-suite timeout keeps
# a future hang from blocking CI forever instead of failing loudly.

set -uo pipefail

readonly TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# GNU coreutils ships `timeout`; macOS does not by default. Use it when present,
# otherwise run the suite directly.
run_suite() {
    if command -v timeout >/dev/null 2>&1; then
        timeout 300 bash "$1"
    else
        bash "$1"
    fi
}

failed=0
declare -a failed_suites=()

for suite in "$TESTS_DIR"/test-*.sh; do
    name="$(basename "$suite")"
    echo "=============================================================="
    echo ">>> $name"
    echo "=============================================================="
    if run_suite "$suite"; then
        echo ">>> $name: OK"
    else
        rc=$?
        if [[ $rc -eq 124 ]]; then
            echo ">>> $name: TIMED OUT"
        else
            echo ">>> $name: FAILED (exit $rc)"
        fi
        failed=$((failed + 1))
        failed_suites+=("$name")
    fi
    echo
done

echo "=============================================================="
if [[ $failed -eq 0 ]]; then
    echo "All test suites passed."
    exit 0
else
    echo "$failed suite(s) failed: ${failed_suites[*]}"
    exit 1
fi
