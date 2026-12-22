#!/usr/bin/env bash
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
notes="$here/../actions/notes/notes.sh"
failed=0

expect() {
  local label=$1 want=$2 got
  shift 2
  got=$(bash "$notes" "$@" 2>/dev/null)
  if [[ $got != "$want" ]]; then
    printf 'FAIL %s\n  want: %q\n  got:  %q\n' "$label" "$want" "$got"
    failed=1
  fi
}

expect_fail() {
  local label=$1
  shift
  if bash "$notes" "$@" >/dev/null 2>&1; then
    echo "FAIL $label: expected a non-zero exit"
    failed=1
  fi
}

expect "bracket section without its link line" $'### Added\n\n- Thing.' 1.2.0 "$here/fixtures/brackets.md"
expect "last filled bracket section" "- Older entry." 1.1.0 "$here/fixtures/brackets.md"
expect "plain heading with a date, CRLF file" "- Ten." 1.10.0 "$here/fixtures/plain.md"
expect "plain heading alone, 1.1.0 is not 1.10.0" "- One." 1.1.0 "$here/fixtures/plain.md"
expect_fail "missing version" 9.9.9 "$here/fixtures/brackets.md"
expect_fail "empty section" 1.0.0 "$here/fixtures/brackets.md"
expect_fail "unreleased is not a version prefix match" 1.1 "$here/fixtures/plain.md"
expect_fail "missing file" 1.0.0 "$here/fixtures/none.md"

if [[ $failed -eq 0 ]]; then echo "notes tests passed"; fi
exit $failed
