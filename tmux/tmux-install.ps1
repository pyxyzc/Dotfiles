<#
.SYNOPSIS
Installs tmux for PowerShell and Git Bash and syncs the adjacent .tmux.conf.
.DESCRIPTION
Uses 64-bit Git for Windows. Downloads missing tmux binaries from MSYS2
and missing plugins from GitHub. Adds the tmux.ps1 launcher to the user PATH.
.PARAMETER ConfigOnly
Copy only the configuration, without checking dependencies or using the network.
.PARAMETER TargetDir
Git Bash home directory. Defaults to HOME or the Windows user profile.
Specifying this parameter installs locally without changing PATH.
.EXAMPLE
.\tmux-install.ps1 -ConfigOnly -TargetDir "$env:TEMP\tmux-demo"
#>

#Requires -Version 5.1
[CmdletBinding()]
param(
    [switch]$ConfigOnly,
    [ValidateNotNullOrEmpty()]
    [string]$TargetDir = $(if ($env:HOME) { $env:HOME } else { $env:USERPROFILE })
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

function Assert-RegularPath($Path, [bool]$Directory = $true) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($item -and ($item.PSIsContainer -ne $Directory -or ($item.Attributes -band 'ReparsePoint'))) {
        throw "Unexpected file type or link at $Path"
    }
}

function Get-MsysFile($Stage, $Package, $Sha256, $File) {
    $archive = "$Package-x86_64.pkg.tar.zst"
    $path = Join-Path $Stage $archive
    $ProgressPreference = 'SilentlyContinue'
    Write-Host "Downloading $archive"
    # In Windows PowerShell, -OutFile treats brackets in the home path as wildcards.
    $response = Invoke-WebRequest -UseBasicParsing -Uri "https://repo.msys2.org/msys/x86_64/$archive" -TimeoutSec 90
    [IO.File]::WriteAllBytes($path, $response.RawContentStream.ToArray())
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $Sha256) {
        throw "SHA256 mismatch for $archive"
    }

    # Use Windows bsdtar. Git Bash's GNU tar may require a separate zstd executable.
    & "$env:SystemRoot\System32\tar.exe" -xf $path -C $Stage --strip-components 2 "usr/bin/$File"
    if ($LASTEXITCODE -ne 0 -or -not [IO.File]::Exists((Join-Path $Stage $File))) {
        throw "Could not extract $archive. Windows tar.exe with zstd support is required."
    }
}

