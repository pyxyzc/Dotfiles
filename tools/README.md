# Linux 离线工具包

支持 x86_64 和 ARM64，安装时无需 root、sudo、apt 或 Python。

## 新容器只带一个文件

从 [GitHub Releases](https://github.com/pyxyzc/Dotfiles/releases/latest) 下载与
目标容器匹配的单文件安装包。请从可信渠道获取，建议传入内网前与 Release
的 SHA256SUMS 核对。安装时只需运行对应的一条命令。

| `uname -m` | 离线安装命令 |
| --- | --- |
| `x86_64`、`amd64` | `sh dotfiles-linux-x86_64.sh` |
| `aarch64`、`arm64` | `sh dotfiles-linux-arm64.sh` |

该文件包含二进制数据，按原样传输，避免编辑器改写换行。容器需有 `/bin/sh`、
tar、gzip、sha256sum、tail、mktemp 等常用基础命令和可写、允许执行程序的用户目录。
安装包自带 Bash、配置和工具，等效于下方的 `--full`。可用
`~/.local/bin/tmux new -s dev` 直接进入新会话，按 `Alt+p` 选择项目。
[tmux 使用说明](../tmux/README.md) 包含快捷键和持久化设置。
升级时重新运行新版单文件安装包，已有 tmux 会话中按 `Ctrl+a` 再按 `r`，Vim 保存后重新打开。

## 在线安装

```bash
bash install.sh --full
export PATH="$HOME/.local/bin:$PATH"
```

`bash tools/install.sh` 也能单独安装这些工具。脚本需要 Bash、tar、gzip、sha256sum
和常用文件命令。在线下载还需要 curl，会校验 HTTPS 证书并忽略用户的 `.curlrc`。
脚本会检查目标目录中的各工具版本，全部匹配时跳过下载。更新时先验证压缩包
和待安装的程序，再把将要替换的文件备份到目标目录中的 `.tools-backup.*`。

不加参数时只安装程序和配套运行时。`--with-vim` 会备份有差异的 `~/.vimrc`，
覆盖本仓库管理的 Vim 配置和插件。`--with-tmux` 会备份有差异的 `~/.tmux.conf` 和 `~/.tmux-workspace.sh`
并补齐缺少的插件，保留已有的插件目录。`--full` 同时执行两项，并将安装目录
写入 `~/.bashrc` 和 `~/.profile`。最后一行用于让当前 shell 立即使用新安装的命令。

## 内网只下载一次

在可访问 [GitHub Releases](https://github.com/pyxyzc/Dotfiles/releases) 的机器上，
从与 [versions.conf](versions.conf) 中 `release` 一致的版本下载 `SHA256SUMS`
和目标容器架构对应的一个压缩包。此方式适合已有仓库、需要指定安装选项的用户。

| 容器中 `uname -m` 的结果 | 压缩包 |
| --- | --- |
| `x86_64` 或 `amd64` | `tools-linux-x86_64.tar.gz` |
| `aarch64` 或 `arm64` | `tools-linux-arm64.tar.gz` |

把这两个文件和仓库带进内网。假设文件在 `/data/cache`，完全离线安装可执行

```bash
bash install.sh --offline /data/cache --full
export PATH="$HOME/.local/bin:$PATH"
```

安装器只接受通过校验的压缩包。请从可信来源取得校验文件，避免他人同时改写
压缩包和校验文件。离线模式缺文件、校验不通过或架构不支持时会退出。

如果多个容器能挂载同一个个人目录，可按架构分别安装，每种架构只需执行一次

```bash
bash install.sh --offline /data/cache --bin-dir "/data/devtools/$(uname -m)/bin"
```

安装目录包含隐藏的版本目录，复制时请一起保留。后续容器只需确保该目录已挂载、
允许执行程序，并在 shell 中设置

```bash
export PATH="/data/devtools/$(uname -m)/bin:$PATH"
```

## 内容与限制

- 两种架构均提供 `fd`、`rg`、`fzf`、`gawk`、`lazygit`、`bat`、`jq`。Vim 搜索可直接使用
  `fd`，无需创建 `fdfind` 链接。`delta` 仅在 x86_64 包中提供。
- Vim、tmux、Bash、gawk 从源码静态编译，附带 Vim runtime、terminfo、TPM、
  tmux-sensible、tmux-resurrect 和 Tokyo Night。便携版 tmux 使用本地时间组件，
  不启动主题的远程 Git 查询。其余命令取自上游发布版。所有 ELF 程序均检查静态链接状态。
- `gawk` 未启用动态扩展、MPFR、持久内存分配器或消息翻译。系统的 `awk` 保持原样。
- 工具包不含 Git 或语言服务器。使用 LazyGit 需要容器内已有 Git。
  查看 Vim 中实际选用的搜索工具可执行 `:VimHealth`。

## 维护和重新构建

在 Linux 上准备 Bash、curl、GCC、make、binutils、bison、pkg-config、GNU tar、
gzip、xz 和 coreutils。
程序版本和上游文件的 SHA-256 分别在 [versions.conf](versions.conf)
和 [sources.sha256](sources.sha256) 中。修改版本时应同步核对上游校验值并更新发布标签。

```bash
python3 tests/run.py --suite tools
bash tools/build.sh
bash tools/package.sh
bash tools/tests/smoke.sh
bash tools/tests/smoke.sh tools/dist/dotfiles-linux-x86_64.sh  # ARM64 改用 arm64
```

测试单文件包时，如果构建机有 Python 3，还会通过伪终端操作真实的 tmux 客户端和 Vim。

构建只生成当前架构的包，结果在 `tools/dist/`。可用 `TOOLS_SOURCES=/path/to/files`
指定已按 `sources.sha256` 命名的上游文件目录，从本地读取并校验构建输入。
压缩包中保留了第三方许可证和构建脚本，Release 同时提供对应的 Bash、GNU awk 和 musl 源码。

[GitHub Actions](../.github/workflows/tools.yml) 支持手动试构建。
推送与 `versions.conf` 匹配的新 `tools-v*` 标签时，两个架构分别构建和测试。
两者均通过后才会创建 Release 并上传压缩包、校验文件和源码。
