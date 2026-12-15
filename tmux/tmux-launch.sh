#!/usr/bin/env bash
# Called by tmux.cmd. Preserve pipes and exit codes for noninteractive use.
if [[ ! -t 0 || ! -t 1 ]]; then
    exec tmux.exe "$@"
fi

# A PTY avoids repeated characters when pasting into the Windows console.
# script interprets a shell command. Quote every argument and discard the log.
printf -v command '%q ' tmux.exe "$@"
exec "$HOME/.tmux/script.exe" -qe -c "$command" /dev/null
