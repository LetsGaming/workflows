#!/usr/bin/env bash
# Polls the check runs of GITHUB_SHA and writes already-passed=true|false to GITHUB_OUTPUT.
set -euo pipefail

deadline=$((SECONDS + TIMEOUT_SECONDS))
grace=$((SECONDS + APPEAR_SECONDS))
result=false

while true; do
  runs=$(gh api "repos/$GITHUB_REPOSITORY/commits/$GITHUB_SHA/check-runs" \
    --jq "[.check_runs[] | select(.name == \"$CHECK_NAME\")]")
  count=$(jq 'length' <<<"$runs")

  if [[ $count -eq 0 ]]; then
    if [[ $SECONDS -ge $grace ]]; then
      echo "No \"$CHECK_NAME\" check run appeared for this commit. It counts as untested."
      break
    fi
  else
    pending=$(jq '[.[] | select(.status != "completed")] | length' <<<"$runs")
    if [[ $pending -eq 0 ]]; then
      # One failed run of that name is enough to test again.
      if jq -e 'all(.[]; .conclusion == "success")' <<<"$runs" >/dev/null; then result=true; fi
      break
    fi
  fi

  if [[ $SECONDS -ge $deadline ]]; then
    echo "::warning::Timed out waiting for CI on $GITHUB_SHA. It counts as untested."
    break
  fi
  sleep 15
done

echo "already-passed=$result" >> "$GITHUB_OUTPUT"
