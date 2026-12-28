# 在 Linux 容器里使用 tmux

[离线安装包](../tools/README.md) 已包含所需的程序、Vim 配置、tmux 配置和插件。
下文的前缀键是 `Ctrl+a`，先按下并松开，再按表中第二个键。
单独运行 `bash tmux/tmux-install.sh --config-only` 只会复制 tmux 配置和辅助脚本，
需要自行准备 tmux、Bash、fzf、Vim 和插件。

## SSH 连接后图标和中文变成下划线

在受影响的 tmux 会话中运行以下命令，记下会话名和对应客户端的 UTF-8 标志。

```sh
tmux display-message -p '#S'
tmux list-clients -F '#{client_tty} session=#{client_session} utf8=#{client_utf8}'
```

如果显示 `utf8=0`，按 `Ctrl+a` 再按 `d`，回到 SSH 登录的 shell。用原会话名替换
下面的 `dev` 并重新连接。原有任务会继续运行。

```sh
~/.local/bin/tmux -u attach -t dev
```

从 `tools-v1.2.2` 起，离线包的 tmux 启动器默认加 `-u`，即使服务器未设置语言环境或
`LC_ALL=C` 也会按 UTF-8 输出。升级后已有客户端仍需断开重连，重载配置无法改变客户端的编码。
若 `utf8=1` 且中文正常，只有图标显示为方框，请检查本地 SSH 客户端实际使用的字体。
Windows Terminal 可在当前配置文件的外观设置中选择 `JetBrainsMono Nerd Font`。

## 切换项目

例如，代码在 `/data/src/alpha` 和 `/work/beta`，可在首次启动 tmux 服务前设置

```sh
export TMUX_PROJECT_ROOTS="/data/src:/work"
export TMUX_RESURRECT_DIR="/data/my-private-dir/tmux/resurrect"
~/.local/bin/tmux new -s dev
```

两个环境变量都可省略。`TMUX_PROJECT_ROOTS` 是用冒号分隔的父目录路径。
默认查找 `~/Code`、`~/code`、`~/projects`、`~/src`、`/workspace`、`/workspaces`、
`/data/code` 的第一层非隐藏子目录。也会列出当前目录所属的 Git 仓库根目录，
找不到 `.git` 时使用当前目录。没有 fd 时改用 find。

1. 按 `Alt+p`，输入 `alpha`，回车创建项目会话。标记 `[open]` 的条目直接切换到已有会话。
2. 在 `Code` 里用 Vim 编辑文件。退出 Vim 后该窗口保留一个 Bash 终端。
3. 按 `Alt+2` 到 `Build` 运行构建，按 `Alt+3` 到 `Debug` 查看日志。两个窗口都从项目根目录启动，命令由你决定。
4. 按 `Alt+p` 切换项目，或按前缀键后按 `d` 离开。容器还在运行时，用 `tmux attach` 重新连接。

已有服务可在 tmux 窗格中运行 `tmux set-environment -g TMUX_PROJECT_ROOTS "/data/src:/work"`。
如果终端拦截了 Alt 组合键，可以快速按 `Esc` 再按对应字母。

## 窗格与历史记录

| 按键 | 操作 |
| --- | --- |
| `Alt+t` | 从当前窗格目录打开临时 Bash 终端，输入 `exit` 或按 `Ctrl+d` 关闭 |
| `Ctrl+h/j/k/l` | 向左、下、上、右移动。Vim 普通模式先切换编辑窗口，到边界后进入相邻 tmux 窗格 |
| 前缀键后按 `h/j/k/l` | 直接切换 tmux 窗格 |
| 前缀键后按 `\|` 或 `-` | 左右或上下分屏，继承当前窗格目录 |
| 前缀键后按 `H/J/K/L` | 每次调整 5 列或 5 行，可连按 |
| `Alt+w` | 确认后关闭当前窗格。关闭最后一个窗格也会关闭该窗口 |
| 前缀键后按 `/` | 用 fzf 搜索当前窗格输出，包含最多 50000 行滚动历史。按 `Esc` 取消 |
| 前缀键后按 `r` | 重新加载 tmux 配置 |

搜索到一行内容后，回车复制到 tmux 缓冲区，按前缀键再按 `]` 粘贴。
对于 `src/main.c:42:7: error ...` 这样的行，按 `Ctrl+e` 会新建 `Error` 窗口，
用 Vim 打开第 42 行。文件路径必须从行首开始，支持绝对路径和基于当前窗格目录的相对路径。

## 编辑器里的按键归属

- tmux 占用 `Ctrl+a` 作为前缀。在 Vim 或 Neovim 中连续按两次 `Ctrl+a`，可给光标下的数字加一。
  `Ctrl+s` 直接交给编辑器，保存 tmux 布局需要先按前缀键。
- tmux 全局使用 `Alt+p`、`Alt+t`、`Alt+w` 和 `Alt+1`～`Alt+9`。切换 Vim 文件可以用
  `空格+数字` 或 `Alt+o/i`，只在 Vim 内切分屏可以用 `Alt+h/j/k/l`。
- 前台为 Vim、Neovim 或 fzf 时，tmux 把 `Ctrl+h/j/k/l` 交给前台程序。编辑器可以在补全列表、
  搜索窗口和内置终端中另行使用这些键。想直接切换 tmux 窗格，可用前缀键再按 `h/j/k/l`。
- 单文件包只配置 Vim。Neovim 需要自己的跨窗格导航映射。如果已经使用
  `vim-tmux-navigator` 并自行绑定了四个 `TmuxNavigate*` 命令，在插件加载前设置
  `vim.g.tmux_navigator_no_mappings = 1` 可避免插件覆盖终端模式按键和普通模式的 `Ctrl+\`。
  使用 `<Cmd>TmuxNavigateLeft<CR>` 这类映射时不要在 `<Cmd>` 后加 `<C-U>`。
  可在首次导航前后分别运行 `:verbose nmap <C-\>` 和 `:verbose tmap <C-j>` 检查映射来源。

## 保存和恢复

启用 tmux-resurrect 后，每 15 分钟和客户端断开时自动保存布局。
按前缀键再按 `Ctrl+s` 可立即保存，按前缀键再按 `Ctrl+r` 手动恢复最近的快照。
如果容器会被销毁，提前将 `TMUX_RESURRECT_DIR` 设为只供自己使用的持久化目录。
重建后挂载相同路径，在新容器中设置同一个目录，启动 tmux 并手动恢复。
多个独立容器请各用一个快照目录，以免相互覆盖。

默认目录为 `~/.local/share/tmux/resurrect`，也遵循 `XDG_DATA_HOME`，已有的
`~/.tmux/resurrect` 优先。快照可能包含路径和命令参数。恢复可重建窗口、窗格和工作目录，
无法续跑已经终止的构建或调试进程，也无法代替保存 Vim 中的文件。
在当前服务中可运行 `tmux set -g @dotfiles-autosave off` 暂停自动保存，改为 `on` 可重新开启。
