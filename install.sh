#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/common.sh
source "$root/tools/common.sh"
with_vim=0
with_tmux=0
full=0
bin_dir="$HOME/.local/bin"
args=()
while (( $# )); do
    case "$1" in
        --full) full=1; with_vim=1; with_tmux=1 ;;
        --with-vim) with_vim=1 ;;
        --with-tmux) with_tmux=1 ;;
        --bin-dir|--offline)
            [[ -n ${2:-} && $2 != -* ]] || die "$1 需要一个目录"
            if [[ $1 == --bin-dir ]]; then bin_dir=$2; fi
            args+=("$1" "$2")
            shift ;;
        -h|--help)
            cat <<'EOF'
用法：bash install.sh [--full | --with-vim | --with-tmux] [--offline DIR] [--bin-dir DIR]

默认安装 Vim、tmux、Bash 和命令行工具到 ~/.local/bin。
  --full       同步 Vim、tmux 配置和插件，将安装目录加入 ~/.bashrc 和 ~/.profile
  --with-vim   同步 Vim 配置和插件
  --with-tmux  同步 tmux 配置，补齐缺失的插件
  --offline DIR  只读取本地压缩包和 SHA256SUMS
  --bin-dir DIR  指定工具和运行时目录
EOF
            exit 0 ;;
        *) die "未知参数：$1" ;;
    esac
    shift
done

bash "$root/tools/install.sh" "${args[@]}"
bin_dir=$(cd -- "$bin_dir" && pwd)
export PATH="$bin_dir:$PATH"
if (( with_vim )); then
    if [[ -f $HOME/.vimrc ]] && ! cmp -s "$root/vim/.vimrc" "$HOME/.vimrc"; then
        backup=$(mktemp "$HOME/.vimrc.bak.XXXXXX")
        cp -- "$HOME/.vimrc" "$backup"
        printf '已备份原 Vim 入口配置到 %s\n' "$backup"
    fi
    bash "$root/vim/vim-install.sh" --config-only
fi
if (( with_tmux )); then
    plugins="$HOME/.tmux/plugins"
    mkdir -p "$plugins"
    for name in tpm tmux-sensible tmux-resurrect tokyo-night-tmux; do
        if [[ ! -e $plugins/$name && ! -L $plugins/$name ]]; then
            cp -R -- "$bin_dir/$runtime_dir/plugins/$name" "$plugins/"
        fi
    done
    bash "$root/tmux/tmux-install.sh" --config-only
fi

if (( full )); then
    # A child process cannot update its parent's PATH. Use the same line for
    # interactive Bash and login shells, including when the directory has spaces.
    # shellcheck disable=SC2016
    printf -v line 'case ":$PATH:" in :%q:*) ;; *) export PATH=%q:"$PATH" ;; esac' "$bin_dir" "$bin_dir"
    for profile in "$HOME/.bashrc" "$HOME/.profile"; do
        if ! grep -Fqx -- "$line" "$profile" 2>/dev/null; then
            printf '\n# Dotfiles tools\n%s\n' "$line" >> "$profile"
        fi
    done
    printf "新登录的终端会使用这套工具。当前终端可执行\n  export PATH=%q:\"\$PATH\"\n" "$bin_dir"
fi
