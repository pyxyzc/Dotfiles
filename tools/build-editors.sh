#!/usr/bin/env bash
# Sourced from build.sh in its private work directory.
set -euo pipefail
: "${work:?}" "${here:?}" "${github:?}"
# shellcheck source=tools/versions.conf
source "$here/versions.conf"

fetch "https://ftp.gnu.org/gnu/bash/bash-$bash.tar.gz"
fetch "https://ftp.gnu.org/gnu/ncurses/ncurses-$ncurses.tar.gz"
fetch "$github/libevent/libevent/releases/download/release-$libevent-stable/libevent-$libevent-stable.tar.gz"
fetch "$github/tmux/tmux/releases/download/$tmux/tmux-$tmux.tar.gz"
fetch "https://codeload.github.com/vim/vim/tar.gz/refs/tags/v$vim" "vim-$vim.tar.gz"
for archive in "bash-$bash" "ncurses-$ncurses" "libevent-$libevent-stable" "tmux-$tmux" "vim-$vim"; do
    tar xzf "$archive.tar.gz"
done

data="$work/bin/$runtime_dir"
mkdir -p "$data/terminfo" "$data/plugins"
(
    # Keep the host's pkg-config paths and libc out of every link check.
    export CC="$work/sysroot/bin/musl-gcc" LDFLAGS="-static -no-pie -L$work/deps/lib"
    export CPPFLAGS="-I$work/deps/include" PKG_CONFIG_LIBDIR="$work/deps/lib/pkgconfig" PKG_CONFIG_PATH=''
    cd "$work/ncurses-$ncurses"
    ./configure --prefix="$work/deps" --without-shared --without-debug --without-ada \
        --without-tests --without-manpages --without-cxx --without-cxx-binding \
        --enable-widec --enable-overwrite --disable-db-install --disable-stripping
    make -s -j4
    make -s install.libs
    # tmux's static link checks also request -lncurses.
    ln -sf libncursesw.a "$work/deps/lib/libncurses.a"
    ./progs/tic -x -o "$data/terminfo" misc/terminfo.src

    cd "$work/libevent-$libevent-stable"
    ./configure --prefix="$work/deps" --disable-shared --disable-openssl \
        --disable-samples --disable-libevent-regress
    make -s -j4
    make -s install

    cd "$work/tmux-$tmux"
    ./configure --enable-static --disable-utf8proc --disable-systemd
    make -s -j4
    strip -o "$data/tmux" tmux

    cd "$work/bash-$bash"
    ./configure --without-bash-malloc --disable-nls --enable-static-link
    make -s -j4 bash
    strip -o "$work/bin/bash" bash

    cd "$work/vim-$vim"
    ./configure --with-features=huge --enable-multibyte --enable-terminal --with-tlib=ncursesw \
        --disable-gui --without-x --disable-nls --disable-gpm --disable-canberra \
        --disable-libsodium --disable-selinux --with-compiledby=Dotfiles
    make -s -C src -j4 vim
    strip -o "$data/vim" src/vim
    cp -R runtime "$data/"
)
for command in vim tmux; do
    sed "s/@RUNTIME@/$runtime_dir/g" "$here/launcher.sh" > "bin/$command"
    chmod 755 "$data/$command"
done
cp "bash-$bash/COPYING" licenses/bash-COPYING
cp "ncurses-$ncurses/COPYING" licenses/ncurses-COPYING
cp "libevent-$libevent-stable/LICENSE" licenses/libevent-LICENSE
cp "tmux-$tmux/COPYING" licenses/tmux-COPYING
cp "vim-$vim/LICENSE" licenses/vim-LICENSE

plugin() {
    local repo=$1 commit=$2 name=${1##*/}
    fetch "https://codeload.github.com/$repo/tar.gz/$commit" "$name.tar.gz"
    mkdir "$data/plugins/$name"
    tar xzf "$name.tar.gz" --strip-components=1 -C "$data/plugins/$name" \
        --exclude='*/.github' --exclude='*/.codex' --exclude='*/.opencode' \
        --exclude='*/.codegraph' --exclude='*/snaps' --exclude='*/video' \
        --exclude='*/AGENTS.md' --exclude='*/openspec' --exclude='*/tests' --exclude='*/test'
}
plugin tmux-plugins/tpm e261deb1b47614eed3400089ce7197dc68acc4eb
plugin tmux-plugins/tmux-sensible 25cb91f42d020f675bb0a2ce3fbd3a5d96119efa
plugin tmux-plugins/tmux-resurrect cff343cf9e81983d3da0c8562b01616f12e8d548
plugin janoamaral/tokyo-night-tmux fe1faa1aac237d7d7b69d8fdceb55a33222c8cfb
