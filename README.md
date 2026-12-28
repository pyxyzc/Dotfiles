# dotfiles

以 Linux 为主的个人配置集合，每个子目录独立安装。Windows 下可以从 PowerShell 直接启动 Vim 和 tmux。
Vim 配置自带 LSP 客户端，tmux 通过 TPM 管理插件。

| 目录 | 内容 | 安装入口 |
| --- | --- | --- |
| `tools/` | Linux 静态工具包，支持离线安装和共享目录 | [`bash install.sh`](tools/README.md) |
| `vim/` | 离线极简 Vim 8/9 配置（Python、C/C++），随配置保存主题与固定版本 LSP 客户端 | Linux：`bash vim/vim-install.sh`；Windows：[`vim-install.ps1`](vim/vim-install.ps1) |
| `tmux/` | tmux 配置、TokyoNight 状态栏与 TPM 插件 | Linux：`bash tmux/tmux-install.sh`；Windows：[`tmux-install.ps1`](tmux/tmux-install.ps1) |
| `lazygit/` | 固定版本的 LazyGit 二进制 | `bash lazygit/lazygit-install.sh` |
| `network/` | 代理、镜像与常用 shell 别名配置 | `bash network/proxy.sh` |

## 安装

### Linux

新容器可从 [GitHub Releases](https://github.com/pyxyzc/Dotfiles/releases/latest)
下载一个对应架构的安装包，复制到容器后离线运行。无需预装 Git、Bash、Vim 或 tmux。

```sh
sh dotfiles-linux-x86_64.sh  # ARM64 用 sh dotfiles-linux-arm64.sh
```

已有仓库、Bash 和 curl 时，运行 `bash install.sh --full` 效果相同。
安装到 `~/.local/bin`，包括 Vim、tmux、Bash、fd、rg、fzf、gawk、lazygit、bat、jq，
x86_64 另含 delta。完整安装会同步 Vim 和 tmux 配置、补齐 tmux 插件并更新
`~/.bashrc` 和 `~/.profile` 中的 PATH。当前终端可执行 `export PATH="$HOME/.local/bin:$PATH"`。
只装程序可运行 `bash install.sh`。[工具包说明](tools/README.md) 包含离线和共享目录用法。

#### 用 tmux 开始一个项目

安装后运行 `~/.local/bin/tmux new -s dev`，按 `Alt+p` 输入项目名。首次选择项目目录
会创建一个会话，按 `Alt+1`、`Alt+2`、`Alt+3` 分别切到 Code（Vim）、Build 和 Debug。
再次按 `Alt+p` 可以切回标有 `[open]` 的会话，原来的编译和调试进程会继续运行。
[tmux 使用说明](tmux/README.md) 介绍了自定义项目目录、浮动终端、Vim 跨窗格导航、
从编译输出跳转到源码以及容器重建后的布局恢复。

#### 单独安装配置或 LazyGit

以目标用户身份运行对应脚本，不要用 `sudo` 执行整个脚本（只有系统软件安装会按需
调用 `sudo`）。这三个安装脚本都支持 `--help`；`vim-install.sh` 与 `tmux-install.sh`
还提供 `--config-only`，仅复制配置、不检查依赖也不联网。

```bash
bash vim/vim-install.sh
bash tmux/tmux-install.sh
bash lazygit/lazygit-install.sh
```

### Windows

在仓库根目录用 PowerShell 5.1 或更高版本运行需要的脚本。

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\vim\vim-install.ps1
.\tmux\tmux-install.ps1
```

两个脚本都可追加 `-ConfigOnly` 离线复制配置。Vim 配置的完整说明、快捷键、LSP 与搜索行为见
[vim/README.md](vim/README.md)。

#### 在 PowerShell 中使用 tmux

安装后在 PowerShell 中直接输入 `tmux` 即可。PowerShell 调用 `tmux.ps1`，无需启动
`cmd.exe`。新窗格优先使用 PowerShell 7，缺少时使用 Windows PowerShell 5.1。
Git for Windows 在后台提供运行库和插件所需的 Bash。

```powershell
tmux new -s dev        # 新建会话，按 Ctrl+a 再按 d 暂时离开
tmux ls               # 查看会话
tmux attach -t dev    # 回到原会话
```

PowerShell 启动器会自动加上 `-u`，避免 tmux 将中文和状态栏图标显示为下划线。
更新启动器后，按 `Ctrl+a` 再按 `d` 离开旧会话，用 `tmux attach` 重新连接即可。
要显示 TokyoNight 图标，请在终端中选用 Nerd Font 字体。

如果执行策略限制本地脚本，可在当前 PowerShell 窗口临时允许本地脚本，然后安装和使用 tmux。

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned
.\tmux\tmux-install.ps1
```

安装需要 x64 版 [Git for Windows](https://gitforwindows.org/)（`git.exe` 在 PATH 中）
和支持 zstd 的 Windows `tar.exe`。脚本优先使用已有的 tmux，缺少时从 MSYS2 下载
[tmux](https://packages.msys2.org/packages/tmux) 和 [libevent](https://packages.msys2.org/packages/libevent)，
校验 SHA-256 后放到 `~/bin`。脚本还会从 MSYS2 的 [util-linux](https://packages.msys2.org/packages/util-linux)
包提取 `script.exe` 到 `~/.tmux`，为交互会话提供伪终端，避免粘贴时出现重复字符。
会话日志指向 `/dev/null`，不保存到磁盘。

脚本将缺少的 TPM 和插件下载到 `~/.tmux/plugins`，
保留已有插件，并将仓库的 `tmux/.tmux.conf` 同步到 `~/.tmux.conf`（UTF-8、LF）。
这里的 `~` 是 Git Bash 用户目录，默认取 `HOME` 或 `USERPROFILE`。
如果该路径含空格或方括号，TPM 可能无法加载主题等插件。

默认安装只将启动器 `~\.tmux\bin\tmux.ps1` 所在目录加入当前进程和用户 PATH。
完整安装会把旧版的 `tmux.cmd` 和 `tmux-launch.sh` 改名备份，`-ConfigOnly` 仅同步配置。
指定 `-TargetDir` 时不改 PATH，完整试装后可以直接运行目标目录下的 `.tmux\bin\tmux.ps1`。
从 Git Bash 启动 tmux 仍使用 Bash。两个入口共享同一个 tmux 服务，默认窗格类型由首次启动服务的入口决定。

更新仓库后重跑脚本即可同步，原配置有变化时会备份为 `.tmux.conf.bak.*`。
在已有会话中按 `Ctrl+a` 再按 `r` 重载配置。只想试装配置时可运行

```powershell
.\tmux\tmux-install.ps1 -ConfigOnly -TargetDir "$env:TEMP\tmux-demo"
```

## 网络安全

`network/proxy.sh` 会把代理与镜像设置写入 `~/.curlrc`、`~/.wgetrc`、`~/.bashrc`，
并**全局关闭 TLS 证书校验**（curl `insecure`、wget `check-certificate = off`、
git `http.sslVerify false`）。这会使 HTTPS 连接不再验证服务器身份，存在中间人攻击
风险，只应在自控的代理或镜像环境中使用。脚本运行结束时会打印相应警告；不再需要
代理时，请移除上述文件中的受管块及 git 全局 `sslVerify` 设置。

## 测试

离线回归测试只使用 Python 标准库：

```bash
python3 vim/tests/test_vim.py          # Vim 配置、LSP 与 vim-install
python3 tests/run.py --suite tmux      # Linux 下测试 tmux 安装脚本
python3 tests/run.py --suite lazygit   # Linux 下测试 lazygit 安装脚本
python3 tests/run.py --suite tools     # Linux 下测试工具包安装脚本
python3 vim/tests/test_vim_style.py    # Vimscript 代码风格
python3 vim/tests/test_lsp.py          # 仅 LSP（已包含在 test_vim.py 中）
```

Windows 下可用 `python -m unittest discover -s tmux/tests -p test_install_ps1.py` 测试 PowerShell 脚本。

## 许可证

除第三方组件外，本仓库以 GPLv3 发布，见 [LICENSE](LICENSE)。`vim/colors/` 与
`vim/vendor/` 下的主题和插件保留各自许可证。
