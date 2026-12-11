#!/usr/bin/env bash
set -euo pipefail

root_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/hist-search-test.XXXXXX")
trap 'rm -rf "$tmp_dir"' EXIT
export HIST_SEARCH_DATA_DIR="$tmp_dir/data"
export HIST_SEARCH_CONFIG="$tmp_dir/config.json"

# shellcheck source=../lib/history_core.bash
source "$root_dir/lib/history_core.bash"

failures=0
run_case() {
  local name=$1
  shift
  if "$@"; then
    printf 'ok %s\n' "$name"
  else
    printf 'not ok %s\n' "$name"
    failures=$((failures + 1))
  fi
}

write_config() {
  printf '{"max_entries": %s}\n' "$1" > "$HIST_SEARCH_CONFIG"
}

test_add_and_search() {
  hs_add_entry 'tar -tf archive.tar'
  hs_add_entry 'git status'
  local out
  out=$(hs_search archive 10)
  [[ "$out" == *'tar -tf archive.tar'* ]]
}

test_dedupe_keeps_one() {
  hs_add_entry 'git status'
  local count
  count=$(grep -Fc '"command":"git status"' "$(hs_history_file)")
  [[ "$count" == '1' ]]
}

test_ignore_prefix() {
  local before after
  before=$(wc -l < "$(hs_history_file)")
  hs_add_entry 'hist-search search archive'
  after=$(wc -l < "$(hs_history_file)")
  [[ "$before" == "$after" ]]
}

test_recent_limit() {
  local out lines
  hs_add_entry 'echo one'
  hs_add_entry 'echo two'
  out=$(hs_recent 2)
  lines=$(printf '%s\n' "$out" | wc -l | tr -d ' ')
  [[ "$lines" == '2' ]]
}

test_trim_store() {
  write_config 2
  hs_add_entry 'echo three'
  hs_add_entry 'echo four'
  hs_add_entry 'echo five'
  hs_prune
  local lines
  lines=$(wc -l < "$(hs_history_file)")
  [[ "$lines" == '2' ]]
}

test_export_matches_store() {
  local exported stored
  exported=$(hs_export)
  stored=$(cat "$(hs_history_file)")
  [[ "$exported" == "$stored" ]]
}

test_configured_search_limit() {
  write_config 2
  hs_add_entry 'echo six'
  hs_add_entry 'echo seven'
  hs_add_entry 'echo eight'
  local out
  out=$(hs_search echo 1)
  [[ "$out" == *'echo eight'* ]]
}

run_case add_and_search test_add_and_search
run_case dedupe_keeps_one test_dedupe_keeps_one
run_case ignore_prefix test_ignore_prefix
run_case recent_limit test_recent_limit
run_case trim_store test_trim_store
run_case export_matches_store test_export_matches_store
run_case configured_search_limit test_configured_search_limit

if (( failures > 0 )); then
  printf '%s failing tests\n' "$failures"
  exit 1
fi
printf 'all tests passed\n'
