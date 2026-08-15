# shellcheck shell=bash

hs_now() {
  date -u +'%Y-%m-%dT%H:%M:%SZ'
}

hs_data_dir() {
  if [[ -n "${HIST_SEARCH_DATA_DIR:-}" ]]; then
    printf '%s\n' "$HIST_SEARCH_DATA_DIR"
    return
  fi
  printf '%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}/hist-search"
}

hs_history_file() {
  printf '%s/history.jsonl\n' "$(hs_data_dir)"
}

hs_ensure_store() {
  local dir
  dir=$(hs_data_dir)
  mkdir -p "$dir"
  [[ -f "$dir/history.jsonl" ]] || : > "$dir/history.jsonl"
}

hs_normalize_command() {
  local cmd=$1
  cmd=${cmd#"${cmd%%[![:space:]]*}"}
  cmd=${cmd%"${cmd##*[![:space:]]}"}
  printf '%s' "$cmd"
}

hs_json_escape() {
  local text=$1
  text=${text//\\/\\\\}
  text=${text//\"/\\\"}
  text=${text//$'\t'/\\t}
  text=${text//$'\r'/\\r}
  printf '%s' "$text"
}

hs_is_ignored() {
  local cmd=$1
  case "$cmd" in
    hist-search\ *|history\ *|clear|exit|logout) return 0 ;;
    *) return 1 ;;
  esac
}

hs_config_file() {
  printf '%s\n' "${HIST_SEARCH_CONFIG:-$HOME/.config/hist-search/config.json}"
}

hs_max_entries() {
  local config value
  config=$(hs_config_file)
  value=''
  if [[ -f "$config" ]]; then
    value=$(sed -n 's/.*"max_entries"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' "$config" | head -n 1)
  fi
  printf '%s\n' "${value:-5000}"
}

hs_trim_store() {
  local file max tmp
  file=$(hs_history_file)
  max=$(hs_max_entries)
  [[ "$max" =~ ^[0-9]+$ ]] || max=5000
  (( max > 0 )) || max=5000
  tmp=$(mktemp "${TMPDIR:-/tmp}/hist-search.XXXXXX")
  tail -n "$max" "$file" > "$tmp"
  mv "$tmp" "$file"
}

hs_add_entry() {
  local raw=$1 cmd ts esc file tmp pattern
  cmd=$(hs_normalize_command "$raw")
  [[ -n "$cmd" ]] || return 1
  hs_is_ignored "$cmd" && return 0
  hs_ensure_store
  ts=$(hs_now)
  esc=$(hs_json_escape "$cmd")
  file=$(hs_history_file)
  pattern='"command":"'"$esc"'"'
  tmp=$(mktemp "${TMPDIR:-/tmp}/hist-search.XXXXXX")
  grep -F -v "$pattern" "$file" > "$tmp" || true
  mv "$tmp" "$file"
  printf '{"timestamp":"%s","command":"%s"}\n' "$ts" "$esc" >> "$file"
  hs_trim_store
}

hs_search() {
  local query=$1 limit=${2:-10} file
  [[ "$limit" =~ ^[0-9]+$ ]] || limit=10
  file=$(hs_history_file)
  [[ -f "$file" ]] || return 0
  awk -v q="$query" 'index(tolower($0), tolower(q)) > 0' "$file" | tail -n "$limit"
}

hs_recent() {
  local limit=${1:-10} file
  [[ "$limit" =~ ^[0-9]+$ ]] || limit=10
  file=$(hs_history_file)
  [[ -f "$file" ]] || return 0
  tail -n "$limit" "$file"
}

hs_export() {
  local file
  file=$(hs_history_file)
  [[ -f "$file" ]] || return 0
  cat "$file"
}

hs_prune() {
  hs_ensure_store
  hs_trim_store
}

hs_stats() {
  local file total
  file=$(hs_history_file)
  [[ -f "$file" ]] || { printf 'entries: 0\n'; return 0; }
  total=$(wc -l < "$file" | tr -d ' ')
  printf 'entries: %s\n' "$total"
  printf 'store: %s\n' "$file"
}
