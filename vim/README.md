# 离线极简 Vim

面向 Windows 和 Linux 上的完整 Vim 8/9，支持 Python、C/C++、CUDA、Rust、Markdown 和 TOML。
配置与 TokyoNight Night
主题全部在本目录，随配置保存固定版本的 `vim-lsp`。
配置不使用插件管理器，不在启动时下载软件。只需为常用语言安装对应的服务器和运行环境。
主题默认透明背景，不需要特殊字体。
Vim 内置消息、模式提示、菜单、帮助、快捷键列表、LSP 面板和 Markdown 预览使用英文。
文件名和正文保留原文，编辑编码为 UTF-8。外部工具和语言服务器返回的内容按原文显示。
Markdown 使用轻量原生高亮与写作辅助；浏览器预览显式启动，渲染资源随配置离线保存。

全项目性能审查、实测对照、复测命令和未完成项见 [PERFORMANCE.md](PERFORMANCE.md)。
终端转义序列等待默认 30 ms，普通组合映射仍使用 Vim 的 `timeoutlen`。
如果远程终端会拆分按键序列，可在加载配置后增大 `ttimeoutlen`。

`.vimrc` 保留基础设置、通用功能和快捷键；`ui.vim` 统一栏位、分隔线、面板和浮窗的外观；
`buffers.vim` 管理顶部 buffer 栏、
buffer 切换与关闭，`edit.vim` 提供移行、包围符、去空白和注释切换等编辑辅助；
`markdown.vim` 提供轻量显示与写作，`markdown-structure.vim` 分批维护结构索引，
`markdown-preview.vim` 与 `markdown/` 仅在显式预览时工作；
`pins.vim` 提供随代码行移动、跨 Vim 重启恢复的持久 pin；
`completion.vim` 分批扫描已加载 buffer，提供自动单词补全；
`matchparen.vim` 为系统括号高亮增加光标附近的快速检查，避免无括号长行的重复扫描；
`dashboard.vim` 管理首页，
`clipboard.vim` 管理 OSC 52 远程剪贴板与复制粘贴回退，
`tree.vim` 集中管理 netrw 侧边文件树的加载、选项和快捷键，
`netrw-tools/` 将可选网络后端探测延后到首次传输；
`tree-async.vim` 管理大目录后台列举，`tree-list.vim` 是不加载用户配置的 Vim 工作进程；
`search.vim`、`search.sh` 和 `search.awk` 连接 Vim 内置终端与 fd/ripgrep/fzf；
`search-preview.awk` 为受限的预览片段提供语法颜色。
`lsp.vim` 显式加载 `vendor/vim-lsp/`，提供 Python、C/C++ 的基础语言服务。
`context.vim` 使用已有 LSP 的符号范围，在底部状态栏文件名后显示当前类／函数名称。
`git.vim` 提供 Git hunk 跳转和 LazyGit 入口，`terminal.vim` 统一管理 LazyGit 和普通
shell 的终端退出清理；`textobjects.vim` 为 Python、C/C++/CUDA 提供轻量结构文本对象。
`project.vim` 提供项目定位和持久撤销目录，`tasks.vim` 异步运行项目任务，
`session.vim` 手动保存和恢复会话，`tools.vim` 提供快捷键查询及环境检查。

## Vimscript 代码风格

仓库自有的 `.vimrc` 和根目录 `*.vim` 使用统一的 Vimscript 风格；`vendor/` 与
`colors/` 下的第三方或主题文件不参与整理。规则由 `vim/.editorconfig` 和
`.vimrc` 的 `FileType vim` 设置共同提供：

- 使用 2 个空格缩进，禁止 Tab、行尾空白，并保留 UTF-8、LF 和文件末尾换行。
- 代码行控制在 100 列以内；续行使用 Vimscript 的 `\`，保持表达式结构清晰。
- 条件、循环和异常处理使用完整的块结构，每行只放一个命令，不用 `|` 串联命令。
- 函数使用 `function! ... abort`，模块内部函数和变量保持脚本局部作用域。
- 字符串比较使用 `==#`、`!=#`、`=~#` 等大小写明确的运算符。

编辑 `.vim` 文件时，配置会自动使用 2 空格缩进和 100 列文本宽度。提交前可运行：

```bash
python3 ~/Dotfiles/vim/tests/test_vim_style.py
```

该检查只覆盖仓库自有 Vimscript，避免改写随配置保存的第三方代码。

## 安装

### Windows（原生 Vim）

在 PowerShell 中进入仓库的 `vim` 目录，然后运行：

```powershell
# 使用 PATH 上已有的 Vim 8/9，缺失或功能不足时通过 WinGet 安装。
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\vim-install.ps1

# 离线复制配置到当前用户目录。试装时可追加 -TargetDir "$env:TEMP\vim-demo"。
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\vim-install.ps1 -ConfigOnly
```

安装入口为 `_vimrc`，模块、主题和内置 vim-lsp 放在同一用户目录下的 `.vim\`。
已有的同名受管配置会更新，个人参数 `.vim\settings.vim` 和键位
`.vim\mappings.vim` 会保留。在默认目录安装后，运行 `vim` 即可。
使用 `-TargetDir` 试装后，可用 `vim -u "$env:TEMP\vim-demo\_vimrc"` 加载试装配置。

原生 Windows 上只装 `rg` 即可异步搜索。需要交互筛选和预览时，可以用
`scoop install git fd ripgrep fzf gawk` 安装依赖。配置会查找 Scoop 或常见安装目录中的
Git Bash，跳过系统自带的 WSL `bash.exe`，不修改系统 PATH。
使用 WSL 中的 Vim 时，请按 Linux 方式安装。
语言服务按需安装，可用 `scoop install clangd rust-analyzer marksman taplo` 和
`npm install -g pyright`。Rust 项目还需要 `cargo` 和 `rustc`。已有 Rust 工具链可直接复用，
没有时可选 `scoop install rust-gnu`。标准库补全需要与编译器版本匹配的 `rust-src`。
Windows 中若 npm 的入口是 `.cmd`，配置会查找同目录下的 Pyright 包并用 Node 启动。
显式指定的服务器命令始终优先。配置安装器和 Vim 启动过程均不下载语言服务器。

### Linux / WSL

将整个 `vim/` 目录复制到目标机器，然后以目标用户身份运行：

```bash
# Vim 已可用时直接安装配置；否则通过系统包管理器安装 Vim。
bash ~/Dotfiles/vim/vim-install.sh

# 完全离线：复制配置、主题和内置的 LSP 客户端，不检查或安装依赖。
bash ~/Dotfiles/vim/vim-install.sh --config-only

# 删除当前用户目录中的 Vim 配置和本配置的 vim-lite 状态。
bash ~/Dotfiles/vim/vim-clean.sh
```

默认安装到当前用户目录：

```text
~/.vimrc
~/.vim/ui.vim
~/.vim/dashboard.vim
~/.vim/project.vim
~/.vim/tasks.vim
~/.vim/session.vim
~/.vim/tools.vim
~/.vim/clipboard.vim
~/.vim/tree.vim
~/.vim/tree-async.vim
~/.vim/tree-list.vim
~/.vim/buffers.vim
~/.vim/edit.vim
~/.vim/markdown.vim
~/.vim/markdown-structure.vim
~/.vim/markdown-preview.vim
~/.vim/markdown/
~/.vim/netrw-tools/
~/.vim/pins.vim
~/.vim/completion.vim
~/.vim/matchparen.vim
~/.vim/textobjects.vim
~/.vim/git.vim
~/.vim/terminal.vim
~/.vim/search.vim
~/.vim/search.sh
~/.vim/search.awk
~/.vim/search-preview.awk
~/.vim/lsp.vim
~/.vim/context.vim
~/.vim/vendor/vim-lsp/
~/.vim/colors/tokyonight-night.vim
~/.vim/colors/LICENSE.tokyonight
~/.vim/colors/README.md
```

系统软件支持 apt-get、dnf、yum、apk、pacman、zypper。仅此步骤可能联网和调用
`sudo`，不要用 `sudo` 执行整个脚本，否则会安装到 root 的用户目录。
缺失 Vim 且机器断网时，需要先用系统的离线软件包安装 Vim，或使用 `--config-only`。
有 Vim 但版本过旧、缺少必要功能时，也会尝试系统软件安装，并再次检查。

若要使用交互式文件查找和实时搜索，请安装 Bash、`fd`（或 `fdfind`）、`rg` 和 `fzf`。
流式结果处理需要 GNU awk（`gawk`），预览使用 head/tail/od。
选择 gawk 是为了让 NUL 分隔的稀疏结果立即送达；mawk 的输入缓冲可能等到扫描结束。
fzf 以 **0.29.0 及以上版本**为兼容基线；Vim 需要 `+terminal` 和 `+timers`。
`vim-install.sh` 只提示缺失的搜索工具，`--config-only` 不检查依赖。
Linux x86_64 和 ARM64 可在仓库根目录执行 `bash tools/install.sh`，再将
`~/.local/bin` 加入 `PATH`。内网用法见[离线工具包](../tools/README.md)。
也可通过系统软件源安装，例如 Debian/Ubuntu：

```bash
sudo apt install fd-find ripgrep fzf gawk
```

其他发行版安装对应的 fd、ripgrep、fzf 软件包，并确认命令位于 `PATH`。
不需要建立 `fd` 到 `fdfind` 的链接，也不需要安装 fzf.vim、bat 或 Python；
预览语法颜色由已有 gawk 提供。

已有同名文件在同目录暂存后原子替换，不保留永久备份；内容相同的普通文件跳过。
插件目录先暂存新版本，再临时移开旧目录；替换失败时恢复旧目录。
INT/TERM 中断会执行清理：目标尚未发布时恢复旧目录，已发布时报告临时旧副本的位置。
成功后清除临时旧副本，升级不会残留旧文件。符号链接本身会被替换，不会改写其目标。
安装成功后还会清理已停用模块及其专用资源；安装失败时保留这些旧副本。
如果恢复步骤也失败，脚本报告保留旧配置的位置。其他主题和旧插件
文件保留在原处；此配置清空 `packpath` 并关闭 `plugin` 脚本的自动加载，
所以已有的插件包不会自动加载。运行时仅加入 Vim 自带目录、本地主题所在目录和
随配置保存的 vim-lsp；新版 Vim 的内置 netrw 若以可选包提供，也会显式加入。
加载 netrw 时临时将 `packpath` 限定为 `$VIMRUNTIME`，完成后恢复，兼容新旧布局。
目录内容相同则跳过。安装不修改 Neovim、shell 或 tmux 配置。

个人参数放在 `~/.vim/settings.vim`，在主题和各模块之前加载；个人键位放在
`~/.vim/mappings.vim`，在默认映射之后加载。安装和重复升级均保留这两个文件。
可用 `g:vimrc_lite_settings_file`、`g:vimrc_lite_mappings_file` 指定其他位置，
或用 `g:vimrc_lite_local_config = 0` 关闭个人配置加载。
映射文件也可注册 `User VimrcLiteReady` 自动命令，在配置初次加载及重载完成后执行。

```vim
" ~/.vim/settings.vim：参数先于模块生效。
let g:vimrc_lite_buffer_slogans = []
let g:vimrc_lite_tree_ignore = ['.git/', 'build/', 'node_modules/']

