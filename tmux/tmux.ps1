#Requires -Version 5.1
# Installed in <home>\.tmux\bin. Leave all parameters, including switches, to tmux.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$root = [IO.Path]::GetFullPath("$PSScriptRoot\..\..")
$gitExec = git.exe --exec-path
if ($LASTEXITCODE -ne 0 -or -not $gitExec) {
    throw 'Cannot locate Git for Windows.'
}
$gitBin = [IO.Path]::GetFullPath("$gitExec\..\..\..\usr\bin")

# script.exe runs a shell command. Quote each argument as a Bash $'...' literal.
# Encode double quotes too, so Windows and MSYS pass the command through intact.
$quoted = foreach ($arg in $args) {
    "$'" + ([string]$arg).Replace('\', '\\').Replace("'", "\'").Replace('"', '\x22') + "'"
}
$command = 'exec tmux.exe -u ' + ($quoted -join ' ')

$environment = @{
    HOME = $root
    Path = "$root\bin;$gitBin;$env:Path"
    SHELL = '/usr/bin/bash'
    MSYS = "$env:MSYS noglob"
    TERM = 'xterm-256color'
    DOTFILES_TMUX_POWERSHELL = '1'
}
$saved = @{}
try {
    foreach ($name in $environment.Keys) {
        $saved[$name] = [Environment]::GetEnvironmentVariable($name)
        Set-Item -LiteralPath "Env:$name" -Value $environment[$name]
    }

    # Only interactive connections need a PTY to avoid duplicate pasted text.
    if ($MyInvocation.ExpectingInput) {
        # Windows PowerShell 5.1 otherwise sends pipeline text as ASCII.
        $OutputEncoding = [Text.UTF8Encoding]::new($false)
        $input | & "$gitBin\bash.exe" -c $command
    } elseif ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected -or
              $MyInvocation.PipelineLength -gt 1) {
        & "$gitBin\bash.exe" -c $command
    } else {
        & "$root\.tmux\script.exe" -qe -c $command /dev/null
    }
    $code = $LASTEXITCODE
} finally {
    foreach ($name in $saved.Keys) {
        Set-Item -LiteralPath "Env:$name" -Value $saved[$name]
    }
}
exit $code