function Install-Tmux($Bin, $Pty) {
    # Git Bash already puts ~/bin on PATH and supplies MSYS and ncurses.
    $gitExec = git.exe --exec-path
    if ($LASTEXITCODE -ne 0 -or -not $gitExec) {
        throw 'Cannot locate Git for Windows.'
    }
    # --exec-path ends in <mingw64 or ucrt64>/libexec/git-core, even for Scoop shims.
    $gitBin = [IO.Path]::GetFullPath("$gitExec\..\..\..\usr\bin")
    foreach ($file in 'bash.exe', 'msys-2.0.dll', 'msys-ncursesw6.dll', 'msys-intl-8.dll') {
        if (-not [IO.File]::Exists((Join-Path $gitBin $file))) {
            throw "Missing $file. Install 64-bit Git for Windows or use -ConfigOnly."
        }
    }

    $originalPath = $env:Path
    $stage = Join-Path $Bin ".tmux-$([guid]::NewGuid().ToString('N'))"
    try {
        $env:Path = "$Bin;$gitBin;$originalPath"
        $installed = Get-Command tmux.exe -CommandType Application -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($installed) {
            & $installed.Source -V
            if ($LASTEXITCODE -ne 0) {
                throw "Existing tmux failed to start: $($installed.Source)"
            }
        }

        # Keep util-linux's PTY helper private to the PowerShell launcher.
        if (-not [IO.File]::Exists($Pty)) {
            $null = [IO.Directory]::CreateDirectory($stage)
            Get-MsysFile $stage 'util-linux-2.42.4-1' -File 'script.exe' `
                -Sha256 '124832c1c66bfc090ed7f2679ccf96c38961d881090ee6ed28a8a804e360ea11'
            $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Pty))
            [IO.File]::Move((Join-Path $stage 'script.exe'), $Pty)
        }
        if ($installed) { return }

        $null = [IO.Directory]::CreateDirectory($stage)
        $dll = 'msys-event_core-2-1-7.dll'
        Get-MsysFile $stage 'tmux-3.8.a-1' -File 'tmux.exe' `
            -Sha256 'd9f56ba4d385c2e160654ee7546fceb2fc47c0a67ec8b7587cebdad0cdd174d1'
        Get-MsysFile $stage 'libevent-2.1.13-3' -File $dll `
            -Sha256 'e8036598736073257324660b5a960f23b4b677204525a43237e4792f6315c984'
        & (Join-Path $stage 'tmux.exe') -V
        if ($LASTEXITCODE -ne 0) {
            throw 'Downloaded tmux failed to start. Check your 64-bit Git for Windows installation.'
        }

        $stagedLibrary = Join-Path $stage $dll
        $library = Join-Path $Bin $dll
        Assert-RegularPath $library $false
        if ([IO.File]::Exists($library)) {
            if ((Get-FileHash -LiteralPath $library).Hash -ne (Get-FileHash -LiteralPath $stagedLibrary).Hash) {
                throw "Different library already exists at $library"
            }
        } else {
            [IO.File]::Move($stagedLibrary, $library)
        }
        [IO.File]::Move((Join-Path $stage 'tmux.exe'), (Join-Path $Bin 'tmux.exe'))
    } finally {
        $env:Path = $originalPath
        if ([IO.Directory]::Exists($stage)) {
            Assert-RegularPath $stage
            foreach ($file in [IO.Directory]::GetFiles($stage)) {
                [IO.File]::Delete($file)
            }
            [IO.Directory]::Delete($stage)
        }
    }
}

function Install-Plugins($Plugins, $Config) {
    # Match the GitHub owner/repo declarations used in this repository.
    $pattern = '(?m)^\s*set\s+-g\s+@plugin\s+[''"]([\w-]+/([\w-][\w.-]*))[''"]'
    foreach ($entry in [regex]::Matches($Config, $pattern)) {
        $repo = $entry.Groups[1].Value
        $name = $entry.Groups[2].Value
        $dest = Join-Path $Plugins $name
        Assert-RegularPath $dest
        if ([IO.Directory]::Exists($dest)) {
            $script = if ($name -eq 'tpm') { 'tpm' } else { '*.tmux' }
            if (-not (Get-ChildItem -LiteralPath $dest -Filter $script -File)) {
                throw "Plugin directory already occupied: $dest"
            }
            continue
        }
        $null = [IO.Directory]::CreateDirectory($Plugins)
        # Keep Bash shebangs and scripts LF-only, including on future pulls.
        git.exe -c http.sslVerify=true clone -c core.autocrlf=false --depth 1 "https://github.com/$repo.git" $dest
        if ($LASTEXITCODE -ne 0) {
            throw "Could not clone $repo"
        }
    }
}

function Sync-TmuxFile($Destination, $Content) {
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Destination))
    $id = [guid]::NewGuid().ToString('N')
    $staged = "$Destination.tmp.$id"
    try {
        [IO.File]::WriteAllText($staged, $Content)
        if ([IO.File]::Exists($Destination)) {
            if ((Get-FileHash -LiteralPath $Destination).Hash -eq (Get-FileHash -LiteralPath $staged).Hash) {
                Write-Host "Already up to date: $Destination"
                return
            }
            [IO.File]::Replace($staged, $Destination, "$Destination.bak.$id")
            Write-Host "Backup: $Destination.bak.$id"
        } else {
            [IO.File]::Move($staged, $Destination)
        }
        Write-Host "Installed: $Destination"
    } finally {
        [IO.File]::Delete($staged)
    }
}

function Add-LauncherPath($Directory) {
    # Preserve the registry value type and references such as %USERPROFILE%.
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
    try {
        $raw = $key.GetValue('Path', $null, 'DoNotExpandEnvironmentNames')
        if ($Directory -notin ([Environment]::ExpandEnvironmentVariables([string]$raw) -split ';')) {
            $kind = if ($null -eq $raw) { 'ExpandString' } else { $key.GetValueKind('Path') }
            $value = if ($raw) { "$Directory;$raw" } else { $Directory }
            $key.SetValue('Path', $value, $kind)

            # Notify Explorer so newly opened terminals inherit the change.
            if (-not ('Dotfiles.TmuxEnvironment' -as [type])) {
                Add-Type -Namespace Dotfiles -Name TmuxEnvironment -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern System.IntPtr SendMessageTimeout(System.IntPtr hwnd, uint msg,
    System.IntPtr wParam, string lParam, uint flags, uint timeout, out System.IntPtr result);
'@
            }
            $result = [IntPtr]::Zero
            $null = [Dotfiles.TmuxEnvironment]::SendMessageTimeout(0xffff, 0x1a, 0, 'Environment', 2, 1000, [ref]$result)
        }
    } finally {
        $key.Dispose()
    }
    if ($Directory -notin ($env:Path -split ';')) {
        $env:Path = "$Directory;$env:Path"
    }
}

if (-not $TargetDir) {
    throw 'Git Bash home directory is unknown. Specify -TargetDir.'
}
$target = [IO.Path]::GetFullPath($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($TargetDir))
$destination = Join-Path $target '.tmux.conf'
$source = Join-Path ([IO.Path]::GetFullPath($PSScriptRoot)) '.tmux.conf'
if ($source -eq $destination) {
    throw 'Choose a -TargetDir outside the source directory.'
}
$config = [IO.File]::ReadAllText($source).Replace("`r`n", "`n")
Assert-RegularPath $target
Assert-RegularPath $destination $false

if (-not $ConfigOnly) {
    if (-not (Get-Command git.exe -CommandType Application -ErrorAction SilentlyContinue)) {
        throw 'Install 64-bit Git for Windows and put git.exe on PATH, or use -ConfigOnly.'
    }
    $bin = Join-Path $target 'bin'
    $plugins = Join-Path $target '.tmux\plugins'
    $launcherDir = Join-Path $target '.tmux\bin'
    $launcher = Join-Path $launcherDir 'tmux.ps1'
    $pty = Join-Path $target '.tmux\script.exe'
    $launcherContent = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'tmux.ps1'))
    Assert-RegularPath $bin
    Assert-RegularPath (Join-Path $target '.tmux')
    Assert-RegularPath $plugins
    Assert-RegularPath $launcherDir
    Assert-RegularPath $launcher $false
    Assert-RegularPath $pty $false
    if ($target -match '[\s\[\]]') {
        Write-Warning 'TPM may fail to load plugins if the Git Bash home path contains spaces or brackets.'
    }
    Install-Tmux $bin $pty
    Install-Plugins $plugins $config
    Sync-TmuxFile $launcher $launcherContent
}

Sync-TmuxFile $destination $config
if (-not $ConfigOnly) {
    # Retire the old entry points only after the new installation is complete.
    foreach ($name in 'tmux.cmd', 'tmux-launch.sh') {
        $old = Join-Path $launcherDir $name
        if ([IO.File]::Exists($old)) {
            Assert-RegularPath $old $false
            $backup = "$old.bak.$([guid]::NewGuid().ToString('N'))"
            [IO.File]::Move($old, $backup)
            Write-Host "Backup: $backup"
        }
    }
    if ($PSBoundParameters.ContainsKey('TargetDir')) {
        Write-Host "PowerShell launcher: $launcher"
    } else {
        Add-LauncherPath $launcherDir
        Write-Host 'Run tmux in PowerShell. Reopen your terminal if the command is not found.'
    }
}
