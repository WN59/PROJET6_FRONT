#!/usr/bin/env bash
#
# Runs the unit tests of a Gradle or npm project and collects the JUnit XML
# reports in test-results/. Keep this file identical in both repositories.
#
# Exit codes: 0 = tests passed, 1 = tests failed, 2 = tests could not run.

set -uo pipefail

RESULTS_DIR="test-results"

fail_setup() {
  echo "ERROR: $1" >&2
  exit 2
}

require_command() {
  command -v "$1" > /dev/null || fail_setup "'$1' is not installed or not in the PATH."
}

check_java() {
  # Same lookup order as gradlew: JAVA_HOME first, then the PATH.
  local java="${JAVA_HOME:+$JAVA_HOME/bin/}java"
  require_command "$java"

  local required current
  required=$(sed -n 's/^java\.runtime\.version=\([0-9]*\).*/\1/p' system.properties)
  current=$("$java" -version 2>&1 | sed -n 's/.*version "\([0-9]*\).*/\1/p')
  [[ "$current" == "$required" ]] \
    || fail_setup "JDK $required is required but JDK $current is used. Set JAVA_HOME to a JDK $required."
}

run_gradle_tests() {
  check_java
  ./gradlew --console=plain clean test
}

run_npm_tests() {
  require_command node
  require_command npm
  if [[ ! -d node_modules ]]; then
    echo "==> node_modules not found, installing dependencies"
    npm ci || fail_setup "npm ci failed."
  fi
  npm test
}

cd "$(dirname "${BASH_SOURCE[0]}")" || fail_setup "cannot enter the project directory."

if [[ -f gradlew ]]; then
  project_type="gradle"
  reports_dir="build/test-results/test"
elif [[ -f package.json ]]; then
  project_type="npm"
  reports_dir="reports"
else
  fail_setup "no gradlew or package.json found: unknown project type."
fi

echo "==> Project type: $project_type"
rm -rf "$RESULTS_DIR" "$reports_dir"

"run_${project_type}_tests"
test_status=$?

shopt -s nullglob
reports=("$reports_dir"/*.xml)
# No report means the tests never started: compilation error, missing browser...
[[ ${#reports[@]} -gt 0 ]] || fail_setup "no JUnit report was produced, see the output above."

mkdir -p "$RESULTS_DIR"
cp "${reports[@]}" "$RESULTS_DIR/" || fail_setup "cannot copy the reports to $RESULTS_DIR/."
echo "==> ${#reports[@]} JUnit report(s) copied to $RESULTS_DIR/"

if [[ $test_status -ne 0 ]]; then
  echo "==> Tests FAILED" >&2
  exit 1
fi
echo "==> Tests passed"
