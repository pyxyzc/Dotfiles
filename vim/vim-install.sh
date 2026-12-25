#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
install_target="${HOME}"
config_only=0
staged=''
rollback=''
rollback_destination=''

# Required files are registered only here; preflight, occupancy checks and install share the list.
config_files=(
    ui.vim
    project.vim
    tasks.vim
    session.vim
    tools.vim
    dashboard.vim
    lsp.vim
    context.vim
    clipboard.vim
    tree.vim
    tree-async.vim
    tree-list.vim
    buffers.vim
    edit.vim
    markdown.vim
    markdown-structure.vim
    markdown-preview.vim
    pins.vim
    completion.vim
    matchparen.vim
    textobjects.vim
    terminal.vim
    git.vim
    search.vim
    search.sh
    search.awk
    search-preview.awk
)
color_files=(
    colors/tokyonight-night.vim
    colors/LICENSE.tokyonight
    colors/README.md
)
plugin_files=(
    vendor/vim-lsp/plugin/lsp.vim
    vendor/vim-lsp/autoload/lsp.vim
    vendor/vim-lsp/LICENSE
    vendor/vim-lsp/LICENSE-THIRD-PARTY
    vendor/vim-lsp/SOURCE.md
)
preview_files=(
    netrw-tools/autoload/netrw.vim
    markdown/preview.py
    markdown/preview.js
    markdown/preview.css
    markdown/index.html
    markdown/vendor/markdown-it.min.js
    markdown/vendor/highlight.min.js
    markdown/vendor/katex.min.js
    markdown/vendor/katex.min.css
    markdown/vendor/manifest.json
    markdown/vendor/LICENSE.highlight.js
    markdown/vendor/LICENSE.katex
    markdown/vendor/LICENSE.markdown-it
    markdown/vendor/SOURCE.md
    markdown/vendor/fonts/KaTeX_{AMS-Regular,Caligraphic-Bold,Caligraphic-Regular}.woff2
    markdown/vendor/fonts/KaTeX_{Fraktur-Bold,Fraktur-Regular,Main-Bold,Main-BoldItalic}.woff2
    markdown/vendor/fonts/KaTeX_{Main-Italic,Main-Regular,Math-BoldItalic,Math-Italic}.woff2
    markdown/vendor/fonts/KaTeX_{SansSerif-Bold,SansSerif-Italic,SansSerif-Regular}.woff2
    markdown/vendor/fonts/KaTeX_{Script-Regular,Size1-Regular,Size2-Regular,Size3-Regular}.woff2
    markdown/vendor/fonts/KaTeX_{Size4-Regular,Typewriter-Regular}.woff2
)

usage() {
    cat <<'EOF'
用法：vim-install.sh [--config-only] [--target-dir DIR]

默认：检查 Vim，缺失或功能不足时通过系统包管理器安装；复制配置、主题和固定版本 LSP 客户端。
  --config-only     仅复制配置、主题和 LSP 客户端，不检查依赖，不使用网络
  --target-dir DIR  配置目标用户目录，默认当前用户的 $HOME
  -h, --help        显示帮助

只为系统软件安装调用 sudo；请以目标用户身份运行整个脚本。
支持 apt-get、dnf、yum、apk、pacman、zypper，不下载任何 Vim 插件。
交互搜索需要 fd/fdfind、ripgrep、gawk 和 fzf 0.29.0+，缺少时使用简化搜索。
LSP 使用本目录保存的 vim-lsp。按需安装 Pyright、clangd、rust-analyzer、Marksman 或 Taplo。
EOF
}

die() { printf '错误：%s\n' "$*" >&2; exit 1; }

