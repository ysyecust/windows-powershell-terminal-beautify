$script:SimonaProfileRoot = Join-Path $HOME ".config\powershell"
$script:SimonaOmpConfig = Join-Path $script:SimonaProfileRoot "simona.omp.json"
$ProgressPreference = "SilentlyContinue"

function Invoke-SimonaQuietly {
    param(
        [Parameter(Mandatory)]
        [scriptblock] $ScriptBlock
    )

    try {
        & $ScriptBlock
    } catch {
    }
}

Invoke-SimonaQuietly {
    [Console]::InputEncoding = [System.Text.UTF8Encoding]::new()
    [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new()
    $global:OutputEncoding = [System.Text.UTF8Encoding]::new()
}

Invoke-SimonaQuietly {
    $currentPath = @($env:Path -split ";" | Where-Object { $_ })
    $savedPath = @(
        [Environment]::GetEnvironmentVariable("Path", "Machine")
        [Environment]::GetEnvironmentVariable("Path", "User")
    ) -join ";"

    foreach ($entry in ($savedPath -split ";" | Where-Object { $_ })) {
        if ($currentPath -notcontains $entry) {
            $env:Path = "$env:Path;$entry"
            $currentPath += $entry
        }
    }
}

Invoke-SimonaQuietly { Import-Module PSReadLine -ErrorAction Stop }
Invoke-SimonaQuietly { Import-Module posh-git -ErrorAction Stop }
Invoke-SimonaQuietly { Import-Module Terminal-Icons -ErrorAction Stop }

if (Get-Command Set-PSReadLineOption -ErrorAction SilentlyContinue) {
    Invoke-SimonaQuietly { Set-PSReadLineOption -EditMode Windows }
    Invoke-SimonaQuietly { Set-PSReadLineOption -BellStyle None }
    Invoke-SimonaQuietly { Set-PSReadLineOption -HistorySearchCursorMovesToEnd }
    Invoke-SimonaQuietly { Set-PSReadLineOption -PredictionSource HistoryAndPlugin }
    Invoke-SimonaQuietly { Set-PSReadLineOption -PredictionViewStyle ListView }
    Invoke-SimonaQuietly { Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward }
    Invoke-SimonaQuietly { Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward }
    Invoke-SimonaQuietly { Set-PSReadLineKeyHandler -Key Ctrl+Spacebar -Function MenuComplete }
    Invoke-SimonaQuietly { Set-PSReadLineKeyHandler -Key Ctrl+d -Function DeleteCharOrExit }
}

if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    Invoke-SimonaQuietly { Invoke-Expression (& { zoxide init powershell | Out-String }) }
}

if ((Get-Command oh-my-posh -ErrorAction SilentlyContinue) -and (Test-Path $script:SimonaOmpConfig)) {
    $script:SimonaShell = if ($PSVersionTable.PSEdition -eq "Core") { "pwsh" } else { "powershell" }
    Invoke-SimonaQuietly { Invoke-Expression (& { oh-my-posh init $script:SimonaShell --config $script:SimonaOmpConfig | Out-String }) }
}

Set-Alias ll Get-ChildItem -Force
Set-Alias grep Select-String -Force

function la {
    Get-ChildItem -Force @args
}

function c {
    Clear-Host
}

function .. {
    Set-Location ..
}

function ... {
    Set-Location ..\..
}

function mkcd {
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    New-Item -ItemType Directory -Force -Path $Path | Out-Null
    Set-Location $Path
}

function touch {
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    if (Test-Path $Path) {
        (Get-Item $Path).LastWriteTime = Get-Date
    } else {
        New-Item -ItemType File -Path $Path | Out-Null
    }
}

function which {
    param(
        [Parameter(Mandatory)]
        [string] $Name
    )

    Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source
}

function path {
    $env:Path -split ";" | Where-Object { $_ } | Sort-Object -Unique
}

function reload-profile {
    . $PROFILE
}

function edit-profile {
    if (Get-Command code -ErrorAction SilentlyContinue) {
        code $script:SimonaProfileRoot
    } else {
        notepad $PROFILE
    }
}

function proj {
    Set-Location (Join-Path $HOME "code")
}

function repo {
    $root = git rev-parse --show-toplevel 2>$null
    if ($LASTEXITCODE -eq 0 -and $root) {
        Set-Location $root
    } else {
        Write-Warning "Not inside a git repository."
    }
}

function g {
    git @args
}

function gs {
    git status -sb @args
}

function gd {
    git diff @args
}

function gl {
    git log --oneline --graph --decorate -n 20 @args
}

function ga {
    git add @args
}

function gco {
    git checkout @args
}

function gb {
    git branch @args
}

function serve {
    param(
        [int] $Port = 8000
    )

    python -m http.server $Port
}

$PSDefaultParameterValues["Out-File:Encoding"] = "utf8"
