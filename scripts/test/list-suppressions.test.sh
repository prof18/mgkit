#!/usr/bin/env bash
# Tests for skills/execute-plan/scripts/list-suppressions.sh.
source "$(dirname "$0")/lib.sh"
LIST="$SCRIPTS_DIR/../skills/execute-plan/scripts/list-suppressions.sh"

# One root registered at top level: new_repo runs in $(...), where _tmp_dirs+= would be lost.
TMP_ROOT="$(mktemp -d)"
_tmp_dirs+=("$TMP_ROOT")

# new_repo -> prints the path of a fresh git repository with one empty base commit
new_repo() {
  local d; d="$(mktemp -d "$TMP_ROOT/t.XXXXXX")"
  git -C "$d" init -q
  git -C "$d" config user.name t
  git -C "$d" config user.email t
  git -C "$d" config commit.gpgsign false
  git -C "$d" commit -q --allow-empty -m base
  printf '%s\n' "$d"
}

# commit_all <message>: commits every change in the current directory, prints the new hash
commit_all() {
  git add -A
  git commit -q -m "$1"
  git rev-parse HEAD
}

assert_output() { [ "$OUT" = "$1" ] || fail "expected exactly '$1'; output: $OUT"; }

test_lists_only_the_suppression_line() {
  local d base; d="$(new_repo)"; cd "$d"
  base="$(git rev-parse HEAD)"
  mkdir src
  printf 'package a\nval x = 1\n@Suppress("MagicNumber")\n' > src/A.kt
  commit_all change >/dev/null
  run_capture "$BASH" "$LIST" "$base"
  assert_status 0
  assert_output 'src/A.kt:3: @Suppress("MagicNumber")'
}

test_prints_none_without_suppressions() {
  local d base; d="$(new_repo)"; cd "$d"
  base="$(git rev-parse HEAD)"
  printf 'val x = 1\n' > a.kt
  commit_all change >/dev/null
  run_capture "$BASH" "$LIST" "$base"
  assert_status 0
  assert_output 'none'
}

test_ignores_removed_and_unchanged_suppressions() {
  local d base; d="$(new_repo)"; cd "$d"
  printf '// swiftlint:disable force_cast\nlet a = 1\n' > a.swift
  printf 'x() //nolint:errcheck\n' > b.go
  base="$(commit_all base2)"
  printf 'let b = 2\n' >> a.swift
  rm b.go
  commit_all change >/dev/null
  run_capture "$BASH" "$LIST" "$base"
  assert_status 0
  assert_output 'none'
}

test_pure_rename_lists_nothing() {
  local d base; d="$(new_repo)"; cd "$d"
  printf 'one\ntwo\n@Suppress("X")\nfour\nfive\nsix\n' > a.kt
  base="$(commit_all base2)"
  git mv a.kt b.kt
  commit_all change >/dev/null
  git config diff.renames false
  run_capture "$BASH" "$LIST" "$base"
  assert_status 0
  assert_output 'none'
}

test_lists_each_supported_marker() {
  local d base; d="$(new_repo)"; cd "$d"
  base="$(git rev-parse HEAD)"
  printf '@file:Suppress("X")\n' > a.kt
  printf '// swiftlint:disable:next force_cast\n' > a.swift
  printf 'x() //nolint:errcheck\n' > a.go
  printf '/* eslint-disable no-console */\n' > a.js
  printf '// @ts-ignore\n' > a.ts
  printf '// ignore: avoid_print\n' > a.dart
  printf 'import os  # noqa\n' > a.py
  printf '# shellcheck %s\n' 'disable=SC2086' > a.sh
  printf '# shellcheck %s\n' 'shell=sh disable=SC2034' > b.sh
  printf '# shellcheck\t%s\n' 'disable=SC2046' > c.sh
  commit_all change >/dev/null
  run_capture "$BASH" "$LIST" "$base"
  assert_status 0
  assert_contains 'a.kt:1: @file:Suppress("X")'
  assert_contains 'a.swift:1: // swiftlint:disable:next force_cast'
  assert_contains 'a.go:1: x() //nolint:errcheck'
  assert_contains 'a.js:1: /* eslint-disable no-console */'
  assert_contains 'a.ts:1: // @ts-ignore'
  assert_contains 'a.dart:1: // ignore: avoid_print'
  assert_contains 'a.py:1: import os  # noqa'
  assert_contains 'a.sh:1: # shellcheck disable=SC2086'
  assert_contains 'b.sh:1: # shellcheck shell=sh disable=SC2034'
  assert_contains 'c.sh:1: # shellcheck'
}

test_summarises_baseline_files() {
  local d base; d="$(new_repo)"; cd "$d"
  base="$(git rev-parse HEAD)"
  mkdir 'my config'
  printf '<a>\n<ID>x</ID>\n</a>\n' > 'my config/detekt-baseline.xml'
  commit_all change >/dev/null
  git config diff.noprefix true
  run_capture "$BASH" "$LIST" "$base"
  assert_status 0
  assert_output 'my config/detekt-baseline.xml: 3 baseline lines added'
}

test_baseline_name_in_any_case() {
  local d base; d="$(new_repo)"; cd "$d"
  base="$(git rev-parse HEAD)"
  printf '[]\n' > Baseline.json
  commit_all change >/dev/null
  run_capture "$BASH" "$LIST" "$base"
  assert_status 0
  assert_output 'Baseline.json: 1 baseline lines added'
}

test_eslint_suppressions_file_counts_as_baseline() {
  local d base; d="$(new_repo)"; cd "$d"
  base="$(git rev-parse HEAD)"
  printf '{\n"a.js": {"no-console": {"count": 1}}\n}\n' > eslint-suppressions.json
  commit_all change >/dev/null
  run_capture "$BASH" "$LIST" "$base"
  assert_status 0
  assert_output 'eslint-suppressions.json: 3 baseline lines added'
}

test_added_line_that_looks_like_a_header() {
  local d base; d="$(new_repo)"; cd "$d"
  base="$(git rev-parse HEAD)"
  printf '++ b/other.kt\n// @ts-ignore\n' > a.txt
  commit_all change >/dev/null
  run_capture "$BASH" "$LIST" "$base"
  assert_status 0
  assert_output 'a.txt:2: // @ts-ignore'
}

test_honours_explicit_head() {
  local d base first; d="$(new_repo)"; cd "$d"
  base="$(git rev-parse HEAD)"
  printf '// @ts-ignore\n' > a.ts
  first="$(commit_all first)"
  printf '// eslint-disable-next-line\n' > b.ts
  commit_all second >/dev/null
  run_capture "$BASH" "$LIST" "$base" "$first"
  assert_status 0
  assert_output 'a.ts:1: // @ts-ignore'
}

test_compares_from_the_merge_base() {
  local d main_tip; d="$(new_repo)"; cd "$d"
  printf '// swiftlint:disable force_cast\n' > a.swift
  commit_all base2 >/dev/null
  git checkout -q -b topic
  printf 'let b = 2\n' > b.swift
  commit_all topic-change >/dev/null
  git checkout -q -
  rm a.swift
  main_tip="$(commit_all main-change)"
  run_capture "$BASH" "$LIST" "$main_tip" topic
  assert_status 0
  assert_output 'none'
}

test_usage_error() {
  local d; d="$(new_repo)"; cd "$d"
  run_capture "$BASH" "$LIST"
  assert_status 2
  assert_contains 'usage:'
}

test_unknown_base() {
  local d; d="$(new_repo)"; cd "$d"
  run_capture "$BASH" "$LIST" nosuchref
  assert_status 2
  assert_contains 'not a commit: nosuchref'
}

run_tests