" ~/.vim/mappings.vim：覆盖默认按键。
nnoremap <leader>u :VimHealth<CR>
```

`vim-clean.sh` 默认清理当前 `$HOME` 下的 `.vim`、`.vimrc`、`.gvimrc`、Vim 信息文件，
以及 `vim-lite` 状态目录。它会先显示清理目标并询问确认；可用 `--yes` 跳过确认，
用 `--target-dir DIR` 指定目标目录。不会卸载系统 Vim。

```bash
# 安装到指定用户目录，也便于试装。
bash ~/Dotfiles/vim/vim-install.sh --config-only --target-dir /tmp/vim-demo

# 不安装，直接试用仓库中的配置和主题。
vim -u ~/Dotfiles/vim/.vimrc

# 真彩色显示不正常时使用 256 色。
vim --cmd 'let g:vimrc_lite_truecolor = 0' -u ~/Dotfiles/vim/.vimrc

# 使用 TokyoNight 自带的深色背景。
vim --cmd 'let g:vimrc_lite_transparent = 0' -u ~/Dotfiles/vim/.vimrc
```

以下可选变量均在加载 vimrc 前设置；也可直接将赋值放在自己的 vimrc 顶部：

| 变量 | 默认值 | 含义 |
| --- | --- | --- |
| `g:vimrc_lite_truecolor` | `1` | 使用真彩色；设为 `0` 使用主题的静态 256 色 |
| `g:vimrc_lite_transparent` | `1` | 背景透明；设为 `0` 恢复原版背景 |
| `g:vimrc_lite_osc52` | 检测 SSH 环境 | 是否经 OSC 52 向终端发送复制内容；可手动设为 `0` 或 `1` |
| `g:vimrc_lite_clipboard_yank` | `1` | 未指定寄存器的 yank/删除/修改是否自动同步剪贴板，对应 Neovim 的 `clipboard=unnamedplus` |
| `g:vimrc_lite_dashboard` | `1` | 无参数交互启动时显示首页；设为 `0` 关闭自动显示 |
| `g:vimrc_lite_buffer_slogans` | 下方三句 | 顶部 buffer 栏右侧的自定义 slogan 列表；空列表不显示 |
| `g:vimrc_lite_persistent_undo` | `1` | 持久撤销；设为 `0` 不保存撤销记录 |
| `g:vimrc_lite_trim_on_save` | `1` | 保存代码时清除行尾空格和 Tab，可用同名 `b:` 变量单独覆盖 |
| `g:vimrc_lite_trim_filetypes` | `['python', 'c', 'cpp', 'cuda', 'vim', 'sh', 'rust']` | 自动清理的文件类型 |
| `g:vimrc_lite_search_fzf` | `1` | 工具可用时使用 fzf，设为 `0` 可直接使用简化搜索 |
| `g:vimrc_lite_search_max_results` | `10000` | 简化搜索最多保留的 quickfix 条目数 |
| `g:vimrc_lite_completion_max` | `100` | 自动单词和语义补全的候选上限，手动补全不受此上限影响 |
| `g:vimrc_lite_search_highlight` | `1` | 文本搜索预览的轻量语法高亮；设为 `0` 使用纯文本预览 |
| `g:vimrc_lite_search_ordinal` | `1` | 当前文件搜索的行尾序号；设为 `0` 隐藏 |
| `g:vimrc_lite_netrw_fast_listing` | `1` | 对已核对的 netrw 实现启用本地树批量列举；设为 `0` 回退原生列举 |
| `g:vimrc_lite_netrw_fast_tree` | `1` | 对已核对的 netrw 实现启用树批量渲染；设为 `0` 回退原生渲染 |
| `g:vimrc_lite_tree_async` | `1` | 已适配的本地树使用后台 Vim 列举大目录 |
| `g:vimrc_lite_tree_async_threshold` | `1000` | 根目录及已展开目录的总条目数达到此值时后台列举 |
| `g:vimrc_lite_tree_ignore` | `[]` | 按条目原始名称匹配 glob；以 `/` 结尾的模式仅隐藏目录 |
| `g:vimrc_lite_lsp` | `1` | 根据文件类型自动启动已安装的语言服务器；设为 `0` 禁用 LSP |
| `g:vimrc_lite_context` | `1` | 在底部状态栏文件名后显示当前类／函数名称 |
| `g:vimrc_lite_lsp_pyright_cmd` | `['pyright-langserver', '--stdio']` | Python 服务器的命令参数列表 |
| `g:vimrc_lite_lsp_clangd_cmd` | `['clangd', '--background-index']` | C/C++ 服务器的命令参数列表 |
| `g:vimrc_lite_lsp_rust_analyzer_cmd` | `['rust-analyzer']` | Rust 服务 |
| `g:vimrc_lite_lsp_marksman_cmd` | `['marksman', 'server']` | Markdown 服务 |
| `g:vimrc_lite_lsp_taplo_cmd` | `['taplo', 'lsp', 'stdio']` | TOML 服务 |
| `g:vimrc_lite_lsp_auto_completion` | `1` | 成员访问时自动请求语义补全，可用同名 `b:` 变量单独覆盖 |
| `g:vimrc_lite_lsp_diagnostics` | `1` | 新 buffer 默认显示诊断标记及下划线；设为 `0` 仅缓存诊断 |
| `g:vimrc_lite_lsp_request_timeout_ms` | `10000` | LSP 操作及手动语义补全的超时，单位毫秒 |

服务器命令设为 `[]` 可单独禁用，例如在 `~/.vim/settings.vim` 写入
`let g:vimrc_lite_lsp_marksman_cmd = []`。重载 vimrc 会更新函数、界面设置及命令，保留已有进程。
修改服务器命令后用 `:VimLspRestart` 应用到当前项目；全局 LSP 开关建议在启动前设置。

## 项目根与搜索范围

搜索、任务、终端、会话和语言服务共用 `VimLiteProjectRoot()` 的定位逻辑。
从当前普通文件所在目录向上寻找最近的项目标记；直接打开目录时从该目录开始，
特殊 buffer 使用当前工作目录。无标记时使用文件所在目录。
通用标记包含 Git/Hg/SVN、`pyproject.toml`、`CMakeLists.txt`、编译数据库、任务文件、
`Cargo.toml`、`rust-project.json`、`.marksman.toml`、`taplo.toml` 和 `.taplo.toml`。
各语言服务使用自己的标记列表，以识别同一仓库中的子工程。

`g:vimrc_lite_project_root` 可设为一个路径，或按用途指定路径的字典；
`b:vimrc_lite_project_root` 优先于全局配置，相对路径以当前文件所在目录为基准。
字典支持 `default`、`search`、`tasks`、`terminal`、`session`、`pyright`、`clangd`、
`rust-analyzer`、`marksman` 和 `taplo`。
也可用 `g:vimrc_lite_root_markers` 为指定用途配置标记列表。

```vim
" 搜索整个仓库，语言服务仍按子工程定位。
let g:vimrc_lite_root_markers = {'search': ['.git']}

" 显式限定一个项目的任务和搜索范围。
let b:vimrc_lite_project_root = '/path/to/project'
```

`VimHealth` 同时显示通用根、搜索根和任务根，`VimLspInfo` 显示实际语言服务根。

## 首页

直接运行 `vim`，首页恢复 Vim 自带的初始欢迎文字，并在标题下加入 slogan：
`Les annees heureuses sont des annees perdues.`
版本号和发行版的修改者信息跟随当前 Vim；文字使用普通正文样式，无菜单、图标、下划线、背景高亮或页脚，也不注册首页专用按键。
可通过原有 `<leader>ff`、`<leader>fp` 搜索，或用 `<leader>bn` 新建文件。

用 `:Dashboard` 可手动回到首页，已打开文件及未保存内容会保留。
关闭自动首页后，该命令仍可使用：

```bash
vim --cmd 'let g:vimrc_lite_dashboard = 0'
```

指定文件、目录、管道输入、会话（`-S`）或启动命令（`-c`、`+cmd`）时，
以及 Ex／批处理模式下，不自动显示首页。`--cmd` 仍可用于预设配置变量。
首页不进入普通 buffer 列表；离开后恢复编辑界面，关闭最后一个文件仍退出 Vim。
欢迎文字块以整个 Vim 界面的中心为锚点，打开、关闭或调整文件树时保持屏幕位置稳定。
调整终端大小时重新居中；首页区域不足时将文字限制在窗口内，窄窗口可横向滚动查看完整文字。

## 快捷键

编辑界面顶部常驻 buffer 栏，例如 `1:main.py  2:utils.py +  3:README.md`。
顶部和底部状态栏保留整条浅白色底与深色文字；顶部当前文件使用蓝色选中块，
右侧 slogan 与未聚焦窗口的状态文字使用较淡的深色。
文件树或工具面板获得焦点时，顶部仍标记对应的编辑文件。
`+` 表示未保存，`[RO]` 表示只读，`[term]` 表示终端；未命名文件显示
`[No Name]`。同名文件补充最短可区分的父目录。栏内编号是列表位置，与空格 `1`～`9`
对应；关闭文件后位置会重新编号，区别于 `:ls` / `:buffer` 使用的实际 buffer 编号。
顶部栏使用键盘切换，不提供鼠标点击操作。

文件较多时，顶部显示当前项附近的连续条目，`<` / `>` 表示两侧还有隐藏项；
长名称以 `~` 截断，切换时当前项保持可见。超过第 9 项可用 `H/L` 或 `<leader>bp`
切换。多个标签页时右侧显示 `Tab 当前页/总页数`，不足 40 列时优先显示 buffer。
首页单独显示时隐藏顶部栏，返回编辑界面后恢复；搜索临时 buffer 不进入列表。

编辑区、顶部栏、状态栏和浮窗沿用 TokyoNight 的蓝紫配色，普通行号与分隔线使用较低亮度，
保留当前行的下划线与粉色行号。状态栏区分文件编号、路径、语言服务与光标位置，
未聚焦窗口的文件名仍保持可读。工具面板隐藏行号、标尺和代码窗口的光标装饰，
标题、操作提示及留白保持一致；文档和诊断浮窗共用细圆角边框，双宽字符模式下使用 ASCII。
这些设置同时提供真彩色和静态 256 色，重新加载配置或主题时自动恢复。

当前配置预设以下三句 slogan，也可在 vimrc 顶部配置自己的列表，每个列表项是一句完整的文字：

```vim
let g:vimrc_lite_buffer_slogans = [
      \ 'Per aspera ad astra.',
      \ 'Les années heureuses sont les années perdues, on attend une souffrance pour travailler.',
      \ 'Seize the day.',
      \ ]
