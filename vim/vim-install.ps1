<#
.SYNOPSIS
Installs the Vim configuration on native Windows.
.DESCRIPTION
Checks for Vim 8 or newer and installs it with WinGet when necessary.
Run with -ConfigOnly to copy only the local configuration and bundled assets.
.PARAMETER TargetDir
Vim's user directory. Defaults to HOME, HOMEDRIVE + HOMEPATH, or USERPROFILE.
.EXAMPLE
.\vim-install.ps1 -ConfigOnly -TargetDir "$env:TEMP\vim-demo"
#>

#Requires -Version 5.1
[CmdletBinding()]
param(
    [switch]$ConfigOnly,
    [ValidateNotNullOrEmpty()]
    [string]$TargetDir = $(if ($env:HOME) {
        $env:HOME
    } elseif ($env:HOMEDRIVE -and $env:HOMEPATH) {
        "$env:HOMEDRIVE$env:HOMEPATH"
    } else {
        $env:USERPROFILE
    })
)

$ErrorActionPreference = 'Stop'

function Test-VimUsable {
    $vim = Get-Command vim.exe -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (-not $vim) {
        return $false
    }

    $check = "if v:version < 800 || !has('eval') || !has('syntax') || !has('folding') || !exists('*getbufinfo') | cquit | endif"
    $PSNativeCommandUseErrorActionPreference = $false
    $null = & $vim.Source -Nu NONE -i NONE -n -es -c $check -c 'qa!'
    return $LASTEXITCODE -eq 0
}

function Test-SameFile($Source, $Destination) {
    return (Get-FileHash -LiteralPath $Source).Hash -eq (Get-FileHash -LiteralPath $Destination).Hash
}

function Test-SameDirectory($Source, $Destination) {
    $sourceFiles = @(Get-ChildItem -LiteralPath $Source -Recurse -File -Force)
    $destinationItems = @(Get-ChildItem -LiteralPath $Destination -Recurse -Force)
    $destinationFiles = @($destinationItems | Where-Object { -not $_.PSIsContainer })
    if ($sourceFiles.Count -ne $destinationFiles.Count) {
        return $false
    }
    foreach ($item in $destinationItems) {
        if ($item.Attributes -band 'ReparsePoint') {
            return $false
        }
    }

    foreach ($file in $sourceFiles) {
        $installedFile = Join-Path $Destination $file.FullName.Substring($Source.Length + 1)
        if (-not (Test-Path -LiteralPath $installedFile -PathType Leaf) -or
            -not (Test-SameFile $file.FullName $installedFile)) {
            return $false
        }
    }
    return $true
}

function Install-Entry($Source, $Destination, [bool]$Directory, [bool]$Exists) {
    if ($Exists) {
        if ($Directory -and (Test-SameDirectory $Source $Destination)) {
            return
        }
        if (-not $Directory -and (Test-SameFile $Source $Destination)) {
            return
        }
    }

    # Stage beside the destination so publication stays on the same volume.
    $staged = "$Destination.tmp.$([guid]::NewGuid().ToString('N'))"
    try {
        if (-not $Directory) {
            [IO.File]::Copy($Source, $staged)
            if ($Exists) {
                [IO.File]::Replace($staged, $Destination, [NullString]::Value)
            } else {
                [IO.File]::Move($staged, $Destination)
            }
            return
        }

        Copy-Item -LiteralPath $Source -Destination $staged -Recurse -Force
        $backup = "$staged.previous"
        if ($Exists) {
            [IO.Directory]::Move($Destination, $backup)
        }
        try {
            [IO.Directory]::Move($staged, $Destination)
        } catch {
            if ($Exists) {
                try {
                    [IO.Directory]::Move($backup, $Destination)
                } catch {
                    throw "Could not restore $Destination. The previous directory is at $backup."
                }
            }
            throw
        }
        if ($Exists) {
            [IO.Directory]::Delete($backup, $true)
        }
    } finally {
        if ([IO.Directory]::Exists($staged)) {
            [IO.Directory]::Delete($staged, $true)
        } elseif ([IO.File]::Exists($staged)) {
            [IO.File]::Delete($staged)
        }
    }
}

