#!/usr/bin/env bash
# shellcheck source=tools/versions.conf
source "$(dirname -- "${BASH_SOURCE[0]}")/versions.conf"

die() { printf '错误：%s\n' "$*" >&2; exit 1; }

# Do not let ~/.curlrc disable certificate checks or add unexpected arguments.
download() {
    curl -q -fsSL --proto '=https' --proto-redir '=https' --tlsv1.2 \
        --connect-timeout 15 --retry 3 -o "$2" "$1"
}

# Read exactly one checksum for the requested file, never paths from the manifest.
verify() {
    local file=$1 manifest=$2 hash name extra expected='' actual
    [[ -f "$file" && -f "$manifest" ]] || die "缺少 $file 或 $manifest"
    while read -r hash name extra || [[ -n $hash ]]; do
        [[ $name == "${file##*/}" ]] || continue
        [[ -z $expected && -z $extra && $hash =~ ^[a-f0-9]{64}$ ]] ||
            die "校验记录无效：$name"
        expected=$hash
    done < "$manifest"
    [[ -n $expected ]] || die "缺少校验记录：${file##*/}"
    actual=$(sha256sum < "$file")
    [[ ${actual%% *} == "$expected" ]] || die "SHA-256 校验失败：$file"
}
