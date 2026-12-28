#!/usr/bin/env bash
# Whether the changes since <base> can alter a golden picture. Prints
# `needed=true` or `needed=false` for the Goldens workflow, and why on stderr.
#
# Counts, in a package that has goldens: everything in it except generated
# files, logic (a Riverpod file that imports no widgets), native code, notes
# and tests that compare no picture. Outside them: golden_testing, the
# goldens' own scripts and workflow. When it can't tell, it says true.
#
# A change elsewhere that reaches a picture (a domain package's wording) isn't
# seen here; scripts/test.sh, run before every push, compares those too.
#
# Usage: scripts/goldens-needed.sh <base> [head]
set -euo pipefail

base="${1:?usage: goldens-needed.sh <base> [head]}"
head="${2:-HEAD}"
cd "$(git rev-parse --show-toplevel)"

yes() { echo "goldens needed: $1" >&2; echo "needed=true"; exit 0; }

git rev-parse -q --verify "$base^{commit}" > /dev/null || yes "no base to compare with"
from="$(git merge-base "$base" "$head")" || yes "no common commit with the base"
changed="$(git diff --name-only --no-renames "$from" "$head")"
packages="$(git ls-files '*/test/flutter_test_config.dart' | sed 's|/test/flutter_test_config.dart$||')"

# The file as it is now, or as it was if it's gone.
content() { git show "$head:$1" 2> /dev/null || git show "$from:$1"; }

while IFS= read -r file; do
  case "$file" in
    '') continue ;;
    scripts/test-goldens.sh | scripts/goldens-needed.sh | .github/workflows/goldens.yml | packages/shared/golden_testing/*)
      yes "$file" ;;
  esac
  while IFS= read -r pkg; do
    [[ "$file" == "$pkg"/* ]] || continue
    case "$file" in
      *.g.dart | *.freezed.dart | *.md | *.swift) ;;
      */test/*_test.dart)
        text="$(content "$file")"
        if grep -qE 'matchesGoldenFile|testGolden\(' <<< "$text"; then yes "$file"; fi ;;
      */lib/*.dart)
        text="$(content "$file")"
        if ! grep -qE '^@([Rr]iverpod)' <<< "$text" ||
          grep -qE 'package:(shadcn_flutter|ui_kit)/|package:flutter/(widgets|rendering|painting)|dart:ui' <<< "$text"; then
          yes "$file"
        fi ;;
      *) yes "$file" ;;
    esac
  done <<< "$packages"
done <<< "$changed"

echo "goldens not needed: no screen changed" >&2
echo "needed=false"
