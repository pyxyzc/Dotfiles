#!/bin/sh
# Both commands can be moved together with their private directory.
set -eu
bin=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
data="$bin/@RUNTIME@"
export TERMINFO="$data/terminfo"
case ":$PATH:" in
    *":$bin:"*) ;;
    *) export PATH="$bin:$PATH" ;;
esac
case "${0##*/}" in
    vim)
        export VIM="$data" VIMRUNTIME="$data/runtime"
        exec "$data/vim" "$@" ;;
    tmux)
        export DOTFILES_TMUX_OFFLINE=1
        if [ ! -x "${SHELL:-}" ]; then export SHELL="$bin/bash"; fi
        exec "$data/tmux" "$@" ;;
esac
