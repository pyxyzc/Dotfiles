#!/usr/bin/env bash
# Exercise the real release via the same installer and helpers used by Vim.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
dist=${1:-$root/tools/dist}
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export HOME="$work/home"
bin="$HOME/.local/bin"
bash "$root/install.sh" --offline "$dist" --with-vim
export PATH="$bin:$PATH"
test -s "$HOME/.vimrc"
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
echo 'Vim search and offline installation passed.'
