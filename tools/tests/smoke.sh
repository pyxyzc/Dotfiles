#!/usr/bin/env bash
# Exercise the real release via the same installer and helpers used by Vim.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
dist=${1:-$root/tools/dist}
work=$(mktemp -d)
cleanup() {
    if [[ -S $work/socket ]]; then "$bin/tmux" -S "$work/socket" kill-server 2>/dev/null || true; fi
    rm -rf -- "$work"
}
trap cleanup EXIT
export HOME="$work/home"
bin="$HOME/.local/bin"
if [[ -f $dist ]]; then
    sh "$dist"
else
    bash "$root/install.sh" --offline "$dist" --full
fi
export PATH="$bin:$PATH"
test -s "$HOME/.vimrc"
test -s "$HOME/.tmux.conf"
test -s "$HOME/.tmux-workspace.sh"
test -x "$HOME/.tmux/plugins/tpm/tpm"
test "$(command -v bash)" = "$bin/bash"
test "$(command -v vim)" = "$bin/vim"
test "$(command -v tmux)" = "$bin/tmux"
export TERM=xterm-256color
vim -Nu "$HOME/.vimrc" -i NONE -n -es \
    -c 'if !has("terminal") || !has("timers") || !has("job") || !has("channel") | cquit | endif' \
    -c 'if VimLiteSearchBackend("grep") !=# "fzf" | cquit | endif' \
    -c 'help usr_01.txt' -c 'qa!' </dev/null
unset TMUX
tmux -S "$work/socket" new-session -ds portable 'sleep 60'
test "$(tmux -S "$work/socket" show-options -gv prefix)" = C-a
tmux -S "$work/socket" list-keys -T prefix | grep 'resurrect' >/dev/null
tmux -S "$work/socket" list-keys -T root M-p | grep 'popup projects' >/dev/null
tmux -S "$work/socket" list-keys -T prefix / | grep 'popup history' >/dev/null
test "$(tmux -S "$work/socket" show-options -gv @dotfiles-autosave)" = on
tmux -S "$work/socket" show-options -gv status-left | grep 'hostname-widget' >/dev/null
tmux -S "$work/socket" kill-server
if [[ -f $dist ]] && command -v python3 >/dev/null; then
    python3 "$root/tools/tests/tmux_integration.py" "$work"
fi
mkdir "$work/project" "$work/session"
cd "$work/project"
printf 'hello\nmatch here\n' > 'search test.txt'
bash "$HOME/.vim/search.sh" files "$work/session" |
    fzf --read0 --print0 --filter='search test' > "$work/files"
printf 'search test.txt\t1\t1\t0\tsearch test.txt\0' | cmp - "$work/files"
bash "$HOME/.vim/search.sh" query "$work/session" match > "$work/results"
printf 'search test.txt\t2\t1\t6\tsearch test.txt:2:1:match here\0' | cmp - "$work/results"
printf '{"ok":true}\n' | jq -e .ok
bat --plain --paging=never 'search test.txt' | cmp - 'search test.txt'
echo 'Vim, tmux, plugins and offline search passed.'