```

slogan 使用 buffer 标签和溢出标记之后的剩余空间，以斜体靠右显示；有 Tab 页码时放在
页码左侧，左侧留两列、右侧留一列。首次显示、新打开 buffer 或切换 buffer 时，
从能完整显示的句子中随机选择；有不同的可用句子时避开上一句，只有一条能放下时
继续显示那条。普通重绘、修改文件名或状态、调整窗口大小时，当前句子放得下就保留，
放不下时再选择合适的句子。没有合适的就隐藏，不截断；空间恢复后重新选择。
slogan 不会挤掉原本能显示的 buffer 标签。
中文等字符按显示列宽计算，`%` 按原文显示；空白、非字符串及含控制字符的条目会被忽略。
列表配置错误时不显示 slogan。运行中修改列表后在下一次顶部栏重绘时生效，也可执行
`:redrawtabline`（缺少此命令的旧 Vim 使用 `:redraw!`）。重新加载配置会保留仍有效的当前句子。

`<leader>` 是空格；表中未特别说明的按键用于普通模式。`H/L` 就是 `Shift-h/l`。

| 按键 | 功能 |
| --- | --- |
| `Ctrl-s` | 保存全部文件，支持普通、插入、可视模式 |
| `<leader>w` | 保存全部文件，支持普通、可视模式；适用于终端拦截 `Ctrl-s` 的情况 |
| `Ctrl-w` | 关闭当前 buffer；未保存时选择保存、放弃或取消 |
| `H/L`、`Alt-o/i` | 上一个／下一个 buffer |
| `<leader>bn` | 新建空 buffer |
| `<leader>bp` | 列出 buffer，然后输入编号或名称；支持 Tab 补全 |
| `<leader>1`～`9` | 跳到按 buffer 编号排序的第 1～9 个已列出 buffer |
| `<leader>bP` / `bC` | 复制文件绝对路径／全文；远端会话同时发送 OSC 52 |
| `"+p`、`"+P`、`"*p`、`"*P` | 远端会话或无系统剪贴板时退回粘贴未命名寄存器；插入模式为 `Ctrl-r +`/`*` |
| `<leader>bD` | 清空全文；可视模式下删除选区，保留复制寄存器 |
| `<leader>bw` | 删除行尾空白，保留视图和搜索记录，可撤销 |
| `[e` / `]e`、`Alt-↑` / `Alt-↓` | 上移／下移当前行或选区，支持次数，保持缩进和选择 |
| `ys{motion}{符号}`、`yss{符号}` | 包围动作范围或当前行，例如 `ysiw"` 给单词加双引号 |
| 可视模式 `S{符号}` | 包围字符或整行选区，不支持矩形选区 |
| `cs{旧}{新}`、`ds{旧}` | 替换或删除包围符，例如 `cs)]`、`ds"` |
| `<leader>hh` | 在 C/C++、CUDA 源文件和头文件之间切换 |
| `vaf` / `vif` | 选择当前函数整体／函数体 |
| `vac` / `vic` | 选择当前类整体／类体 |
| `vab` / `vib` | 选择当前条件、循环或异常控制块整体／内容 |
| `daf` / `yaf` / `cif` | 删除／复制函数整体，或修改函数体；同样支持 `ac/ic`、`ab/ib` |
| `gcc`、`gc{motion}` | 注释／取消注释当前行、动作范围或可视选区，可带计数；空行保持不变 |
| 可视模式 `<leader>=` | 输入分隔符并回车，对齐选中行。直接回车默认按 `=` 对齐 |
| `tn` / `tj` / `tk` / `to` | 新建／上一个／下一个／只留当前标签页 |
| `<leader>aN` / `an` | 在新标签页打开当前 buffer／新建空标签页 |
| `<leader>ah` / `al` / `ao` | 标签页左移／右移／只留当前 |
| `Ctrl-h/j/k/l` | 聚焦左／下／上／右侧 Vim 窗口，抵达边界后可进入相邻 tmux 窗格 |
| `Alt-h/j/k/l` | 仅切换 Vim 内部窗口 |
| `Ctrl-Up/Down` | 窗口高度减小／增大 2 行 |
| `Ctrl-Left/Right` | 窗口宽度减小／增大 2 列 |
| `<leader>v` / `<leader>e` | 垂直分屏／开关左侧内置文件浏览器 |
| 文件树内 `a` | 新建文件；名称以 `/` 结尾则新建目录；光标在目录上时建在该目录内 |
| 文件树内 `r` / `d` | 重命名／删除光标所在文件或目录，删除前确认 |
| 文件树内 `c` / `x` / `p` | 复制／剪切／粘贴，粘贴到光标所在目录或当前浏览目录 |
| 文件树内 `y` / `Y` | 复制文件名／相对树根的路径；远端会话同时发送 OSC 52 |
| 文件树内 `R` / `H` | 刷新列表／显示或隐藏点文件 |
| `<leader>ff` | 查找项目文件，优先使用 fd + fzf，否则用原生 `:find` |
| `<leader>fp` | 项目文本搜索，优先使用 rg + fzf，其次是异步 rg 和原生 `:vimgrep` |
| `]c` / `[c` | 跳转到下一个／上一个 Git hunk；支持未保存 buffer 和未跟踪文件 |
| `<leader>fr` | 查看最近文件，优先使用 fzf，否则使用 `:browse oldfiles` |
| `<leader>fw` | 搜索当前单词；可视模式搜索单行选区，初始内容按字面值匹配 |
| `<leader>fh` | 清除本次搜索高亮 |
| `<leader>pp` | 切换当前行的 pin；可视模式逐行反转所选各行 |
| `]p` / `[p` | 当前文件的下一个／上一个 pin，首尾循环；支持次数前缀 |
| `<leader>pc` / `pf` / `pa` | 清除当前行／当前文件／当前项目全部 pins |
| `[q` / `]q` | 上一个／下一个 quickfix 结果 |
| `<leader>xQ` / `xL` | 开关 quickfix／location list |
| `<leader>;` | 新标签页打开内置终端，使用 Vim 的 `shell` 设置，退出 shell 后关闭终端页 |
| `<leader>tt` | 显示／隐藏当前项目的可复用终端；终端输入模式下 `Ctrl-g` 隐藏 |
| `<leader>rn` | LSP 符号重命名 |
| `<leader>ca` / `cf` | LSP 代码操作／格式化；可视模式保留字符或整行选区 |
| `<leader>cs` / `cS` | 当前文件符号／查询当前项目的工作区符号 |
| `<leader>cd` / `ce` / `cl` | 当前文件诊断显示开关／当前行详情／当前文件诊断列表 |
| `[d` / `]d` | 上一个／下一个诊断，跳转后显示当前行详情浮窗；支持次数及循环 |
| `<leader>cD` / `ct` / `cm` | 声明／类型定义／实现 |
| `<leader>ck` | 手动签名帮助，标出当前参数 |
| `<leader>ci` | 查看 LSP 状态面板：当前文件生效的服务器、功能及未生效原因 |
| `<leader>rt` / `rx` | 选择并运行项目任务／停止正在运行的任务 |
| `<leader>rs` / `ro` | 查看任务状态／输出 |
| `<leader>ss` / `sl` | 保存／恢复当前项目的默认会话 |
| `<leader>?` / `ch` | 查看快捷键／环境检查 |
| 终端内双 `Esc`（LazyGit 除外） | 进入终端普通模式；按 `i` 返回输入 |
| `<leader>nh` / `<leader>q` | 查看消息历史／退出当前窗口；未保存时按 `s` 保存、`q` 放弃修改、`c` 或 `<Esc>` 取消 |
| `<leader>gg` | 在新标签页的内置终端中打开 LazyGit，退出后自动关闭该标签页 |
| 可视模式 `<` / `>` | 调整缩进后保留选区 |
| 帮助或 quickfix 窗口内 `q` | 关闭辅助窗口 |

文件树沿用 nvimtree/neotree 的按键习惯，通过 netrw 的 `g:Netrw_UserMaps` 注册，
操作后由 netrw 自动刷新。打开目录仍用 `<CR>`，返回上级用 `-`，`%` 新建文件、
`D` 删除、`gx` 用系统程序打开等 netrw 原生按键保持不变；`a`、`r`、`d`、`c`、
`x`、`p`、`R`、`H` 会覆盖 netrw 的同名默认行为。
文件树中 `Ctrl-h/j/k/l` 同样用于切换窗口，`Ctrl-l` 可返回右侧编辑窗口；刷新请按 `R`。

大目录以独立 Vim 进程列举文件和查询类型，不依赖 Python。主进程每批接收 256 项，
每次处理队列最多约 4 ms；收到完整快照后沿用 netrw 排序、隐藏及树形渲染。
首次打开时状态栏显示 `[tree: loading]`，期间仍能切窗；刷新保留旧列表直到快照就绪。
`VimTreeListStatus` 查看后台列举，`VimTreeListCancel` 取消；取消首次列举后按 `R` 重试。
关闭树会取消对应工作，重载配置会恢复尚未完成的列举。后台失败时提示并回退同步列举。
未识别的 netrw 实现、其他布局、大小／时间排序、动态列宽及特殊换行文件名沿用原路径。
`g:vimrc_lite_tree_ignore` 应用于已适配的本地列举，不改变磁盘内容；空列表显示完整条目。

