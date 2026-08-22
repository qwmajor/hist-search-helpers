# shellcheck shell=bash
# Source this file from ~/.bashrc:
#   source ~/.bashrc.d/history-search.bash

if [[ $- == *i* ]]; then
  HISTTIMEFORMAT='%F %T '
  shopt -s histappend

  __hist_search_capture() {
    local last
    last=$(HISTTIMEFORMAT= history 1)
    if [[ $last =~ ^[[:space:]]*[0-9]+[[:space:]]+(.*)$ ]]; then
      hist-search add "${BASH_REMATCH[1]}"
    fi
  }

  PROMPT_COMMAND="__hist_search_capture${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
fi
