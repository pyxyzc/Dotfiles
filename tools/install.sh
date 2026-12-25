#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'EOF'
用法：bash tools/install.sh [--offline DIR] [--bin-dir DIR]

默认从 GitHub Releases 下载固定版本的 Linux 工具包，安装到 ~/.local/bin。
  --offline DIR   只从此目录读取工具包和 SHA256SUMS，绝不联网
  --bin-dir DIR   指定安装目录，可使用共享目录
  -h, --help      显示帮助
EOF
}

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/common.sh
source "$here/common.sh"
bin_dir="$HOME/.local/bin"
offline=''
while (( $# )); do
    case "$1" in
        --bin-dir|--offline)
            [[ -n ${2:-} && $2 != -* ]] || die "$1 需要一个目录"
            if [[ $1 == --bin-dir ]]; then bin_dir=$2; else offline=$2; fi
            shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; die "未知参数：$1" ;;
    esac
done

# Check the specific installation directory, independent of the caller's PATH.
matches_version() {
    local program=$1 path=$2 output
    [[ -f $path && -x $path ]] || return 1
    output=$("$path" --version 2>/dev/null) || return 1
    output=${output%%$'\n'*}
    case "$program" in
        gawk) [[ $output == "GNU Awk $gawk" || $output == "GNU Awk $gawk,"* ]] ;;
        fzf) [[ $output == "$fzf" || $output == "$fzf "* ]] ;;
        lazygit) [[ $output == *"version=$lazygit,"* ]] ;;
        jq) [[ $output == "jq-$jq" ]] ;;
        rg) [[ $output == "ripgrep $rg" || $output == "ripgrep $rg "* ]] ;;
        *) [[ $output == "$program ${!program}" || $output == "$program ${!program} "* ]] ;;
    esac
}

mkdir -p -- "$bin_dir"
bin_dir=$(cd -- "$bin_dir" && pwd)
pending=()
for name in "${programs[@]}"; do
    path="$bin_dir/$name"
    [[ ! -d $path ]] || die "目标被目录占用：$path"
    if ! matches_version "$name" "$path"; then pending+=("$name"); fi
done

if (( ${#pending[@]} )); then
    stage=$(mktemp -d "$bin_dir/.tools.XXXXXX")
    trap 'rm -rf -- "$stage"' EXIT
    if [[ -n $offline ]]; then
        # Verify a private copy so a changing shared directory cannot swap it later.
        cp -- "$offline/$asset" "$stage/$asset"
        manifest="$offline/SHA256SUMS"
    else
        command -v curl >/dev/null || die '在线安装需要 curl，也可使用 --offline DIR'
        url="https://github.com/pyxyzc/Dotfiles/releases/download/$release"
        printf '下载 %s/%s …\n' "$release" "$asset"
        manifest="$stage/SHA256SUMS"
        download "$url/SHA256SUMS" "$manifest"
        download "$url/$asset" "$stage/$asset"
    fi
    verify "$stage/$asset" "$manifest"
    tar -xzf "$stage/$asset" -C "$stage" "${pending[@]/#/bin/}"

    # Check every new executable before replacing any existing command.
    for name in "${pending[@]}"; do
        path="$stage/bin/$name"
        [[ -f $path && ! -L $path ]] || die "工具包缺少普通文件：$name"
        chmod 755 "$path"
        matches_version "$name" "$path" || die "$name 版本不符或无法运行，请检查架构和目录执行权限"
    done
    backup=''
    for name in "${pending[@]}"; do
        path="$bin_dir/$name"
        if [[ -e $path || -L $path ]]; then
            if [[ -z $backup ]]; then
                backup=$(mktemp -d "$bin_dir/.tools-backup.XXXXXX")
                printf '原有工具备份到 %s\n' "$backup"
            fi
            cp -P -- "$path" "$backup/$name"
        fi
    done
    for name in "${pending[@]}"; do
        mv -fT -- "$stage/bin/$name" "$bin_dir/$name"
    done
    printf '已安装 %s 到 %s\n' "${pending[*]}" "$bin_dir"
else
    printf '%s 已安装，跳过下载。\n' "$release"
fi

case ":$PATH:" in
    ":$bin_dir:"*) ;;
    *) printf "当前终端优先使用这套工具可执行\n  export PATH=%q:\"\$PATH\"\n" "$bin_dir" ;;
esac