Unix 本地树按名称／扩展名排序时，会为已核对完整函数体的 netrw 运行时启用批量列举，
减少重复文件属性查询和逐行写入。未知运行时、其他列表布局、大小／时间排序、
动态列宽及换行／回车文件名保留原生路径；不修改系统 netrw 文件。
本地树不会探测可选的 WebDAV/fetch/文本浏览器后端；这些程序在首次实际传输时
查找，避免 WSL 的 Windows PATH 或网络挂载拖慢开树。后端优先级与个人 netrw 命令设置保留。
可用 `let g:vimrc_lite_netrw_fast_listing = 0` 随时关闭加速，便于对照排查。
树布局中的自定义文件操作会区分字面 `@`、`*`、`=`、`|` 后缀与文件类型标记；
显示歧义或属性已变化时拒绝猜测目标，并提示使用明确路径或刷新。
这项保护不替代 netrw 原生按键或其他列表布局的路径处理。

首次按 `<leader>e` 打开文件树时，树根是当前文件所在目录；无名 buffer 使用 Vim
当前工作目录。文件树已打开时再次按 `<leader>e` 会关闭当前标签页的树，包括直接
`vim 目录` 打开的树。若树占用唯一窗口，优先返回有效的备用编辑 buffer，否则保留空窗口；
不会退出 Vim，也不会丢掉其他 buffer 中的未保存内容。
在文件树内按 `<leader>1`～`9`、`L`、`<A-o>/<A-i>` 或使用 `<leader>bn/bp`，
buffer 切换、新建及选择都在当前标签页的主编辑窗口执行，文件树保持展开。
没有编辑窗口时在树右侧创建一个；树内 `H` 仍用于显示／隐藏点文件。

具备 `+job` 和 `+timers` 时，文件树的复制粘贴在后台执行，期间可继续编辑。
`:VimTreeCopyStatus` 查看活动复制，`:VimTreeCopyCancel` 取消本次 Vim 中的所有活动复制。
取消或失败保留已复制的部分，并显示目标路径；已有目标会拒绝操作，执行期间新出现的
文件也不会覆盖。复制完成后刷新原文件树；在其他窗口编辑时延后到返回树窗口再刷新。
退出 Vim 后复制继续运行；若希望停止，请先取消并查看状态。不具备这些功能的 Vim
使用同步复制。剪切移动保持原有的重命名行为。

`Ctrl-w` 已用于关闭 buffer，原生窗口前缀被替换。窗口移动映射不会递归触发
关闭；其他操作可用 `:split`、`:wincmd =` 等命令。关闭 buffer 时保留分屏；
最后一个已列出的普通 buffer 关闭时退出 Vim。运行中的终端必须先退出 shell，
不会因这个快捷键直接杀死进程。

若终端拦截 `Ctrl-s` 导致暂停，可按 `Ctrl-q` 恢复，使用 `<leader>w` 或 `:wall` 保存。
如需启用该键，可自行在 shell 中运行 `stty -ixon`；安装脚本不修改流控。
Alt、Ctrl-方向键的传递取决于终端和 tmux 设置。

LazyGit 使用当前 Vim 工作目录；从项目目录启动 Vim，按空格后再按 `gg` 即可。
两个终端入口需要 Vim 支持 `+terminal` 和 `+timers`；LazyGit 还需要系统已有 `lazygit`。
缺失时只提示，不自动下载。
LazyGit 内 `Esc` 直接传给 LazyGit，不等待双击或切换 Vim 模式；按 `q` 退出，
不需要任何 Vim Git 插件。
从首页启动时，退出后回到原首页，不留下空 buffer；从文件启动时回到原编辑窗口。
若已切到其他窗口则保留当前焦点，已有文件和未保存内容不会被清理。
也可使用 `:VimGit` 或 `:VimTerminal [command]`；后者不带参数时使用 `shell` 设置，
带参数时直接运行指定程序，不解释 shell 管道或重定向。重载配置不会终止运行中的终端。

普通文件中的 `]c` / `[c` 默认比较当前 buffer 与 Git index，只跳转未暂存修改；当前
buffer 尚未保存时也会按内存内容计算。未跟踪且未被 ignore 的非空文件视为一个完整 hunk。
在 Vim diff 窗口中，这两个按键保留 Vim 自带的 diff 跳转行为。没有 hunk 或当前文件不在
Git 仓库中时只显示提示，不修改 buffer。

## Markdown 写作

新版目标、开发过程、实测结果和复测命令见 [MARKDOWN.md](MARKDOWN.md)。

```bash
vim -Nu ~/Dotfiles/vim/.vimrc ~/Dotfiles/vim/markdown/example.md
```

标题采用六级样式。一级和二级使用不同的蓝／紫底色，三级加下划线，四至六级用粗体、
斜体和低强调文字递减。阅读模式将标题的 `#` 显示为 `█ ▰ ◆ ▸ • ·`，光标行显示原始
标记。正文保留源码布局，标题样式通过 Vim 原生语法绘制。
代码围栏统一着色，默认不加载各语言的嵌套语法。

长段落软换行，`j/k` 按屏幕行移动，带计数的 `3j/3k` 按文件行移动。保持原始行宽、
Markdown 的两个尾随空格和原生撤销；不自动保存、重排表格或改写数学输入。
`Tab` 保留原有行为，常用结构通过显式模板插入。

以下映射只在 Markdown buffer 中启用，`<leader>` 默认是空格：

| 按键 | 操作 |
| --- | --- |
| `Space m r` | 阅读／源码切换，同一文档的窗口同步 |
| `[h` / `]h` | 上／下一个标题，支持计数，识别 ATX 与 Setext 标题 |
| `Space m o` | 标题目录，Enter 跳转，q 关闭；修改后的旧目录需重新打开 |
| `Space m x` | 切换任务，支持选区；代码、属性和注释受到保护 |
| `Space m t` | 显式对齐当前表格，支持中文宽度、转义竖线、行内代码与列对齐 |
| `Space m l` | 打开行内链接、本地文件、标题锚点，支持百分号编码与括号路径 |
| `Space m c` | 插入／更新带标记的文内目录，默认最多三级 |
| `Space m z` | 折叠／展开当前章节，使用原生手动折叠 |
| `Space m f` | 专注模式，离开窗口归还行号、光标线和标记栏 |
| `Space m i` | 显示模板用法 |
| 选区 `Space m b/i/c` | 粗体／斜体／行内代码，支持中文字符和多行选区 |
| `Space m p` / `Space m s` | 启动／停止离线浏览器预览 |
| `Space m h` | 简短帮助；`:VimKeys Markdown` 查询实际映射 |

Enter 延续无序列表、有序列表、任务和引用；新任务始终未勾选，空条目 Enter 退出。
代码块和 front matter 中保持原生 Enter，补全菜单选中项用 Enter 确认，未选中时换行。
原生粘贴不经过逐行续写。表格整理上限为 500 行、40 列，输入与输出各不超过 64 KiB，
超限提示并保持内容。
选区包装支持字符与整行选择；块选择保留源码并提示改用字符或整行选择。

```vim
" 直接输入命令，不绑定 Tab，也不在普通输入中自动替换文字。
VimMarkdownInsert code python
VimMarkdownInsert table 3 4
VimMarkdownInsert math
VimMarkdownInsert image
VimMarkdownInsert note
VimMarkdownInsert mermaid
VimMarkdownInsert plantuml
```

结构索引在编辑空闲后按约 3 ms 分批处理，同一段状态重新一致后复用后续索引。
输入期间暂停后台扫描；回车通常只查看缓存或一个最多 32 行的检查点区间。
少量分散修改会额外验证至多三个前置检查点，确认块状态相同后复用中间内容。
新打开的长文档尚未索引到光标位置时，保留原生回车，避免错误改写或同步扫描全文；
标题命令会等待索引，等待期间继续编辑或移动光标会取消旧跳转。
超过现有大文件阈值（默认 1 MiB）的文件沿用 text 快速模式。
Markdown 超过 10 万行时同样使用快速模式，阈值由
`g:vimrc_lite_markdown_large_file_lines` 调整。

高亮默认只检查每行前 512 字节、向前同步最多 120 行。超长行后部和直接跳入长代码块
深处时可能仅保留基础着色；编辑代码保护使用独立结构索引，不依赖高亮判断。
出现超过 8192 字节的单行时，当前文档自动使用基础配色和横向滚动，避免长行语法与
软换行阻塞编辑；长行缩短后恢复高亮和软换行。
阈值由 `g:vimrc_lite_markdown_long_line_bytes` 调整，0 关闭此保护。
自动括号高亮跳过超过 8192 字节的单行，原生 `%` 跳转仍可使用；全局阈值由
`g:vimrc_lite_matchparen_max_bytes` 调整，0 恢复不限制。自动单词补全跳过超过 1024 字节的
输入前缀，避免正则长度错误；普通前缀仍可补全完整的超长候选。

浏览器预览需要 `python3` 与 Vim `+job +channel +timers`，无需 pip、Node 或联网。
一级标题使用大号横幅，二级使用带侧边线的色块，三至六级通过细线、字号和字重区分。
包含表格、任务、代码高亮、提示块、相对图片和 KaTeX 公式；Mermaid／PlantUML 保留源码。
未保存文本在暂停输入约 250 ms 后合并同步，快照分批捕获，旧快照会被新编辑取消；
移动光标不发请求，浏览器的「Follow edits」定位到最近同步的编辑位置。
原始 HTML 按文字显示，图片仅提供文档目录内的资源。

`:VimMarkdownPreview!` 只显示 URL，适合 SSH 端口转发；例如随机端口为 45678：

```bash
ssh -N -L 45678:127.0.0.1:45678 your-host
```

在本地浏览器打开完整 URL（含随机令牌）。预览只监听 `127.0.0.1`，一个 Vim 实例一次
预览一篇文档；重启命令切换文档，关闭源 buffer、重载配置或退出会停止服务。
数学和预览渲染库的固定版本、来源与校验见 [SOURCE.md](markdown/vendor/SOURCE.md)。

可在个人 `~/.vim/settings.vim` 调整：

```vim
let g:vimrc_lite_markdown = 1
let g:vimrc_lite_markdown_render = 1
let g:vimrc_lite_markdown_lists = 1
let g:vimrc_lite_markdown_synmaxcol = 512
let g:vimrc_lite_markdown_browser = ['firefox', '--new-tab']
```

## 编辑与保存

选中多行后按 `Space =`，直接回车对齐等号，也可输入 `=>`、`:`、`|` 等再回车。
`:%VimAlign =>` 对齐整篇文件。按字面量匹配每行第一个分隔符，不解析正则或代码语法。
只调整分隔符前的空白，按中文和 Tab 的实际显示宽度补齐，最长左侧后留一个空格。
缺少分隔符或左侧为空的行保持原样。按一次 `u` 可撤销整次对齐。

