#!/usr/bin/env bash
# Build on a native Linux runner. No package manager or root privileges required.
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/common.sh
source "$here/common.sh"
out="$here/dist"
mkdir -p "$out"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work"/{bin,licenses}
if [[ -n ${TOOLS_SOURCES:-} ]]; then
    TOOLS_SOURCES=$(cd -- "$TOOLS_SOURCES" && pwd)
fi
cd "$work"

fetch() {
    local url=$1 file=${2:-${1##*/}}
    if [[ -n ${TOOLS_SOURCES:-} ]]; then
        cp -- "$TOOLS_SOURCES/$file" "$file"
    else
        download "$url" "$file"
    fi
    verify "$file" "$here/sources.sha256"
}

# Extract only from archives whose hashes are pinned in this repository.
github=https://github.com
rust_tool() {
    local repo=$1 version=$2 command=$3
    local dir="${repo##*/}-$version-$rust_arch-unknown-linux-musl"
    fetch "$github/$repo/releases/download/$version/$dir.tar.gz"
    tar xzf "$dir.tar.gz"
    cp "$dir/$command" bin/
    mkdir "licenses/$command"
    cp "$dir"/LICENSE* "licenses/$command/"
}

rust_tool sharkdp/fd "v$fd" fd
rust_tool BurntSushi/ripgrep "$rg" rg
rust_tool sharkdp/bat "v$bat" bat
if [[ $arch == x86_64 ]]; then
    rust_tool dandavison/delta "$delta" delta
fi
fetch "$github/junegunn/fzf/releases/download/v$fzf/fzf-$fzf-linux_$go_arch.tar.gz"
tar xzf "fzf-$fzf-linux_$go_arch.tar.gz" -C bin fzf
fetch "https://raw.githubusercontent.com/junegunn/fzf/v$fzf/LICENSE" fzf-LICENSE
fetch "$github/jesseduffield/lazygit/releases/download/v$lazygit/lazygit_${lazygit}_linux_$arch.tar.gz"
tar xzf "lazygit_${lazygit}_linux_$arch.tar.gz" lazygit LICENSE
mv lazygit bin/
mv LICENSE licenses/lazygit-LICENSE
fetch "$github/jqlang/jq/releases/download/jq-$jq/jq-linux-$go_arch"
mv "jq-linux-$go_arch" bin/jq
fetch "https://raw.githubusercontent.com/jqlang/jq/jq-$jq/COPYING" jq-COPYING
mv fzf-LICENSE jq-COPYING licenses/

# Use an isolated musl toolchain so the host's libc, readline and MPFR
# libraries cannot become runtime dependencies of gawk.
fetch "https://deb.debian.org/debian/pool/main/m/musl/musl_${musl}.orig.tar.gz" "musl-$musl.tar.gz"
fetch "https://ftp.gnu.org/gnu/gawk/gawk-$gawk.tar.xz"
tar xzf "musl-$musl.tar.gz"
tar xJf "gawk-$gawk.tar.xz"
(
    cd "musl-$musl"
    ./configure --prefix="$work/sysroot" --disable-shared --enable-wrapper=gcc
    make -s -j4
    make -s install
    # Alpine's GCC additionally links its stack protector support archive.
    ssp=$(gcc -print-file-name=libssp_nonshared.a)
    if [[ -f $ssp ]]; then cp "$ssp" "$work/sysroot/lib/"; fi
)
(
    cd "gawk-$gawk"
    CC="$work/sysroot/bin/musl-gcc" LDFLAGS="-static -no-pie" ./configure \
        --disable-extensions --disable-nls --disable-mpfr --disable-pma
    make -s -j4
    strip -o "$work/bin/gawk" gawk
)
cp "musl-$musl/COPYRIGHT" licenses/musl-COPYRIGHT
cp "gawk-$gawk/COPYING" licenses/gawk-COPYING

for program in "${programs[@]}"; do
    chmod 755 "bin/$program"
    headers=$(readelf -l -d "bin/$program")
    [[ $headers != *INTERP* && $headers != *'(NEEDED)'* ]] ||
        die "$program 依赖系统动态库"
    "bin/$program" --version
done

cp "$here/versions.conf" "$here/sources.sha256" "$here/build.sh" "$here/common.sh" ./
tar --sort=name --mtime=@0 --owner=0 --group=0 -cf - \
    bin licenses versions.conf sources.sha256 build.sh common.sh | gzip -n > "$asset"
# Publish the corresponding source archives alongside the binaries.
cp "$asset" "gawk-$gawk.tar.xz" "musl-$musl.tar.gz" "$out/"
sha256sum "$asset" "gawk-$gawk.tar.xz" "musl-$musl.tar.gz" > "$out/SHA256SUMS"
printf '已构建：%s/%s\n' "$out" "$asset"
