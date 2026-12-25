#!/usr/bin/env bash
# Run `flutter test` across the monorepo's packages that have a test/ dir.
#
# By default, tests packages that changed relative to a base ref, PLUS every
# package that depends on a changed package through a path dependency
# (dependencies, dev_dependencies or dependency_overrides, transitively).
# A change to packages/shared/daily_metrics_domain re-tests everything built
# on it. Uncommitted/staged changes and untracked files count as changed, as
# in analyze.sh. A change to this script or to a workflow tests everything.
# Pass --all to test every package regardless of what changed.
#
# Usage:
#   scripts/test.sh                    # changed packages + dependents vs. `main`
#   scripts/test.sh --base origin/main
#   scripts/test.sh --all              # every package with a test/ dir
#   scripts/test.sh --all --coverage   # also merge lcov into coverage/lcov.info
#   scripts/test.sh --list             # print the selection and why; run nothing
#   scripts/test.sh --jobs 1           # one package at a time, output as it runs
#   scripts/test.sh --all --shard 2/4  # the second of four parts (CI)
#   scripts/test.sh --merge-coverage <dir>...
#
# --jobs N tests N packages at once. The default is a third of the cores,
# from 1 to 4. With more than one, each package's output is held and printed
# whole when it finishes, so packages finish out of order.
#
# --shard i/n keeps part i of the selection. Every package lands in exactly
# one part; parts are balanced by each package's number of test files, which
# tracks its time closely, so there's no list of timings to maintain.
#
# --merge-coverage joins the coverage/ dirs of finished shards into
# coverage/lcov.info and coverage/summary.md, and runs no tests.
#
# --coverage runs `flutter test --coverage`, merges every package's lcov into
# coverage/lcov.info (paths made repo-relative; generated *.g.dart and
# *.freezed.dart dropped) and writes a per-package table to
# coverage/summary.md.
#
# Exits non-zero if any package fails (pub get, a test, or a load error).
# Prints a per-package pass/skip/fail summary, with each skip's reason.
#
# Written against bash 3.2 (macOS's default /bin/bash) on purpose: no
# mapfile, no associative arrays.
set -euo pipefail

BASE_REF="main"
RUN_ALL=false
all_reason="--all"
COVERAGE=false
LIST_ONLY=false
SHARD_INDEX=1
SHARD_TOTAL=1
MERGE_ONLY=false
merge_dirs=()

cores="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 1)"
JOBS=$((cores / 3))
if [[ $JOBS -lt 1 ]]; then JOBS=1; fi
if [[ $JOBS -gt 4 ]]; then JOBS=4; fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --all) RUN_ALL=true; shift ;;
    --base) BASE_REF="$2"; shift 2 ;;
    --coverage) COVERAGE=true; shift ;;
    --list) LIST_ONLY=true; shift ;;
    --jobs)
      JOBS="${2:-}"
      if ! [[ "$JOBS" =~ ^[1-9][0-9]*$ ]]; then
        echo "error: --jobs takes a whole number from 1, got '$JOBS'" >&2; exit 1
      fi
      shift 2 ;;
    --shard)
      if ! [[ "${2:-}" =~ ^([1-9][0-9]*)/([1-9][0-9]*)$ ]] \
        || [[ ${BASH_REMATCH[1]} -gt ${BASH_REMATCH[2]} ]]; then
        echo "error: --shard takes i/n with 1 <= i <= n, got '${2:-}'" >&2; exit 1
      fi
      SHARD_INDEX="${BASH_REMATCH[1]}"
      SHARD_TOTAL="${BASH_REMATCH[2]}"
      shift 2 ;;
    --merge-coverage)
      MERGE_ONLY=true; shift
      merge_dirs=("$@")
      break ;;
    -h|--help)
      sed -n '2,/^set -euo/p' "$0" | sed '$d'
      exit 0
      ;;
    *) echo "Unknown argument: $1" >&2; exit 1 ;;
  esac
done

repo_root="$(cd "$(git rev-parse --show-toplevel)" && pwd -P)"
cd "$repo_root"

