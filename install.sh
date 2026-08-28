#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
bashrc=${1:-"$HOME/.bashrc"}
snippet="$repo_dir/bashrc.d/history-search.bash"
bin_dir="${HOME}/.local/bin"

mkdir -p "$bin_dir"
ln -sfn "$repo_dir/bin/hist-search" "$bin_dir/hist-search"

if [[ ! -f "$bashrc" ]]; then
  : > "$bashrc"
fi

printf -v source_line 'source %q' "$snippet"
if ! grep -Fqx "$source_line" "$bashrc"; then
  printf '\n# history search helpers\n%s\n' "$source_line" >> "$bashrc"
fi

printf 'installed hist-search in %s\n' "$bin_dir"
printf 'sourced %s from %s\n' "$snippet" "$bashrc"
