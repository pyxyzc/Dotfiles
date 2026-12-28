#!/usr/bin/env bash
# Make a self-contained installer for containers without Bash, Git or curl.
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/common.sh
source "$here/common.sh"
out="$here/dist"
verify "$out/$asset" "$out/SHA256SUMS"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cd "$out"
installer="dotfiles-linux-$arch.sh"
sha256sum "$asset" > "$work/SHA256SUMS"
tar --sort=name --owner=0 --group=0 --mtime=@0 --exclude=__pycache__ --exclude='*/tests' \
    -cf "$work/payload" "$asset" -C "$work" SHA256SUMS \
    -C "$here/.." LICENSE install.sh tools/common.sh tools/versions.conf tools/install.sh \
    vim tmux/tmux-install.sh tmux/.tmux.conf tmux/workspace.sh
digest=$(sha256sum < "$work/payload")
bytes=$(wc -c < "$work/payload")
sed -e "s/@ARCH@/$arch/g" -e "s/@DIGEST@/${digest%% *}/g" -e "s/@BYTES@/$bytes/g" \
    "$here/standalone.sh" > "$work/header"
cat "$work/header" "$work/payload" > "$installer"
sha256sum "$asset" "$installer" "gawk-$gawk.tar.xz" "musl-$musl.tar.gz" "bash-$bash.tar.gz" > SHA256SUMS
printf '已生成 %s/%s\n' "$out" "$installer"
