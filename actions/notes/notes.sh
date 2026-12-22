#!/usr/bin/env bash
# Prints the body of one version section of a changelog.
#   notes.sh <version> [changelog-file]
# Accepts the headings "## [1.2.3]", "## 1.2.3" and both with text after the version.
# Exit 1 when the file or the section is missing, or when the section is empty.
set -euo pipefail

version=${1:?usage: notes.sh <version> [changelog-file]}
file=${2:-CHANGELOG.md}

if [[ ! -f $file ]]; then
  echo "notes.sh: $file not found" >&2
  exit 1
fi

awk -v v="$version" '
  { sub(/\r$/, "") }
  !found && (index($0, "## [" v "]") == 1 || $0 == "## " v || index($0, "## " v " ") == 1) { found = 1; next }
  found && /^## / { exit }
  found && /^\[[^]]+\]: / { next }
  found { lines[++n] = $0 }
  END {
    first = 1
    while (first <= n && lines[first] ~ /^[[:space:]]*$/) first++
    last = n
    while (last >= first && lines[last] ~ /^[[:space:]]*$/) last--
    if (last < first) exit 1
    for (i = first; i <= last; i++) print lines[i]
  }
' "$file"
