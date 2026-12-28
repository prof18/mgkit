#!/usr/bin/env bash
# Lists the lint suppression lines and baseline lines that a change adds.
# Usage: list-suppressions.sh <base> [head]   (head defaults to HEAD)
# Compares head with its merge base with <base>, in the repository of the current directory.
# Prints "<path>:<line>: <text>" per added marker line, "<path>: <n> baseline lines added"
# per baseline file, or "none". These are candidates: a marker in test data or in a pattern
# definition is not a suppression. Exit 0 after a scan, 2 on a usage or git error.
set -uo pipefail

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  echo "usage: list-suppressions.sh <base> [head]" >&2
  exit 2
fi

resolve() {
  git rev-parse --verify --quiet --end-of-options "$1^{commit}" || {
    echo "list-suppressions.sh: not a commit: $1" >&2
    exit 2
  }
}
base_hash="$(resolve "$1")" || exit 2
head_hash="$(resolve "${2:-HEAD}")" || exit 2

start="$(git merge-base "$base_hash" "$head_hash")" || {
  echo "list-suppressions.sh: no common ancestor" >&2
  exit 2
}

markers='Suppress(Warnings|Lint)?[(]'
markers="$markers|swiftlint:disable"
markers="$markers|//[ ]?nolint"
markers="$markers|eslint-disable"
markers="$markers|@ts-(ignore|expect-error|nocheck)"
markers="$markers|//[ ]?ignore(_for_file)?:"
markers="$markers|#[ ]?(noqa|type:[ ]?ignore)"
markers="$markers|shellcheck[[:space:]].*disable="
baselines='(^|/)([^/]*baseline[^/]*[.](xml|json|ya?ml|txt)|eslint-suppressions[.]json)$'

out="$(
  git -c core.quotePath=false diff --unified=0 --inter-hunk-context=0 --no-color \
    --no-ext-diff --no-textconv --ignore-submodules=all -M \
    --src-prefix=a/ --dst-prefix=b/ --diff-filter=AMRT "$start" "$head_hash" -- |
    awk -v markers="$markers" -v baselines="$baselines" '
      left == 0 && substr($0, 1, 6) == "+++ b/" {
        path = substr($0, 7); sub(/\t$/, "", path); next
      }
      left == 0 && substr($0, 1, 7) == "+++ \"b/" {
        path = substr($0, 8); sub(/"$/, "", path); next
      }
      left == 0 && substr($0, 1, 2) == "@@" {
        spec = $3; sub(/^[+]/, "", spec)
        n = split(spec, parts, ",")
        line = parts[1] + 0
        left = (n > 1) ? parts[2] + 0 : 1
        next
      }
      left > 0 && substr($0, 1, 1) == "+" {
        text = substr($0, 2)
        if (tolower(path) ~ baselines) {
          if (!(path in count)) order[++files] = path
          count[path]++
        } else if (text ~ markers) {
          sub(/^[ \t]+/, "", text)
          printf "%s:%d: %s\n", path, line, text
        }
        line++; left--; next
      }
      left > 0 && substr($0, 1, 1) == " " { line++; left--; next }
      END {
        for (i = 1; i <= files; i++) {
          printf "%s: %d baseline lines added\n", order[i], count[order[i]]
        }
      }
    '
)" || {
  echo "list-suppressions.sh: git diff failed" >&2
  exit 2
}

if [ -z "$out" ]; then
  echo none
else
  printf '%s\n' "$out"
fi