包围符支持圆括号、方括号、花括号、尖括号、单双引号和反引号。
左右括号都表示同一对，保留内部空白。输入 `ysiw)` 可把 `foo` 改成 `(foo)`，
再按 `cs)]` 得到 `[foo]`，按 `ds]` 恢复 `foo`。选符号时按 Esc 取消。
移行操作不重新缩进；终端无法区分 Alt 和方向键时可直接使用 `[e` / `]e`。

普通保存和保存全部都会在写入前按文件类型清理行尾空格及 Tab。跳过 Markdown、
大文件、二进制、只读及特殊 buffer。要只手动清理，在 `~/.vim/settings.vim` 中写
`let g:vimrc_lite_trim_on_save = 0`，仍可按 `<leader>bw`。
临时保留当前文件的行尾空白可执行 `:let b:vimrc_lite_trim_on_save = 0`。

## Python / C++ 工作流

- Python/C/C++/CUDA 使用 4 空格缩进，Makefile 保留 Tab。
- Python/C/C++/CUDA 默认手动折叠，避免打开或跳转时计算全文折叠。
  可用 `zf` 创建折叠；需要自动折叠时，在当前窗口执行 `:setlocal foldmethod=indent`
  （Python）或 `:setlocal foldmethod=syntax`（C/C++/CUDA）。
- 插入模式输入至少两个字符后，分批扫描当前及其他已加载的普通文件 buffer，
  自动菜单最多显示 100 个候选；继续输入会用新前缀重新查找，不局限于前 100 个词。
  超长候选仅缩短菜单显示标签，选中后仍插入完整单词；长行分片扫描以保持输入响应。
  用 `Ctrl-n/p` 浏览、回车确认选中的项；未选中候选时回车正常换行，`Ctrl-e` 取消菜单。
  菜单关闭时 `Ctrl-n/p` 仍执行
  原生 `.,w,b` 完整扫描，可能在巨型 buffer 上耗时较长；`Ctrl-x Ctrl-f` 补全路径。
  连接 LSP 后仍可用 `Ctrl-x Ctrl-o` 手动进行语义补全。大文件模式不自动弹出菜单。
- 注释切换读取当前文件类型的 `commentstring`，无需插件；空行不会插入注释符号。
- 原生 `%` 匹配括号，`i{`/`a{` 等选择括号内容；`af`/`if`、`ac`/`ic` 和
  `ab`/`ib` 在 Python、C/C++/CUDA 中按缩进或大括号选择函数、类和常见控制块。
  支持可视选择及 `d/y/c` 等操作符，例如 `yaf`、`dic`、`cab`；未找到结构时取消操作。
- 已有 tags 文件时使用 `Ctrl-]` 和 `Ctrl-t`；配置不自动生成索引。
- `<leader>hh` 或 `:VimSwitchSourceHeader` 优先请求已运行的 clangd。没有服务或未返回
  可读文件时，先查同目录，再查项目的 `include/`、`src/` 和根目录，最后递归找同名文件。
  多个同名文件时打开首个匹配项；只打开已有文件，未保存的编辑保留在原 buffer。
- 构建使用项目自己的命令或 `:make`，不默认指定 C++ 标准或自动运行代码。

首次读取大小 ≥ 1 MiB 的文件时，自动使用纯文本轻量模式，关闭语法高亮和自动折叠，
不向 LSP 发送文件全文；仍可正常编辑、保存和定位。普通文件保留高亮、缩进及 LSP。
可在加载配置前设置 `g:vimrc_lite_large_file_bytes` 调整字节阈值，`0` 表示关闭此策略。

## 极简 LSP

