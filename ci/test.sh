#!/usr/bin/env bash

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

require_venv

PYTEST_REPORT="${PYTEST_REPORT:-reports/pytest-report.xml}"

# fast (default): skips tests marked slow. full: everything; the nightly run uses it.
TEST_SUITE="${TEST_SUITE:-fast}"
case "$TEST_SUITE" in
    fast) markers="not slow" ;;
    full) markers="" ;;     # an empty -m expression selects all tests
    *)
        log "Unknown TEST_SUITE '$TEST_SUITE': expected fast or full."
        exit 1
        ;;
esac

log "Running the $TEST_SUITE test suite"
"$VENV_BIN/pytest" -m "$markers" --junitxml="$PYTEST_REPORT" tests/
