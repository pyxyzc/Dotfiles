# Linux 离线工具包

在新容器中使用 Vim 搜索只需安装一次工具包。支持 x86_64 和 ARM64，安装时无需
root、sudo、apt 或 Python。所有命令都在 Dotfiles 仓库根目录执行。

## 在线安装

```bash
bash install.sh
export PATH="$HOME/.local/bin:$PATH"
```

`bash tools/install.sh` 也能单独安装这些工具。脚本需要 Bash、tar、gzip、sha256sum
和常用文件命令。在线下载还需要 curl，会校验 HTTPS 证书并忽略用户的 `.curlrc`。
脚本会检查目标目录中的各工具版本，全部匹配时跳过下载。更新时先验证压缩包
和待安装的程序，再把将要替换的文件备份到目标目录中的 `.tools-backup.*`。

默认只安装命令行工具。已有 Vim 时，可以用 `bash install.sh --with-vim` 同时执行
`vim/vim-install.sh --config-only`。这会覆盖本仓库管理的用户 Vim 配置文件。
安装器不会修改 shell 启动文件，可自行将上面的 `export` 加入 `~/.bashrc`。

## 内网只下载一次

在可访问 [GitHub Releases](https://github.com/pyxyzc/Dotfiles/releases) 的机器上，
从与 [versions.conf](versions.conf) 中 `release` 一致的版本下载 `SHA256SUMS`
和目标容器架构对应的一个压缩包。无需下载 gawk 或 musl 源码附件。

| 容器中 `uname -m` 的结果 | 压缩包 |
| --- | --- |
| `x86_64` 或 `amd64` | `tools-linux-x86_64.tar.gz` |
| `aarch64` 或 `arm64` | `tools-linux-arm64.tar.gz` |

把这两个文件和仓库带进内网。假设文件在 `/data/cache`，完全离线安装可执行

```bash
bash install.sh --offline /data/cache
export PATH="$HOME/.local/bin:$PATH"
```

安装器只接受通过校验的压缩包。请从可信来源取得校验文件，避免他人同时改写
压缩包和校验文件。离线模式缺文件、校验不通过或架构不支持时会退出。

如果多个容器能挂载同一个个人目录，可按架构分别安装，每种架构只需执行一次

```bash
bash install.sh --offline /data/cache --bin-dir "/data/devtools/$(uname -m)/bin"
```

后续容器只需确保该目录已挂载、允许执行程序，并在 shell 中设置

```bash
export PATH="/data/devtools/$(uname -m)/bin:$PATH"
```

## 内容与限制

- 两种架构均提供 `fd`、`rg`、`fzf`、`gawk`、`lazygit`、`bat`、`jq`。Vim 搜索可直接使用
  `fd`，无需创建 `fdfind` 链接。`delta` 仅在 x86_64 包中提供。
- `gawk` 从源码静态编译，未启用动态扩展、MPFR、持久内存分配器或消息翻译。
  系统的 `awk` 保持原样。其他工具取自上游发布版，构建时检查所有程序的静态链接状态。
- 工具包不含 Vim、Git、tmux 或语言服务器。使用 LazyGit 需要容器内已有 Git。
  查看 Vim 中实际选用的搜索工具可执行 `:VimHealth`。

## 维护和重新构建

在 Linux 上准备 Bash、curl、GCC、make、binutils、GNU tar、gzip、xz 和 coreutils。
程序版本和上游文件的 SHA-256 分别在 [versions.conf](versions.conf)
和 [sources.sha256](sources.sha256) 中。修改版本时应同步核对上游校验值并更新发布标签。

```bash
python3 tests/run.py --suite tools
bash tools/build.sh
bash tools/tests/smoke.sh
```

构建只生成当前架构的包，结果在 `tools/dist/`。可用 `TOOLS_SOURCES=/path/to/files`
指定已按 `sources.sha256` 命名的上游文件目录，从本地读取并校验构建输入。
压缩包中保留了第三方许可证和构建脚本，Release 同时提供对应的 GNU awk 和 musl 源码。

[GitHub Actions](../.github/workflows/tools.yml) 支持手动试构建。
推送与 `versions.conf` 匹配的新 `tools-v*` 标签时，两个架构分别构建和测试。
两者均通过后才会创建 Release 并上传压缩包、校验文件和源码。
