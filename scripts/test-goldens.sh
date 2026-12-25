#!/usr/bin/env bash
# Run every golden (picture-comparison) test. macOS only: elsewhere the
# tests skip themselves, so CI's Linux jobs never compare a picture.
#
# A failure leaves the saved picture, the new one and their difference in
# the package's test/failures/. If the change is intended, run
# `flutter test --update-goldens` in that package and look at the result
# before committing it.
#
# Usage: scripts/test-goldens.sh
set -euo pipefail

if [[ "$(uname)" != "Darwin" ]]; then
  echo "error: goldens only compare on macOS" >&2
  exit 1
fi

cd "$(git rev-parse --show-toplevel)"

status=0
found=0
while IFS= read -r config; do
  pkg="${config%/test/flutter_test_config.dart}"
  files=()
  while IFS= read -r file; do
    files+=("${file#"$pkg"/}")
  done < <(git grep -lE 'matchesGoldenFile|testGolden\(' -- "$pkg/test/*_test.dart")
  [[ ${#files[@]} -eq 0 ]] && continue
  found=$((found + 1))
  echo "── $pkg"
  (cd "$pkg" && flutter pub get --no-example > /dev/null \
    && flutter test --no-pub --reporter expanded "${files[@]}") || status=1
done < <(git ls-files '*/test/flutter_test_config.dart')

if [[ $found -eq 0 ]]; then
  echo "error: found no golden tests" >&2
  exit 1
fi
exit $status