while (( $# )); do
    case "$1" in
        --config-only) config_only=1; shift ;;
        --target-dir)
            [[ $# -ge 2 && -n "$2" && "$2" != -* ]] || die '--target-dir 需要一个目录'
            install_target="$2"
            shift 2
            ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; die "未知参数：$1" ;;
    esac
done

[[ -f "$script_dir/.vimrc" ]] || die '缺少 .vimrc，请复制完整的 vim 目录'
for required in "${config_files[@]}" "${color_files[@]}" "${plugin_files[@]}" \
    "${preview_files[@]}"; do
    [[ -f "$script_dir/$required" ]] || die "缺少 $required，请复制完整的 vim 目录"
done
[[ ! -e "$install_target" || -d "$install_target" ]] || die "不是目录：$install_target"

vim_usable() {
    command -v vim >/dev/null 2>&1 || return 1
    vim -Nu NONE -i NONE -n -es \
        -c 'if v:version < 800 || !has("eval") || !has("syntax") || !has("folding") || !exists("*getbufinfo") | cquit | endif' \
        -c 'qa!' </dev/null >/dev/null 2>&1
}

if (( ! config_only )); then
    if vim_usable; then
        printf 'Vim 已可用，跳过系统软件安装。\n'
    else
        elevate=()
        if (( EUID != 0 )); then
            command -v sudo >/dev/null 2>&1 || die '安装 Vim 需要 root 或 sudo；也可使用 --config-only'
            elevate=(sudo)
        fi
        printf '安装 Vim（此步骤可能需要联网访问系统软件仓库）……\n'
        if command -v apt-get >/dev/null 2>&1; then
            "${elevate[@]}" apt-get update
            "${elevate[@]}" apt-get install -y vim
        elif command -v dnf >/dev/null 2>&1; then
            "${elevate[@]}" dnf install -y vim-enhanced
        elif command -v yum >/dev/null 2>&1; then
            "${elevate[@]}" yum install -y vim-enhanced
        elif command -v apk >/dev/null 2>&1; then
            "${elevate[@]}" apk add vim
        elif command -v pacman >/dev/null 2>&1; then
            "${elevate[@]}" pacman -S --needed --noconfirm vim
        elif command -v zypper >/dev/null 2>&1; then
            "${elevate[@]}" zypper --non-interactive install vim
        else
            die '未找到支持的包管理器；请自行安装 Vim 8/9，再运行此脚本'
        fi
        hash -r
        vim_usable || die '安装后 vim 仍不可用或功能不足，请检查 PATH 和 Vim 版本'
    fi
    missing_search=()
    command -v fd >/dev/null 2>&1 || command -v fdfind >/dev/null 2>&1 || missing_search+=(fd/fdfind)
    command -v rg >/dev/null 2>&1 || missing_search+=(ripgrep)
    command -v fzf >/dev/null 2>&1 || missing_search+=(fzf)
    command -v gawk >/dev/null 2>&1 || missing_search+=(gawk)
    if (( ${#missing_search[@]} )); then
        printf '交互搜索缺少 %s，将按可用工具使用简化搜索。\n' "${missing_search[*]}"
        if [[ -f "$script_dir/../tools/install.sh" ]]; then
            printf '可在仓库根目录运行 bash tools/install.sh，离线安装加 --offline DIR。\n'
        fi
        printf 'Debian/Ubuntu 示例：sudo apt install fd-find ripgrep fzf gawk\n'
    fi
    missing_lsp=()
    for server in pyright-langserver clangd rust-analyzer marksman taplo; do
        command -v "$server" >/dev/null 2>&1 || missing_lsp+=("$server")
    done
    if (( ${#missing_lsp[@]} )); then
        printf '未检测到可选语言服务 %s，按需安装即可。基础编辑和配置复制不受影响。\n' "${missing_lsp[*]}"
    fi
fi

mkdir -p -- "$install_target/.vim/colors" "$install_target/.vim/vendor"
install_target="$(cd -- "$install_target" && pwd)"
for destination in "$install_target/.vimrc" \
    "${config_files[@]/#/$install_target/.vim/}" "${color_files[@]/#/$install_target/.vim/}"; do
    [[ ! -d "$destination" ]] || die "目标文件被目录占用：$destination"
done

cleanup() {
    local result=$?
    if [[ -n "$rollback" ]]; then
        if [[ ! -e "$rollback_destination" && ! -L "$rollback_destination" ]]; then
            if ! mv -T -- "$rollback" "$rollback_destination"; then
                printf '恢复失败，原配置保留在：%s\n' "$rollback" >&2
                result=1
            fi
        elif [[ -e "$rollback" || -L "$rollback" ]]; then
            if (( result != 0 )); then
                printf '目标已发布，旧配置临时保留在：%s\n' "$rollback" >&2
            else
                rm -rf -- "$rollback"
            fi
        fi
    fi
    [[ -z "$staged" ]] || rm -rf -- "$staged"
    return "$result"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# Install one file or directory: skip when identical; otherwise stage and replace it.
install_entry() {
    local source="$1" destination="$2"
    if [[ -d "$source" ]]; then
        if [[ -d "$destination" && ! -L "$destination" ]] \
            && [[ -z "$(find "$destination" -type l -print -quit)" ]] \
            && diff -qr -- "$source" "$destination" >/dev/null 2>&1; then
            printf '已是最新：%s\n' "$destination"
            return
        fi
        staged="$(mktemp -d "${destination}.tmp.XXXXXX")"
        cp -R -- "$source/." "$staged/"
        chmod 755 "$staged"
    else
        if [[ -f "$destination" && ! -L "$destination" ]] && cmp -s -- "$source" "$destination"; then
            printf '已是最新：%s\n' "$destination"
            return
        fi
        staged="$(mktemp "${destination}.tmp.XXXXXX")"
        cp -- "$source" "$staged"
        chmod 644 "$staged"
    fi
    if [[ -d "$source" && ( -e "$destination" || -L "$destination" ) ]]; then
        rollback="$(mktemp -d "${destination}.rollback.XXXXXX")"
        rmdir -- "$rollback"
        rollback_destination="$destination"
        if ! mv -T -- "$destination" "$rollback"; then
            rollback=''
            die "无法暂存原配置：$destination"
        fi
    fi
    if ! mv -T -- "$staged" "$destination"; then
        die "无法安装：$destination"
    fi
    staged=''
    if [[ -n "$rollback" ]]; then
        rm -rf -- "$rollback"
        rollback=''
        rollback_destination=''
    fi
    printf '已安装：%s\n' "$destination"
}

install_entry "$script_dir/vendor/vim-lsp" "$install_target/.vim/vendor/vim-lsp"
install_entry "$script_dir/.vimrc" "$install_target/.vimrc"
for name in "${config_files[@]}"; do
    install_entry "$script_dir/$name" "$install_target/.vim/$name"
done
for source in "$script_dir"/colors/*; do
    [[ -f "$source" ]] || continue
    install_entry "$source" "$install_target/.vim/colors/$(basename -- "$source")"
done
install_entry "$script_dir/markdown" "$install_target/.vim/markdown"
install_entry "$script_dir/netrw-tools" "$install_target/.vim/netrw-tools"
# Remove retired modules only after the replacement configuration is installed.
for name in which-key.vim markdown-view.vim markdown-reader.vim \
    markdown-notes.vim markdown-snippets.vim markdown-images.vim; do
    obsolete_module="$install_target/.vim/$name"
    if [[ -f "$obsolete_module" || -L "$obsolete_module" ]]; then
        rm -f -- "$obsolete_module"
        printf '已删除旧模块：%s\n' "$obsolete_module"
    fi
done
for name in vendor/vim-vsnip; do
    obsolete_directory="$install_target/.vim/$name"
    if [[ -e "$obsolete_directory" || -L "$obsolete_directory" ]]; then
        rm -rf -- "$obsolete_directory"
        printf '已删除旧资源：%s\n' "$obsolete_directory"
    fi
done
printf '\n完成。运行 vim 即可；目标目录：%s\n' "$install_target"