if (-not $TargetDir) {
    throw 'Vim user directory is unknown. Specify -TargetDir.'
}
$target = [IO.Path]::GetFullPath($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($TargetDir))
$configDir = Join-Path $target '.vim'
$entries = [ordered]@{}
# Keep the deployed files in step with vim-install.sh.
$configFiles = @(
    'ui.vim', 'project.vim', 'tasks.vim', 'session.vim', 'tools.vim', 'dashboard.vim',
    'lsp.vim', 'context.vim', 'clipboard.vim', 'tree.vim', 'tree-async.vim', 'tree-list.vim',
    'buffers.vim', 'edit.vim', 'markdown.vim', 'markdown-structure.vim', 'markdown-preview.vim',
    'pins.vim', 'completion.vim', 'matchparen.vim', 'textobjects.vim', 'terminal.vim', 'git.vim',
    'search.vim', 'search.sh', 'search.awk', 'search-preview.awk',
    'colors/tokyonight-night.vim', 'colors/LICENSE.tokyonight', 'colors/README.md'
)
$directories = @('vendor/vim-lsp', 'markdown', 'netrw-tools')
foreach ($name in ($configFiles + $directories)) {
    $entries[$name] = Join-Path $configDir $name
}
$entries['.vimrc'] = Join-Path $target '_vimrc'

$requiredAssets = @(
    'vendor/vim-lsp/plugin/lsp.vim', 'vendor/vim-lsp/autoload/lsp.vim',
    'markdown/index.html', 'markdown/preview.py', 'markdown/preview.js', 'markdown/preview.css',
    'markdown/vendor/markdown-it.min.js', 'markdown/vendor/highlight.min.js',
    'markdown/vendor/katex.min.js', 'markdown/vendor/katex.min.css',
    'netrw-tools/autoload/netrw.vim'
)
foreach ($name in $requiredAssets) {
    if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $name) -PathType Leaf)) {
        throw "Missing $name. Copy the complete vim directory."
    }
}

$parents = @($target, $configDir, (Join-Path $configDir 'colors'), (Join-Path $configDir 'vendor'))
foreach ($path in $parents) {
    $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
    if ($item -and (-not $item.PSIsContainer -or ($item.Attributes -band 'ReparsePoint'))) {
        throw "Expected a regular directory at $path"
    }
}

$existing = @{}
foreach ($name in $entries.Keys) {
    $source = Join-Path $PSScriptRoot $name
    $destination = $entries[$name]
    $isDirectory = $name -in $directories
    $sourceItem = Get-Item -LiteralPath $source -Force -ErrorAction SilentlyContinue
    if (-not $sourceItem -or $sourceItem.PSIsContainer -ne $isDirectory) {
        throw "Missing $name. Copy the complete vim directory."
    }
    $item = Get-Item -LiteralPath $destination -Force -ErrorAction SilentlyContinue
    if ($item -and ($item.PSIsContainer -ne $isDirectory -or ($item.Attributes -band 'ReparsePoint'))) {
        throw "Destination has an unexpected type or is a link: $destination"
    }
    $existing[$name] = $null -ne $item
}

if (-not $ConfigOnly -and -not (Test-VimUsable)) {
    $winget = Get-Command winget.exe -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (-not $winget) {
        throw 'Install Vim 8 or later and put vim.exe on PATH, or use -ConfigOnly.'
    }

    # The upstream installer does not add vim.exe to PATH in its typical setup.
    $installerOptions = '/console=1 /addpath=1 /vimrc=0 /pluginhome=0'
    & $winget.Source install --id vim.vim --exact --source winget --scope user --custom $installerOptions
    if ($LASTEXITCODE -ne 0) {
        throw "WinGet failed with exit code $LASTEXITCODE."
    }

    # WinGet's installer can update the registry PATH after PowerShell started.
    $originalPath = $env:Path
    try {
        $env:Path = @(
            $originalPath
            [Environment]::GetEnvironmentVariable('Path', 'Machine')
            [Environment]::GetEnvironmentVariable('Path', 'User')
        ) -join ';'
        if (-not (Test-VimUsable)) {
            throw 'Open a new PowerShell and verify vim.exe is on PATH, then rerun this script.'
        }
    } finally {
        $env:Path = $originalPath
    }
}

foreach ($path in $parents) {
    $null = [IO.Directory]::CreateDirectory($path)
}
foreach ($name in $entries.Keys) {
    Install-Entry (Join-Path $PSScriptRoot $name) $entries[$name] ($name -in $directories) $existing[$name]
}

Write-Host "Vim configuration installed in $target"
