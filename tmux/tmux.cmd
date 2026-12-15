@echo off
setlocal DisableDelayedExpansion
rem Keep Git's Unix tools local to tmux, including after a Scoop upgrade.
for %%I in ("%~dp0..\..") do set "HOME=%%~fI"
for %%I in (git.exe) do set "git_exe=%%~$PATH:I"
if not defined git_exe (
    echo Git for Windows is missing from PATH. 1>&2
    exit /b 1
)
set "git_exec="
for /f "delims=" %%I in ('^"%git_exe%^" --exec-path') do set "git_exec=%%I"
if not defined git_exec exit /b 1
for %%I in ("%git_exec%\..\..\..\usr\bin") do set "git_bin=%%~fI"
set "PATH=%HOME%\bin;%git_bin%;%PATH%"

rem Pass tmux formats such as #{session_name} through the MSYS runtime intact.
set "MSYS=%MSYS% noglob"
set "TERM=xterm-256color"
set "SHELL=/usr/bin/bash"
set "DOTFILES_TMUX_POWERSHELL=1"
"%git_bin%\bash.exe" "%~dp0tmux-launch.sh" %*