# Writes coverage/summary.md from coverage/lcov.info and coverage/packages.txt.
write_coverage_summary() {
  # Per-package line coverage from the merged lcov (LF = lines found,
  # LH = lines hit). Only files the tests loaded appear in lcov.
  # First file: the package list (BSD awk rejects newlines in -v values).
  awk '
    NR == FNR { list[++n] = $0; next }
    /^SF:/ {
      path = substr($0, 4); cur = ""
      for (i = 1; i <= n; i++) {
        p = list[i] "/"
        if (index(path, p) == 1 && length(p) > length(cur)) cur = list[i]
      }
    }
    /^LF:/ { lf[cur] += substr($0, 4) }
    /^LH:/ { lh[cur] += substr($0, 4) }
    END {
      print "| Package | Lines hit / total | Coverage |"
      print "|---|---:|---:|"
      for (i = 1; i <= n; i++) {
        p = list[i]
        if (lf[p] > 0) {
          printf "| `%s` | %d / %d | %.1f%% |\n", p, lh[p], lf[p], 100 * lh[p] / lf[p]
          tf += lf[p]; th += lh[p]
        } else {
          printf "| `%s` | 0 / 0 | n/a |\n", p
        }
      }
      if (tf > 0) printf "| **Total** | **%d / %d** | **%.1f%%** |\n", th, tf, 100 * th / tf
    }
  ' coverage/packages.txt coverage/lcov.info > coverage/summary.md
}

