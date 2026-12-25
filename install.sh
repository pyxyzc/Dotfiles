#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
with_vim=0
args=()
for option in "$@"; do
    case "$option" in
        --with-vim) with_vim=1 ;;
        -h|--help)
            echo 'bash install.sh 接受以下安装参数，还可加 --with-vim 同步用户 Vim 配置。'
            exec bash "$root/tools/install.sh" --help ;;
        *) args+=("$option") ;;
    esac
done

bash "$root/tools/install.sh" "${args[@]}"
if (( with_vim )); then
    bash "$root/vim/vim-install.sh" --config-only
fi
