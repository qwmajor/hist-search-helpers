# hist-search-helpers

Bash helpers that keep a deduplicated, timestamped command history and search it without loading a full interactive shell.

```sh
source bashrc.d/history-search.bash
hist-search add "tar -tf archive.tar"
hist-search search archive
hist-search recent --limit 5
```

History is stored as JSON Lines under `${XDG_DATA_HOME:-$HOME/.local/share}/hist-search/history.jsonl`. Adding a command that already exists updates its position instead of creating a duplicate row.

Set `HIST_SEARCH_CONFIG` to point at a different config file. Run the checks with `bash tests/run-tests.sh`.