if $MERGE_ONLY; then
  if [[ ${#merge_dirs[@]} -eq 0 ]]; then
    echo "error: --merge-coverage needs at least one dir" >&2
    exit 1
  fi
  rm -rf coverage
  mkdir -p coverage
  : > coverage/lcov.info
  : > coverage/packages.txt
  for dir in "${merge_dirs[@]}"; do
    # A shard with nothing to test leaves no files.
    if [[ -f "$dir/lcov.info" ]]; then cat "$dir/lcov.info" >> coverage/lcov.info; fi
    if [[ -f "$dir/packages.txt" ]]; then cat "$dir/packages.txt" >> coverage/packages.txt; fi
  done
  sort -u -o coverage/packages.txt coverage/packages.txt
  if [[ ! -s coverage/packages.txt ]]; then
    rm -rf coverage
    echo "No coverage to merge."
    exit 0
  fi
  write_coverage_summary
  cat coverage/summary.md
  exit 0
fi

all_packages=()
while IFS= read -r pkg; do
  all_packages+=("$pkg")
done < <(
  find . -name pubspec.yaml -not -path "*/.dart_tool/*" -not -path "*/build/*" -not -path "./.claude/*" \
    | xargs -n1 dirname | sed 's|^\./||' | sort
)

# Edges "<dependency>\t<dependent>", one per local path dependency. Any
# `path:` line in a pubspec counts (dependencies, dev_dependencies and
# dependency_overrides alike): a dev dependency can break a package's tests
# just as well. Paths are resolved to repo-relative package dirs.
edges=""
for pkg in "${all_packages[@]}"; do
  while IFS= read -r rel; do
    [[ -z "$rel" ]] && continue
    if [[ ! -f "$pkg/$rel/pubspec.yaml" ]]; then
      echo "error: $pkg/pubspec.yaml has path dependency '$rel' with no pubspec.yaml" >&2
      exit 1
    fi
    dep="$(cd "$pkg/$rel" && pwd -P)"
    dep="${dep#"$repo_root"/}"
    edges="$edges
$dep	$pkg"
  done < <(
    sed -n -E 's/^[[:space:]]+path:[[:space:]]*["'\'']?([^"'\''#[:space:]]+)["'\'']?[[:space:]]*(#.*)?$/\1/p' \
      "$pkg/pubspec.yaml"
  )
done

selected=()
why=""

if $RUN_ALL; then
  selected=("${all_packages[@]}")
else
  if ! git rev-parse --verify --quiet "$BASE_REF" >/dev/null; then
    if git rev-parse --verify --quiet "origin/$BASE_REF" >/dev/null; then
      BASE_REF="origin/$BASE_REF"
    else
      echo "error: base ref '$BASE_REF' not found (tried '$BASE_REF' and 'origin/$BASE_REF')" >&2
      echo "hint: pass --base <ref> or fetch it first" >&2
      exit 1
    fi
  fi

  merge_base="$(git merge-base HEAD "$BASE_REF")"

  changed_files="$(
    {
      git diff --name-only "$merge_base" HEAD
      git diff --name-only HEAD
      git ls-files --others --exclude-standard
    } | sort -u
  )"

  if [[ -z "$changed_files" ]]; then
    echo "No changes vs $BASE_REF; nothing to test."
    exit 0
  fi

  # The test harness itself changed: its selection logic can't be trusted
  # to pick its own scope, so test everything.
  # Here-strings, not `echo ... | grep -q`: under pipefail, grep -q exiting
  # on the first match can SIGPIPE the writer and fail the whole test.
  if grep -qE '^(scripts/test\.sh|\.github/workflows/)' <<< "$changed_files"; then
    echo "scripts/test.sh or a workflow changed; testing every package."
    RUN_ALL=true
    all_reason="test harness changed"
    selected=("${all_packages[@]}")
  else
    frontier=""
    # "<pkg>\t<reason>" lines: why each package was selected.
    why=""
    while IFS= read -r file; do
      [[ -z "$file" ]] && continue
      dir="$(dirname "$file")"
      while [[ "$dir" != "." && "$dir" != "/" ]]; do
        if [[ -f "$dir/pubspec.yaml" ]]; then
          frontier="$frontier
$dir"
          why="$why
$dir	changed"
          break
        fi
        dir="$(dirname "$dir")"
      done
    done <<< "$changed_files"

    # Transitive closure over reverse path-dependency edges.
    closure="$(printf '%s\n' "$frontier" | sed '/^$/d' | sort -u)"
    while [[ -n "$frontier" ]]; do
      next=""
      while IFS= read -r pkg; do
        [[ -z "$pkg" ]] && continue
        dependents="$(printf '%s\n' "$edges" | awk -F'\t' -v d="$pkg" '$1 == d { print $2 }')"
        while IFS= read -r dependent; do
          [[ -z "$dependent" ]] && continue
          if ! grep -qxF "$dependent" <<< "$closure"; then
            closure="$closure
$dependent"
            next="$next
$dependent"
            why="$why
$dependent	dependent of $pkg"
          fi
        done <<< "$dependents"
      done <<< "$frontier"
      frontier="$(printf '%s\n' "$next" | sed '/^$/d')"
    done

    while IFS= read -r pkg; do
      [[ -z "$pkg" ]] && continue
      selected+=("$pkg")
    done < <(printf '%s\n' "$closure" | sed '/^$/d' | sort -u)
  fi
fi

packages=()
for pkg in ${selected[@]+"${selected[@]}"}; do
  if [[ -d "$pkg/test" ]]; then
    packages+=("$pkg")
  fi
done

if [[ ${#packages[@]} -eq 0 ]]; then
  echo "No changed package (or dependent) has a test/ dir; nothing to test."
  exit 0
fi

if [[ $SHARD_TOTAL -gt 1 ]]; then
  # Heaviest first, each to the lightest part so far. The sort is by weight
  # then name, so every shard works out the same split.
  mine="$(
    for pkg in "${packages[@]}"; do
      files="$(find "$pkg/test" -name '*_test.dart' | wc -l)"
      printf '%s\t%s\n' "$((5 + 2 * files))" "$pkg"
    done | LC_ALL=C sort -t "$(printf '\t')" -k1,1nr -k2,2 \
      | awk -F'\t' -v n="$SHARD_TOTAL" -v me="$SHARD_INDEX" '
        {
          best = 1
          for (i = 2; i <= n; i++) if (load[i] + 0 < load[best] + 0) best = i
          load[best] += $1
          if (best == me) print $2
        }'
  )"
  packages=()
  while IFS= read -r pkg; do
    if [[ -n "$pkg" ]]; then packages+=("$pkg"); fi
  done <<< "$mine"
  echo "Shard $SHARD_INDEX of $SHARD_TOTAL"
  if [[ ${#packages[@]} -eq 0 ]]; then
    echo "Fewer packages than shards; nothing to test in this one."
    exit 0
  fi
fi

echo "Testing ${#packages[@]} package(s), $JOBS at a time (TZ=${TZ:-<unset>}):"
for pkg in "${packages[@]}"; do
  if $RUN_ALL; then
    reason="$all_reason"
  else
    reason="$(printf '%s\n' "$why" | awk -F'\t' -v p="$pkg" '$1 == p { print $2; exit }')"
  fi
  printf '  %-48s (%s)\n' "$pkg" "$reason"
done
if ! $RUN_ALL; then
  skipped_no_tests="$(for pkg in ${selected[@]+"${selected[@]}"}; do [[ -d "$pkg/test" ]] || echo "$pkg"; done)"
  if [[ -n "$skipped_no_tests" ]]; then
    echo "Selected but no test/ dir (dependents still followed):"
    printf '  %s\n' $skipped_no_tests
  fi
fi
echo

if $LIST_ONLY; then
  exit 0
fi

reports_dir="$(mktemp -d)"
pids=()
cleanup() {
  # Each background package is its own process group (set -m below), so this
  # stops its flutter processes too, e.g. after Ctrl-C.
  for pid in ${pids[@]+"${pids[@]}"}; do
    kill -TERM -- "-$pid" 2>/dev/null || true
  done
  rm -rf "$reports_dir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

if $COVERAGE; then
  rm -rf coverage
  mkdir -p coverage
  : > coverage/lcov.info
  printf '%s\n' "${packages[@]}" > coverage/packages.txt
fi

# Counts from a `--file-reporter json:` file. Hidden tests are the runner's
# own "loading <file>" entries; a load failure surfaces as an error on one.
count_results() {
  local report="$1"
  local pass=0 skip=0 fail=0
  if [[ -f "$report" ]]; then
    pass="$(grep '"type":"testDone"' "$report" | grep '"hidden":false' \
      | grep '"skipped":false' | grep -c '"result":"success"' || true)"
    skip="$(grep '"type":"testDone"' "$report" | grep -c '"skipped":true' || true)"
    fail="$(grep '"type":"testDone"' "$report" \
      | grep -cE '"result":"(failure|error)"' || true)"
  fi
  echo "$pass $skip $fail"
}

slug_of() { echo "$1" | tr '/' '_'; }

# Tests one package and writes "<verdict>\t<seconds>" to its .result file,
# last, so a package with no result file never finished.
run_package() {
  local pkg="$1" slug start pkg_status=0
  slug="$(slug_of "$pkg")"
  local args=(--no-pub --reporter expanded --file-reporter "json:$reports_dir/$slug.json")
  if [[ $JOBS -gt 1 ]]; then
    # Share the cores out. On its own, each `flutter test` would use most of
    # them, and several at once overload the machine.
    args+=(--concurrency "$(( cores / JOBS > 1 ? cores / JOBS : 1 ))")
  fi
  if $COVERAGE; then
    args+=(--coverage)
  fi

  echo "── $pkg ──────────────────────────────"
  # --no-example: rag_kit's example is a package of its own here, and two
  # `pub get`s in one dir at once could clash.
  if ! (cd "$pkg" && flutter pub get --no-example); then
    printf 'FAILED (pub get)\t0\n' > "$reports_dir/$slug.result"
    return 0
  fi

  start=$SECONDS
  (cd "$pkg" && flutter test "${args[@]}") || pkg_status=$?
  if [[ $pkg_status -eq 0 ]]; then
    printf 'ok\t%s\n' "$((SECONDS - start))" > "$reports_dir/$slug.result"
  else
    printf 'FAIL\t%s\n' "$((SECONDS - start))" > "$reports_dir/$slug.result"
  fi
}

if [[ $JOBS -eq 1 ]]; then
  for pkg in "${packages[@]}"; do
    run_package "$pkg"
    echo
  done
else
  # bash 3.2 has no `wait -n`, so poll. A package's log is printed once its
  # process has gone.
  set -m
  running=()
  next=0
  while [[ $next -lt ${#packages[@]} || ${#running[@]} -gt 0 ]]; do
    while [[ $next -lt ${#packages[@]} && ${#running[@]} -lt $JOBS ]]; do
      pkg="${packages[$next]}"
      run_package "$pkg" > "$reports_dir/$(slug_of "$pkg").log" 2>&1 < /dev/null &
      pids+=("$!")
      running+=("$! $pkg")
      next=$((next + 1))
    done
    sleep 0.2
    still=()
    for entry in "${running[@]}"; do
      if kill -0 "${entry%% *}" 2>/dev/null; then
        still+=("$entry")
      else
        cat "$reports_dir/$(slug_of "${entry#* }").log"
        echo
      fi
    done
    running=(${still[@]+"${still[@]}"})
  done
  set +m
  pids=()
fi

status=0
summary=""
skip_lines=""
total_pass=0
total_skip=0
total_fail=0
for pkg in "${packages[@]}"; do
  slug="$(slug_of "$pkg")"
  report="$reports_dir/$slug.json"
  verdict="FAILED (no result)"
  elapsed=0
  if [[ -f "$reports_dir/$slug.result" ]]; then
    IFS=$'\t' read -r verdict elapsed < "$reports_dir/$slug.result"
  fi
  if [[ "$verdict" != "ok" ]]; then
    status=1
  fi
  if [[ "$verdict" == FAILED* ]]; then
    summary="$summary
$(printf '%-48s %s' "$pkg" "$verdict")"
    continue
  fi

  read -r pass skip fail <<< "$(count_results "$report")"
  total_pass=$((total_pass + pass))
  total_skip=$((total_skip + skip))
  total_fail=$((total_fail + fail))

  summary="$summary
$(printf '%-48s %-4s %4s pass %3s skip %3s fail  %4ss' "$pkg" "$verdict" "$pass" "$skip" "$fail" "$elapsed")"

  # Skip reasons, from the json reporter's "Skip: <reason>" print events,
  # paired with the name of the test they belong to.
  if [[ -f "$report" ]] && [[ "$skip" -gt 0 ]]; then
    reasons="$(awk '
      /"type":"testStart"/ {
        id = $0; sub(/.*"test":\{"id":/, "", id); sub(/,.*/, "", id)
        name = $0; sub(/.*"name":"/, "", name); sub(/","suiteID".*/, "", name)
        names[id] = name
      }
      /"type":"print"/ && /"messageType":"skip"/ {
        id = $0; sub(/.*"testID":/, "", id); sub(/,.*/, "", id)
        msg = $0; sub(/.*"message":"/, "", msg); sub(/".*/, "", msg)
        print "    " names[id] " -- " msg
      }
    ' "$report")"
    skip_lines="$skip_lines
  $pkg:
$reasons"
  fi

  if $COVERAGE && [[ -f "$pkg/coverage/lcov.info" ]]; then
    # Repo-relative SF paths; drop generated files. A record runs from SF:
    # to end_of_record.
    awk -v prefix="$pkg/" -v abs="$repo_root/$pkg/" '
      /^SF:/ {
        path = substr($0, 4)
        if (index(path, abs) == 1) path = substr(path, length(abs) + 1)
        keep = (path !~ /\.(g|freezed)\.dart$/)
        if (keep) print "SF:" prefix path
        next
      }
      keep { print }
    ' "$pkg/coverage/lcov.info" >> coverage/lcov.info
  fi
done

echo "══ Summary ═══════════════════════════════════"
printf '%s\n' "$summary" | sed '/^$/d'
echo
echo "Total: $total_pass passed, $total_skip skipped, $total_fail failed across ${#packages[@]} package(s)"
if [[ -n "$skip_lines" ]]; then
  echo
  echo "Skipped tests:"
  printf '%s\n' "$skip_lines" | sed '/^$/d'
fi

if $COVERAGE; then
  write_coverage_summary
  echo
  echo "Coverage (generated *.g.dart / *.freezed.dart excluded):"
  cat coverage/summary.md
  echo
  echo "Merged lcov: coverage/lcov.info"
fi

exit $status
