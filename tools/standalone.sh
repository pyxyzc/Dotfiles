#!/bin/sh
# The release builder replaces the markers and appends the payload after exit.
set -eu
if [ "$#" -ne 0 ]; then
    echo '用法：sh dotfiles-linux-架构.sh（安装全部工具，更新 Vim、tmux 配置和 PATH）' >&2
    exit 2
fi
case "$(uname -s)-$(uname -m)" in
    Linux-x86_64|Linux-amd64) machine=x86_64 ;;
    Linux-arm64|Linux-aarch64) machine=arm64 ;;
    *) echo '仅支持 x86_64 或 ARM64 Linux' >&2; exit 1 ;;
esac
[ "$machine" = '@ARCH@' ] || { echo "请下载 dotfiles-linux-$machine.sh" >&2; exit 1; }

# Keep the executable staging area on the target filesystem, even on noexec /tmp.
mkdir -p "$HOME/.local"
tmp=$(mktemp -d "$HOME/.local/.setup.XXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
tail -c '@BYTES@' "$0" > "$tmp/payload"
sum=$(sha256sum < "$tmp/payload")
[ "${sum%% *}" = '@DIGEST@' ] || { echo '离线包校验失败' >&2; exit 1; }
tar -xf "$tmp/payload" -C "$tmp"
tar -xzOf "$tmp/tools-linux-$machine.tar.gz" bin/bash > "$tmp/bash"
chmod 755 "$tmp/bash"
PATH="$tmp:$PATH" "$tmp/bash" "$tmp/install.sh" --full --offline "$tmp"
exit 0
