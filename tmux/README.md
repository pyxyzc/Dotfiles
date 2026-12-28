# 在 Linux 容器里使用 tmux

[离线安装包](../tools/README.md) 已包含所需的程序、Vim 配置、tmux 配置和插件。
下文的前缀键是 `Ctrl+a`，先按下并松开，再按表中第二个键。
单独运行 `bash tmux/tmux-install.sh --config-only` 只会复制 tmux 配置和辅助脚本，
需要自行准备 tmux、Bash、fzf、Vim 和插件。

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