客户端为 [prabirshrestha/vim-lsp](https://github.com/prabirshrestha/vim-lsp)，
固定提交 `bbffa60cb08a6a2d67e2086a89699ab00a084fe9`。运行文件及许可证随配置保存，
来源、校验值和人工升级步骤见 [vendor/vim-lsp/SOURCE.md](vendor/vim-lsp/SOURCE.md)。
安装和 Vim 启动时均不下载或更新插件。

Vim 需要 `+job`、`+channel`、`+timers`、`+lambda` 和 JSON 编解码函数。
不需要 Vim 的 `+python3`、`+lua`，也不需要自动补全或服务器安装管理插件。
基础配置继续面向 Vim 8/9；LSP 缺少必要功能时自动跳过，可用 `:VimLspStatus` 查看原因。

### 安装服务器与使用

服务器不包含在配置中。请先按各自文档安装
[Pyright](https://github.com/microsoft/pyright/blob/main/docs/installation.md)
和 [clangd](https://clangd.llvm.org/installation)，确保命令在 `PATH` 中。
例如，在具备 Node.js/npm 的环境安装 Pyright：

```bash
npm install -g pyright
```

clangd 可通过系统包管理器或其官方发行包安装。离线机器应提前准备好服务器和
所需运行环境；仅复制本配置不会带入 Node.js 或 clangd。

| 文件类型 | 可选服务 | 自动触发语义补全的运算符 |
|---|---|---|
| Python | Pyright | `.` |
| C | clangd | `.`、`->` |
| C++、CUDA | clangd | `.`、`->`、`::` |
| Rust | rust-analyzer | `.`、`::` |
| Markdown | Marksman | 手动补全 |
| TOML | Taplo | 手动补全 |

服务只在打开匹配的普通文件时启动。未安装对应命令时，单词补全、Markdown 写作工具
和对齐仍可用。离线部署请提前备好所需的可执行文件、项目依赖和本地缓存。
若未设置 `CARGO_NET_OFFLINE`，只给 rust-analyzer 子进程设置 `CARGO_NET_OFFLINE=true`。
Taplo 的远程 schema 目录默认为空。项目显式引用的远程资源仍需自行准备本地副本。

服务器连接后，在对应文件中可使用以下按键，具体能力见 `:VimLspInfo`。

| 按键 | 功能 |
| --- | --- |
| `gd` | 单个定义直接跳转；多个目标进入 quickfix 选择与预览 |
| `gr` | 在底部 quickfix 选择引用；移动选中行时上方立即预览，回车确认并关闭列表 |
| `K` | 查看类型和文档；同一位置再按一次进入可滚动、可搜索的文档窗口 |
| `Ctrl-x Ctrl-o` | 插入模式手动语义补全，使用 Vim 原生补全菜单 |
| `Ctrl-o` | 使用原生跳转记录返回 |

引用列表中用 `j` / `k`、方向键或其他普通移动按键选择，上方原代码窗口即时显示
对应位置，焦点保留在列表中；`Enter` 确认并收起列表，`q` / `Esc` 取消并回到调用位置。
预览保留未保存内容，不加入跳转记录；确认后可用 `Ctrl-o` 返回调用位置。
引用、实现、符号与多目标定义使用同一选择流程；普通搜索和任务 quickfix 保留原行为。
列表仍复用 `[q`、`]q`、`<leader>xQ`。第一次 `K` 保持代码窗口焦点；第二次 `K`
复用文档内容，不重复请求。文档窗口中可搜索、滚动，`q` / `Esc` 返回代码。
较旧 Vim 使用普通预览窗口，同样支持第二次 `K` 进入阅读。

Vim 8.0.1493 及以上在成员运算符后停顿 60 毫秒会异步请求补全，跳过数字小数点和
语法高亮识别出的注释、字符串。继续输入、切换位置或离开插入模式会丢弃过期结果。
在 `~/.vim/settings.vim` 写 `let g:vimrc_lite_lsp_auto_completion = 0` 可关闭自动触发。
普通输入仍按前缀补全单词。`Ctrl-x Ctrl-o` 手动语义补全优先占用菜单，按服务器排序，
支持浮窗和 `CompleteChanged` 的 Vim 会在选中候选后显示详情并按需解析文档。
取消或失效的候选不会应用附加编辑。
默认诊断只显示 sign 与下划线，普通光标移动不弹窗或在消息栏提示；
`[d` / `]d` 跳转后立即显示当前行详情，`<leader>ce` 也可手动打开。
浮窗采用细圆角边框，边框统一使用主题色，仅内部的严重程度与来源标题按严重程度着色。
优先位于目标行上方，空间不足时放到下方，保持在当前代码窗口内且不覆盖目标行。
同一行多条诊断优先展示当前跳转位置，
其余按严重程度排序；长消息自动换行，溢出时可将鼠标移到浮窗上滚动。
诊断浮窗显示期间临时启用普通模式鼠标，关闭后恢复原设置。
移动光标、修改文本、进入插入模式、切换窗口或按 `Esc` 会关闭浮窗。
不支持浮窗时，跳转只在消息栏显示摘要；`ce` 使用普通预览窗口。
插入模式保留已有标记，退出插入模式后刷新。`<leader>cd` 只切换当前文件的显示，
保留缓存及诊断跳转；`cl` 在当前窗口 location list 中选择诊断。
`:VimLspDiagnosticList!` 列出当前项目的诊断，采用 quickfix 预览和确认流程。
自动签名提示、符号高亮、语义高亮、内嵌提示及 LSP 折叠仍关闭；`ck` 手动查看签名。

`<leader>rn` 支持服务器的重命名准备检查及默认名称；`ca` 显示代码操作，
优先项与不可用原因清晰标明，并支持按需解析操作；`cf` 格式化全文或字符／整行选区。
块选区会明确提示不支持。所有入口检查服务器能力，例如 Pyright 不提供格式化时会提示。
跨文件编辑先检查所有文件的范围、版本和可编辑状态，失败时整体拒绝；每个文件可一次撤销。
文件创建、重命名和删除类 WorkspaceEdit 会整体拒绝。不自动格式化、保存或打开编辑结果列表。
延迟响应限定发起的文件、窗口、位置和版本；过期请求被取消，默认 10 秒超时。
常用原生 `:LspDefinition` / `References` / `Hover` / `Rename` / `CodeAction` / 格式化及
符号命令也使用上述流程；其余上游命令保持原实现。

没有服务器时，保留原生按键与基础编辑；首页、帮助和终端不会启动服务器。
缺失客户端或服务器时不弹出阻塞提示。`:VimLspStatus` 显示启用情况、
缺失依赖、命令列表、项目根目录和服务器状态；启动失败后也可用它检查。
右下角分别显示文件类型与已就绪的 LSP，例如 `[lang: python] [lsp: pyright]`、
`[lang: cpp] [lsp: clangd]`。启动、分析或索引期间隐藏 LSP 栏目，完成后自动出现；
缺少程序、启动失败、禁用、大文件模式或没有适用服务器时也隐藏该栏目。
不显示动画、图标或状态文字。clangd 的解析状态按文件 URI 区分，分屏分别判断。
状态由服务器通知和窗口事件更新，没有周期性计时器；状态栏绘制只读取缓存。
LSP 栏目出现表示客户端已连接且没有正在报告的工作，不代表代码没有错误。
进度使用标准 LSP `$/progress`，也兼容 Pyright 的旧进度通知；
clangd 文件状态采用其 [协议扩展](https://clangd.llvm.org/extensions#file-status)。
`:VimLspInfo` / `<leader>ci` 打开状态面板，优先列出当前文件生效的服务器
（`ACTIVE`），并区分正在运行但未用于当前文件的服务器（`RUNNING`）和未就绪的
服务器（`INACTIVE`）。面板显示源文件、文件类型、客户端加载情况、诊断开关、
服务器命令及可执行文件路径、项目根目录和服务器支持的功能。
未生效时显示原因，包括文件类型不匹配、大文件模式、缺少命令、启动失败和全局禁用。
服务器支持的功能、当前文件诊断显示和待处理请求分别展示。
按 `r` 刷新打开面板时的源文件状态，`q` / `Esc` 关闭并返回原窗口。
在另一文件中再次打开时复用当前标签页的面板并切换查询目标。
正常安装脚本仅提示缺失的默认服务器命令；`--config-only` 不检查依赖。

命令可指定绝对路径或版本化名称，参数分开填写，不写成 shell 命令字符串：

```vim
" 放在 vimrc 顶部，或在加载配置前通过 --cmd 设置。
let g:vimrc_lite_lsp_pyright_cmd = ['/opt/node/bin/pyright-langserver', '--stdio']
let g:vimrc_lite_lsp_clangd_cmd = ['/usr/bin/clangd-18', '--background-index']
```

```bash
# 禁用 LSP，保留其余配置。
vim --cmd 'let g:vimrc_lite_lsp = 0'
```

### 项目根目录与环境

同一 Vim 可打开多个项目，以服务器种类和规范化根目录分别创建实例。
同一项目的文件复用进程，不向其他项目广播文档；列表中的临时预览不会启动新项目实例，
确认目标后才按正常文件处理。Python 解释器和虚拟环境由各项目的 Pyright 配置决定。
`:VimLspStop` 停止当前项目，切换文件或重载不会重新启动；`:VimLspStart` 手动启动，
`:VimLspRestart` 重启当前项目并应用新命令配置。服务器退出后等待手动启动，避免反复重启。
LSP 不改变 Vim 的 `:pwd`，搜索模块也继续使用自己的项目定位规则。

- Python：从当前文件目录向上找最近的 `pyrightconfig.json`、`pyproject.toml`、
  `setup.py`、`setup.cfg` 或 `.git`。
- C/C++：找最近的 `.clangd`、`compile_commands.json`、`CMakeLists.txt`、
  `Makefile` 或 `.git`。
- Rust 使用 `Cargo.toml`、`rust-project.json` 或 `.git`。
- Markdown 使用 `.marksman.toml` 或 `.git`。
- TOML 使用 `taplo.toml`、`.taplo.toml`、`Cargo.toml`、`pyproject.toml` 或 `.git`。
- 找不到标记时，使用当前文件所在目录。

Python 沿用启动 Vim 时的环境和项目配置。可在激活虚拟环境后启动 Vim；
若使用项目目录下的 `.venv`，也可在项目已有的 `pyrightconfig.json` 中合并：

```json
{
  "venvPath": ".",
  "venv": ".venv"
}
```

这两个路径设置相对于配置文件；也可放在 `pyproject.toml` 的 `[tool.pyright]`
中。详见 [Pyright 配置文档](https://github.com/microsoft/pyright/blob/main/docs/configuration.md)。
配置不自动创建虚拟环境，也不改写项目文件。

clangd 需要正确的头文件路径、宏和编译选项。使用 CMake 的 Makefile/Ninja 生成器时，
可由项目生成编译数据库：

```bash
cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
```

若数据库保存在 `build/compile_commands.json`，可在项目根目录的 `.clangd` 中配置：

```yaml
CompileFlags:
  CompilationDatabase: build
```

详见 [clangd 编译数据库设置](https://clangd.llvm.org/config#compilationdatabase)。
本配置不执行构建，不生成数据库，也不硬编码 C++ 标准。未配置编译参数时，
clangd 的跨文件跳转和补全可能不完整。也可以运行下文示例中的 `:VimTask configure`。

### Unicode 位置兼容

固定客户端额外包含有记录的 UTF-16 本地补丁，修复 emoji 等非 BMP 字符后的请求、
增量同步、跳转及补全编辑错位；组合音标、变体选择符和零宽连接符也分别计数。
原有预期失败已转为正常回归，并使用真实 clangd/Pyright 验证含这些字符的请求。
补丁范围、回退实现及升级注意事项见 [SOURCE.md](vendor/vim-lsp/SOURCE.md)。

## 状态栏函数／类上下文

Python、C/C++ 文件默认在底部状态栏文件名后显示当前类／函数名称，使用现有
Pyright／clangd 的层级符号范围。例如 `main.py:Parser:parse`；嵌套函数显示为
`main.py:Parser:parse:nested`。每个分屏跟随自己的光标，从外到内显示作用域。
全局函数只追加函数名，类内尚未进入函数时只追加类名，作用域外不追加名称。
类、结构体、函数、方法和构造函数参与显示；`if`、循环和普通变量不参与。

名称直接取自语言服务器，不扫描或拼接源码签名，也不绘制顶部浮窗。
状态栏沿用 Vim 原生的更新与窄窗口截断；可用 `:VimContextToggle` 开关。
宽度不足 60 列的分屏省略语言／服务器标签，优先保留文件名、作用域和光标位置。
原浮窗的 `g:vimrc_lite_context_max_lines` 已不再使用。

符号缓存由同一文件的分屏共享，状态栏只读取缓存；移动和滚动不发送请求或启动
上下文更新计时器。编辑后立即隐藏过期名称，停止输入约 150 ms 后异步刷新。
符号转换分批执行，每批约 4 ms，期间可继续输入；完成前不显示部分结果。
名称不变的区间直接复用，只有跨作用域时才二分查询；UTF-16 列转换只在边界行进行。
语言服务器未就绪、不支持完整符号范围、文件处于大文件模式或 Vim 缺少计时器时
不显示。文件树、终端和帮助窗口也不显示。
仅依赖已有 LSP，不增加解析器或下载步骤。服务器已运行时升级配置，需
`:VimLspRestart` 或重新打开 Vim，让新的层级符号能力参与服务器初始化。

## 文件和文本搜索

当前文件使用原生 `/`、`?`、`*`、`#` 搜索，`n` / `N` 跳到下一处／上一处。
光标位于匹配文字内时，行尾显示 `[当前序号/全文匹配数]`，例如 `[3/12]`；
同一行的多个匹配分别计数。序号从文件开头计算，与搜索方向无关。
标记只用于显示，不改动文件；移出匹配、进入插入模式或用 `<leader>fh` /
`:nohlsearch` 清除高亮后隐藏。Vim 9.0.0121+ 使用虚拟文字；Vim 8.2 使用锚定行尾的
无边框弹窗。需要 `+textprop`、计时器和 `searchcount()`，旧版还需要 `+popupwin`；
缺少这些功能时保留原生搜索。
计数最多用时 20 毫秒，未能完整统计时隐藏标记，避免显示不准确的序号。

项目搜索使用[搜索范围](#项目根与搜索范围)中指定的根目录，Vim 的 `:pwd` 保持不变。
`:VimHealth` 显示文件查找和文本搜索分别使用的工具。

### 简化搜索

缺少交互工具或关闭 fzf 时，按键不变。文件查找输入文件名后回车，Tab 可补全；
最近文件使用 `:browse oldfiles`。文本搜索有两种工作方式。

- 有 rg 和 Vim 作业支持时，`fp` 输入正则后回车，`fw` 直接按字面值搜索当前词或单行选区。
  后台执行 rg，结果显示在 quickfix。启动下一次搜索会取消上一次请求，
  也可执行 `:VimSearchStop`。例如 `:VimSearch TODO`。超出条目上限时标题标记截断。
- 没有 rg 或作业支持时使用同步 `:vimgrep`，输入 Vim 正则。文件范围遵循 Vim 的
  通配符规则，不读取 Git 忽略列表。大型项目建议安装 rg。

使用 `[q` / `]q` 跳转结果，`<leader>xQ` 开关 quickfix。

### fzf 交互搜索

- `ff`：优先用 `fd`，否则使用 `fdfind`；默认排除隐藏文件，遵守 ignore 规则。
  fzf 按文件路径进行智能大小写的模糊筛选，支持用空格分隔多个查询词（例如
  `src main.py`），也可以直接输入带 `/` 的路径；默认不显示预览。
  支持 `--scheme=path` 的版本使用路径评分，旧版使用默认模糊评分，结果排序可能不同。
- `fp`：直接输入 **ripgrep 正则**，输入后立即刷新结果。小写查询忽略大小写，
  包含大写则区分大小写。包含隐藏文件、排除 `.git`，遵守 ignore 规则；搜索所有文本
  文件，不再限于 Python/C++，也不再询问 glob。空查询不扫描文件。
  预览中的匹配文字使用与 `/` 搜索相同的黄色背景。打开结果后同步为 Vim 原生搜索，
  高亮文件内的匹配，可用 `n` / `N` 继续跳转，`<leader>fh` 清除高亮；取消不改变原搜索。
  常用正则直接转换；Vim 不支持或语义不同的正则按所选文件中实际命中的文字高亮。
- `fr`：从 Vim 的 viminfo 最近文件记录中按新近顺序列出文件，支持模糊筛选，只显示文件列表；
  文件已被删除时仍会显示路径，但选择后会给出提示。
- `.gitignore`、`.ignore` 等由 fd/rg 按各自的原生规则处理；不再硬编码排除 `build`
  等目录，需要排除的生成文件应写入项目 ignore 文件。搜索读取磁盘内容。

fzf 在居中终端弹窗中运行，宽约 90%、高约 80%，沿用 TokyoNight 配色与透明设置。
不支持终端弹窗的 Vim 使用底部分屏。
搜索启动时初始化内置终端的字符集，避免分段读取 UTF-8 时中文或光标符号偶发显示成 `�`。
`fp` 在预览中居中显示命中行及其上下文；宽屏在右侧、窄屏在下方显示。
前文行数按预览区域的实际高度调整，文件开头不足的部分补空白。
支持 `resize` 事件的 fzf 缩放终端后自动重算；旧版重新打开搜索后使用新尺寸。
默认使用 TokyoNight 语法颜色，区分关键字、类型、函数、字符串、注释和数字。
支持 Python、C/C++/CUDA、JavaScript/TypeScript、Shell、Vimscript、JSON 和 YAML；
其他文件只突出搜索匹配。语法上色复用已有 gawk 进程，匹配高亮由 rg 对受限片段处理，
沿用结果列表的正则和大小写规则，不启动额外的编辑器。
只解析当前预览片段，不向前扫描整个文件；片段起点之前的多行字符串或注释状态
无法还原，因此颜色可能与完整编辑器略有差异。
上色开关可用 `g:vimrc_lite_search_highlight` 设置；实测对照见
[PERFORMANCE.md](PERFORMANCE.md)。
预览输入最多 64 KiB、显示最多 200 行，每行最多 500 字节（不切断 UTF-8 字符）；
超过限制时显示截断提示。命中行带标记和颜色，可在片段内翻页，回车查看完整内容。
文本搜索携带行首字节偏移，预览最多向前取 32 KiB，随后读取不超过 64 KiB 的窗口；
预览深处的匹配无需从文件开头扫描。
UTF-16 文件显示命中摘要，并在系统提供 iconv 时解码受限的文件开头；
命中位于受限范围内时正常居中，超出范围时显示提示。跳转仍使用搜索返回的行列。
fzf 0.29.x–0.30.x 不支持自动预览布局，固定在下方显示预览。

| 搜索界面按键 | 功能 |
| --- | --- |
| 直接输入 | 模糊筛选文件／刷新文本搜索 |
| `Ctrl-j/k`、方向键 | 下一个／上一个结果 |
| `Ctrl-n/p` | 下一条／上一条查询历史 |
| `Ctrl-u/d` | `fp` 预览上翻／下翻半页 |
| `Tab` / `Shift-Tab` | 选择／取消选择结果并移动光标 |
| `Enter` | 打开当前结果；选中多条时将所选结果导入 quickfix |
| `Ctrl-q` | 将所选结果（没有多选时为当前结果）导入 quickfix |
| `Esc`、`Ctrl-c` | 取消并返回原窗口 |

这里采用 fzf 的单一输入模式，没有 Telescope 的普通／插入模式切换。
搜索期间将终端按键序列的等待上限设为 30 ms；确认单次 `Esc` 后直接发送取消指令，
避免 Vim 与 fzf 叠加等待。搜索结束或配置重载时恢复原设置，普通映射的等待时间不变。
无匹配时保持空列表；无效正则显示错误，可以继续编辑查询。取消搜索不丢弃未保存内容，
也不清空原有 quickfix。普通单项选择直接打开文件；导入 quickfix 后用 `[q`、`]q`
逐项跳转，`<leader>xQ` 开关列表。导入会创建新的 quickfix 历史，不覆盖之前的列表。
`<leader>fw` 自动填入当前单词或单行选区，转义正则符号；仍可修改查询为其他正则。
多行选区会提示缩小到单行，搜索读取磁盘内容。
Esc 先向搜索终端发送 Ctrl-C；100 毫秒后作业仍未退出时，向本次搜索作业发送 SIGTERM，
避免卡住的工具探测无限等待。仍待退出与通道关闭后清理，取消后不再打开迟到的选择结果。
文件名及查询中的空格、中文、引号和 shell 特殊字符会作为数据处理。

## 行级 pin

`<leader>pp`（空格 `pp`）切换当前行的 pin；可视模式下，所选各行独立切换，
已有 pin 的行取消，没有 pin 的行添加。字符、整行和块选区都按涉及的整行处理。
也可用 `:VimPinToggle` 或 `:2,5VimPinToggle` 操作指定行。

`]p` / `[p` 按行号跳到当前文件的下一个／上一个 pin，多个 pins 首尾循环。
只有一个 pin 时，从其他行跳过去，已经在该行则保持光标和视图不动；没有 pin 时不动。
`3]p` 等次数前缀和 `:3VimPinNext` / `:3VimPinPrev` 均可使用。
跳转落在首个非空白字符，并展开目标位置的折叠，不改变原生搜索或复制寄存器。

`<leader>pc` / `:VimPinClear` 清除当前行，`<leader>pf` / `:VimPinClearFile`
清除当前文件，`<leader>pa` / `:VimPinClearProject` 清除当前项目，包括未打开文件
和暂时无法定位的记录。项目范围沿用现有项目定位规则；不影响其他项目。

pin 的亮薄荷青背景覆盖整行已有文字，包括缩进、注释及行尾空白，不铺满窗口右侧空白。
空行可以设置 pin 并参与跳转，但没有文字背景可显示。选区使用热粉紫，搜索沿用原有配色；
选区和搜索优先显示，取消后仍显示 pin。同一文件在多个窗口中的 pin 同步更新。

pin 随上方插删行移动；替换该行文字仍保留 pin。删除整行时 pin 消失，撤销删行时恢复。
显式清除的 pin 不会被代码撤销重新带回。设置 pin 不修改文件正文，也不使文件变为 modified。

默认永久保存，状态位于 `${XDG_STATE_HOME:-~/.local/state}/vim-lite/pins/`，
按项目根路径的 SHA-256 分开保存 JSON，不在项目目录创建文件，也不执行状态内容。
标记和清除立即保存；代码编辑先更新内存位置，成功保存文件后更新持久定位。
放弃未保存的编辑不会改写已有记录的磁盘位置；未保存新增内容若无法在重开后定位，保留待定位记录。

重开文件时，内容未变则恢复原行号；外部修改后按行文本和前后上下文重新定位。
重复内容无法消歧或原文字已不存在时，提示待定位并保留记录，不直接标记旧行号上的其他代码。
状态损坏或写入失败时显示提示；损坏的 JSON 不被覆盖，当前进程中的 pin 操作仍可使用。

需要 Vim 8.2/9 的 `+textprop`、buffer listener、JSON 和 SHA-256 支持。
早期 Vim 仍能正常加载配置，使用 pin 命令时提示缺少支持；无名 buffer 需先保存，
终端、帮助和列表等特殊 buffer 不支持设置 pin。

## 撤销、任务与会话

普通文件默认启用持久撤销。保存文件后，退出再打开仍能使用 `u`、`Ctrl-r`、
`:earlier` 和 `:later`；记录存放于 `$XDG_STATE_HOME/vim-lite/undo`，未设置 XDG 时
使用 `~/.local/state/vim-lite/undo`，不在项目旁生成撤销文件。
未保存的编辑不会因为持久撤销而自动写入磁盘。仍禁用交换文件。
加载配置前设置 `g:vimrc_lite_persistent_undo = 0` 可关闭记录。

项目任务、复用终端和会话从当前文件目录向上定位最近的 `.git`、`.hg`、`.svn`、
`pyproject.toml`、`pyrightconfig.json`、`CMakeLists.txt`、`compile_commands.json`、
`Makefile`、`package.json` 或 `.vim-lite-tasks.json`；没有标记则使用当前文件目录，
无文件时从当前工作目录开始。项目定位不改变 Vim 工作目录。

### 异步项目任务

在项目根目录创建 `.vim-lite-tasks.json`，例如：

```json
{
  "tasks": {
    "test": {"cmd": ["python3", "-m", "pytest", "-q"]},
    "configure": {"cmd": ["cmake", "-S", ".", "-B", "build", "-DCMAKE_EXPORT_COMPILE_COMMANDS=ON"]},
    "build": {"cmd": ["make", "-j4"]},
    "check": {
      "cmd": ["python3", "check.py"],
      "errorformat": "%f:%l:%c: %m"
    }
  }
}
```

用 `:VimTask test` 运行指定任务，Tab 补全名称；`<leader>rt` 弹出编号选择。
任务在项目根目录后台执行，标准输出与错误输出合并收集；可以继续编辑。
结束时按任务的 `errorformat`（缺省为 Vim 的当前设置）解析到该任务自己的 quickfix
历史列表，不抢焦点；`<leader>xQ` 查看结果。若期间创建了其他 quickfix 列表，
当前列表保持不变。用 `:colder` 可回到任务列表。

`:VimTaskStatus` / `<leader>rs` 查看状态，`:VimTaskOutput` / `<leader>ro` 显示当前
输出快照，窗口内 `q` 关闭；`:VimTaskStop` / `<leader>rx` 停止任务。
同一 Vim 同时运行一个任务。默认最多保留 10000 行输出，可用
`g:vimrc_lite_task_max_lines` 调整，达到上限会显示提示。
单行最多保留 16 KiB，可用 `g:vimrc_lite_task_line_bytes` 调整。

命令必须为参数列表，不隐式解释 shell 字符。需要管道时明确使用
`["sh", "-c", "你的命令"]`。配置在主动运行任务时读取，启动 Vim 不读取或执行任务。
也可用 `g:vimrc_lite_tasks` 设置同样结构的任务字典；项目 JSON 文件存在时优先使用它。

### 可复用终端

`<leader>tt` / `:VimTerminalToggle` 在底部分屏显示或隐藏当前项目的终端。
隐藏保留进程、shell 变量、目录和历史；再次打开使用同一个终端。
终端输入模式按 `Ctrl-g` 隐藏，或双 `Esc` 后使用 `<leader>tt`。
退出 shell 后清理终端，下次打开创建新进程；配置重载不会终止已有进程。
原有 `<leader>;` / `:VimTerminal` 继续每次新建终端标签页。

### 手动会话

`<leader>ss` / `:VimSessionSave` 保存当前项目的默认会话，`<leader>sl` /
`:VimSessionLoad` 恢复。可添加名称，例如 `:VimSessionSave debugging`、
`:VimSessionLoad debugging`；`:VimSessionList` 列出名称，命令支持 Tab 补全。

会话保存已存在文件的标签页、分屏、尺寸、视图和活动窗口，跳过首页、文件树、
终端、quickfix 和未保存的新文件；隐藏的普通文件也保留在 buffer 列表中。
数据使用 JSON，位于
`$XDG_STATE_HOME/vim-lite/sessions`（默认 `~/.local/state/vim-lite/sessions`），
按项目分开保存，不自动保存或执行会话脚本。
恢复会重建可见布局；有未保存 buffer、文件缺失或数据无效时先提示并保留原布局。
未保存内容不包含在会话里，应单独保存文件。不同项目与 Python 环境继续使用独立 Vim。

## 快捷键查询与环境检查

`<leader>?` / `:VimKeys` 查看实际映射。用 `:VimKeys rename`、`:VimKeys search` 等命令
按键位、英文描述或命令过滤。支持对应功能时，还显示当前 buffer 的结构文本对象映射。
查询窗口内 `q` 关闭。旧 Vim 没有 `maplist()` 时使用原生映射列表。
新版列表显示 `[global active]`、`[buffer active]` 或 `[global overridden]`，
并附来源文件及行号；在文件树中执行 `:VimKeys <C-l>` 可同时看到局部和全局映射。
旧 Vim 的回退列表使用 `:verbose map` 提供原生来源信息。

`<leader>ch` / `:VimHealth` 查看 Vim 功能、项目根目录、搜索工具路径、
剪贴板方式、撤销目录、任务配置路径和 LSP 状态。检查只展示环境，不安装工具。

两类查询分别保存在 `${XDG_STATE_HOME:-~/.local/state}/vim-lite/search/`，各保留 100 条。
历史目录不可写时仍可搜索，但不保存历史。搜索界面隔离 `FZF_DEFAULT_OPTS`、
`FZF_DEFAULT_COMMAND` 和 ripgrep 用户配置文件，以保持按键、数据格式和搜索规则一致；
不修改当前 shell 的环境设置。

候选文件和匹配结果由 awk 流式转换并及时刷新，不经过逐条 Bash 循环；
fzf 能力检测在同一 Vim 会话中复用，替换 fzf 可执行文件或更新搜索 helper 后重新检测。
`fp` 单独使用 `GOMAXPROCS=1`，减少连续输入时的重复取消与重启；rg 保留并行扫描，
`ff/fr` 保留 fzf 的并行模糊匹配。空查询直接提供空输入，不启动额外 shell。
低延迟实时搜索请使用 fzf 0.62.0 或更新版本；旧版仍可使用，但重复查询可能因
[fzf 的 reload 等待问题](https://github.com/junegunn/fzf/pull/4364) 超过 100 ms。
可用 `python3 vim/tests/search_latency.py --rounds 30 --max-ms 100`（在 Dotfiles 根目录运行）
复测真实按键到弹窗、结果、预览和恢复编辑的耗时。基准默认创建 1 万个临时文件，
保留已安装的 LSP，分别报告首次、热启动中位数与 P95；`--no-lsp` 可隔离语言服务器开销。
每次 `fp` 打开后还交替修改查询 6 次，覆盖持续使用后的刷新延迟。
`--max-ms 100` 检查所有样本（含首次），任一指标达到阈值即失败；
`--key-delay-ms 30` 模拟逐字输入，结果耗时从最后一个按键开始计算。
`--size 2097152` 可验证 2 MiB 大文件的轻量模式，基准结束后自动清理临时文件。
本机的前后对照、P95 和测量范围见 [PERFORMANCE.md](PERFORMANCE.md)。

## 其他边界

最近文件来自 viminfo，当前会话新开的文件不一定立即进入该列表。
普通模式下的 `Ctrl-h/j/k/l` 会优先移动到相邻 Vim 窗口，抵达边界后尝试切换
[tmux 窗格](../tmux/README.md)。可用 `let g:vimrc_lite_tmux_navigation = 0` 关闭跨窗格跳转。
Vim 内没有 DAP、Flash、Tree-sitter 或项目替换界面。普通文本替换可用 Vim 自带 `:%s`。

## SSH 剪贴板

剪贴板逻辑集中在 `clipboard.vim`，对齐 Neovim 配置中 `clipboard=unnamedplus`
加 OSC 52 提供者的行为。检测到 `SSH_TTY` 或 `SSH_CONNECTION` 时，未显式指定
寄存器的 `y`、`d`、`c` 与 `<leader>bP`、`<leader>bC`、文件树 `y`/`Y` 一样，
都会用系统已有的 `base64` 编码后向当前终端发送 OSC 52，把内容写入本地剪贴板。
命名寄存器（如 `"ay`）和黑洞寄存器（`"_d`）保持 Vim 原生行为，
`g:vimrc_lite_clipboard_yank = 0` 可让普通 yank/删除只留在 Vim 寄存器内，
`g:vimrc_lite_osc52 = 0` 则完全关闭 OSC 52 传输。

与 Neovim 自定义的 paste 处理器一致，粘贴不读取远程剪贴板：远端会话中
`"+p`、`"+P`、`"*p`、`"*P` 与插入模式 `Ctrl-r +`/`*` 退回未命名寄存器，
等价于 `p`。无 SSH 时，如果 Vim 支持系统剪贴板，则自动同步写入 `+` 寄存器，
`"+p` 仍是本机剪贴板粘贴。

OSC 52 要求本地终端允许应用写入剪贴板；tmux 内还需要 `set -g set-clipboard on`
及相应终端剪贴板能力。本 Dotfiles 的 tmux 配置已有该选项。机器缺少 `base64`、
没有可写终端或编码失败时，显式复制会提示，普通 yank 的同步失败对同一原因只提示
一次，不会中断编辑，也不会安装依赖。终端可能拒绝 OSC 52 或限制长度；
“已发送”不表示本地已接收，也不会读取远程剪贴板确认。
实际效果请在 SSH/tmux 中复制中文、多行文本，再在本地应用粘贴验证。

## 验证

Windows 和 Unix 可直接运行 `python vim/tests/test_portable.py`。测试在临时项目中执行，
可用 `VIM_TEST_BINARY` 指定 Vim 路径，用 `VIM_TEST_CONFIG` 指向试装后的 vimrc。
默认使用本地模拟服务验证自动与手动补全。设 `VIM_TEST_SERVERS=1` 可追加本机 clangd 和
Pyright 的实际跳转测试，并检查已安装的 rust-analyzer、Marksman、Taplo 是否按文件类型启动。
完整的终端测试需要 Unix 环境。

```bash
# 测试只使用 Python 标准库。
python3 ~/Dotfiles/vim/tests/run.py

# Dotfiles 统一入口；tmux、LazyGit 测试分别位于各自目录。
python3 ~/Dotfiles/tests/run.py

# 只运行 Vim，或指定一组用例。
python3 ~/Dotfiles/tests/run.py --suite vim test_project test_tree_async

# 行级 pin：持久化、编辑跟踪、跳转和真实终端高亮。
python3 ~/Dotfiles/vim/tests/test_pins.py

# 批量引用与大文件 pin 恢复的性能基准。
python3 ~/Dotfiles/vim/tests/lsp_locations_latency.py --references 1000
python3 ~/Dotfiles/vim/tests/pins_latency.py --lines 100000 --changed
```

CUDA 验收覆盖模拟协议路由和真实 clangd 的 `.cu` 定义跳转／返回，使用 host-only
编译数据库及 `-nocudainc -nocudalib`，无需 CUDA SDK；真实 CUDA 工程还需提供自己的
`compile_commands.json` 和 CUDA 路径。[clangd CUDA 配置说明](https://clangd.llvm.org/faq#does-clangd-support-cuda)。

维护者升级固定的 vim-lsp 时使用 `scripts/vendor_lsp.py`，归档和补丁校验信息在
`patches/vim-lsp/manifest.json`。流程和命令见 [SOURCE.md](vendor/vim-lsp/SOURCE.md)。

测试在临时目录执行，覆盖配置、主题、首页启动与交互、buffer、搜索、终端退出清理、
剪贴板（含通过伪终端验证 OSC 52 到达终端）、复制及安装脚本。
LazyGit 生命周期测试使用模拟程序，验证首页返回、未保存内容、后台退出和配置重载。
LSP 测试用 Python 标准库实现的本地 stdio 协议服务，验证初始化、文件同步、定义跳转、
引用、文档、手动补全、中文位置、配置重载、缺失依赖和插件安装升级，不访问网络。
`tests/test_lsp_behaviors.py` 另外验证多项目实例、停止／重启、超时／乱序响应、
诊断缓存与插入模式、字符选区、候选与代码操作解析，以及跨文件编辑的整体预检和撤销。
`tests/test_context.py` 验证状态栏上下文、分屏、滚动、编辑后刷新和过期响应，
装有 Pyright／clangd 时还会运行真实服务器验收；运行命令为 `python3 tests/test_context.py`。
非 BMP 位置问题已修复，回归覆盖 emoji、组合字符、UTF-16 增量同步与补全编辑。
完整测试及性能基准命令见 [PERFORMANCE.md](PERFORMANCE.md)。
真实 Pyright/clangd 验收需另在装有服务器的机器上完成：用 Python 跨模块引用以及
带编译数据库的 C++ 工程检查 `gd`、`gr`、`K` 和手动补全，确认 `Ctrl-o` 可返回。
fd/rg 数据规则使用真实程序验证；终端生命周期另有模拟 fzf 的测试。真实按键测试通过
PTY 测量单次 Esc 的退出延迟，并验证方向键和设置恢复。真实 fzf 交互测试
需要已安装 fzf，缺少时明确跳过。软件包安装使用模拟命令，不实际安装系统软件或联网。
已用系统 Vim 9.1 和独立编译的 Vim 8.2.5172 运行完整回归；可通过
`VIM_TEST_BINARY` 指定测试用 Vim，未安装的源码构建还需设置其 `VIMRUNTIME`。
Vim 8.0.1394 已通过启动、显式首页、结构选区、文件树复制与 LSP Unicode 回退等专项，
尚未完整兼容：LSP 预览窗口用例及部分测试接口仍需适配。
文件树刷新现已覆盖已展开子目录的外部变更，并保留多层展开、类型标记、排序和隐藏规则。
原生目录符号链接的展开显示仍有限制，详见性能记录。
Vim 8.2 搜索取消后重开的输入模式交接已修复，并通过重复实键回归，验证范围见性能记录。
8.0.1493 之前缺少补全 `user_data`，客户端使用 `[LSP 服务器:编号]` 菜单标记
区分同名候选，支持附加编辑和简单 snippet；`g:lsp_text_edit_enabled = 0` 仍可禁用编辑。
缺少 `v:argv` 时保留原生启动画面，可手动执行 `:Dashboard`；
Vim 9.0.0036 之前不为首页修改全局 `fillchars`，避免影响其他窗口。
缺少 `+terminal` 的 Vim 不注册终端快捷键；没有 `+clipboard` 也可使用内部复制和 OSC 52。
自动 yank 同步需要 Vim 8.0.1394+ 的 `TextYankPost` 事件，过旧的版本仅保留显式复制。
