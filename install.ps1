[CmdletBinding()]
param(
    [switch] $SkipWinget,
    [switch] $SkipTerminalSettings
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$RepoRoot = $PSScriptRoot
$ConfigRoot = Join-Path $HOME ".config\powershell"
$BackupRoot = Join-Path $HOME ("Documents\PowerShell\terminal-backups\" + (Get-Date -Format "yyyyMMdd-HHmmss"))
$PowerShell7Profile = Join-Path $HOME "Documents\PowerShell\Microsoft.PowerShell_profile.ps1"
$WindowsPowerShellProfile = Join-Path $HOME "Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1"

function Write-Step {
    param([Parameter(Mandatory)][string] $Message)
    Write-Host ""
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function Backup-File {
    param([Parameter(Mandatory)][string] $Path)

    if (Test-Path -LiteralPath $Path) {
        New-Item -ItemType Directory -Force -Path $BackupRoot | Out-Null
        $leaf = Split-Path -Leaf $Path
        $safeParent = (Split-Path -Parent $Path) -replace "[:\\]", "_"
        Copy-Item -LiteralPath $Path -Destination (Join-Path $BackupRoot "$safeParent-$leaf.bak") -Force
    }
}

function Sync-PathFromRegistry {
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

function Invoke-External {
    param(
        [Parameter(Mandatory)][string] $FilePath,
        [Parameter(Mandatory)][string[]] $Arguments
    )

    & $FilePath @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$FilePath failed with exit code $LASTEXITCODE"
    }
}

function Install-WingetPackage {
    param([Parameter(Mandatory)][string] $Id)

    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw "winget was not found. Install App Installer from Microsoft Store first, then rerun this script."
    }

    $installed = & winget list --id $Id --accept-source-agreements 2>$null
    if ($LASTEXITCODE -eq 0 -and ($installed -match [regex]::Escape($Id))) {
        Write-Host "$Id already installed"
        return
    }

    Invoke-External "winget" @(
        "install",
        "--id", $Id,
        "--source", "winget",
        "--accept-package-agreements",
        "--accept-source-agreements",
        "--silent"
    )
}

function Invoke-EncodedPowerShell {
    param(
        [Parameter(Mandatory)][string] $Shell,
        [Parameter(Mandatory)][string] $Script
    )

    $command = Get-Command $Shell -ErrorAction SilentlyContinue
    if (-not $command) {
        return
    }

    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Script))
    Invoke-External $command.Source @("-NoLogo", "-NoProfile", "-ExecutionPolicy", "Bypass", "-EncodedCommand", $encoded)
}

function Install-PowerShellModules {
    $moduleScript = @'
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

if ($PSVersionTable.PSEdition -eq "Desktop") {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null
}

try {
    Set-PSRepository -Name PSGallery -InstallationPolicy Trusted
} catch {
}

foreach ($module in @("PSReadLine", "Terminal-Icons", "posh-git")) {
    Install-Module $module -Scope CurrentUser -Force -AllowClobber -SkipPublisherCheck
}
'@

    Invoke-EncodedPowerShell "powershell" $moduleScript
    Invoke-EncodedPowerShell "pwsh" $moduleScript
}

function Install-OhMyPoshFont {
    Sync-PathFromRegistry
    if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
        & oh-my-posh font install CascadiaCode --headless
    }
}

function Write-ProfileFiles {
    New-Item -ItemType Directory -Force -Path $ConfigRoot | Out-Null
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $PowerShell7Profile) | Out-Null
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $WindowsPowerShellProfile) | Out-Null

    Backup-File (Join-Path $ConfigRoot "profile.ps1")
    Backup-File (Join-Path $ConfigRoot "simona.omp.json")
    Backup-File $PowerShell7Profile
    Backup-File $WindowsPowerShellProfile

    Copy-Item -LiteralPath (Join-Path $RepoRoot "config\profile.ps1") -Destination (Join-Path $ConfigRoot "profile.ps1") -Force
    Copy-Item -LiteralPath (Join-Path $RepoRoot "config\simona.omp.json") -Destination (Join-Path $ConfigRoot "simona.omp.json") -Force

    $loader = @'
$sharedProfile = Join-Path $HOME ".config\powershell\profile.ps1"
if (Test-Path $sharedProfile) {
    . $sharedProfile
}
'@

    Set-Content -LiteralPath $PowerShell7Profile -Value $loader -Encoding utf8
    Set-Content -LiteralPath $WindowsPowerShellProfile -Value $loader -Encoding utf8
}

function Set-JsonProperty {
    param(
        [Parameter(Mandatory)] $Object,
        [Parameter(Mandatory)][string] $Name,
        [Parameter(Mandatory)] $Value
    )

    if ($Object.PSObject.Properties.Name -contains $Name) {
        $Object.$Name = $Value
    } else {
        $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value
    }
}

function Update-WindowsTerminalSettings {
    param([Parameter(Mandatory)][string] $SettingsPath)

    if (-not (Test-Path -LiteralPath $SettingsPath)) {
        return
    }

    Backup-File $SettingsPath

    $psGuid = "{574e775e-4f2a-5b96-ac1e-a2962a402336}"
    $schemeName = "Simona Modern"
    $settings = Get-Content -Raw -LiteralPath $SettingsPath | ConvertFrom-Json

    if ($settings.PSObject.Properties.Name -notcontains "profiles" -or -not $settings.profiles) {
        Set-JsonProperty $settings "profiles" ([pscustomobject]@{})
    }
    if ($settings.profiles.PSObject.Properties.Name -notcontains "defaults" -or -not $settings.profiles.defaults) {
        Set-JsonProperty $settings.profiles "defaults" ([pscustomobject]@{})
    }
    if ($settings.profiles.PSObject.Properties.Name -notcontains "list" -or -not $settings.profiles.list) {
        Set-JsonProperty $settings.profiles "list" @()
    }
    if ($settings.PSObject.Properties.Name -notcontains "schemes") {
        Set-JsonProperty $settings "schemes" @()
    }

    Set-JsonProperty $settings "defaultProfile" $psGuid
    Set-JsonProperty $settings "copyFormatting" "none"
    Set-JsonProperty $settings "copyOnSelect" $false

    Set-JsonProperty $settings.profiles.defaults "colorScheme" $schemeName
    Set-JsonProperty $settings.profiles.defaults "font" ([pscustomobject][ordered]@{
        face = "CaskaydiaCove Nerd Font Mono"
        size = 11.5
    })
    Set-JsonProperty $settings.profiles.defaults "padding" "8, 8, 8, 8"
    Set-JsonProperty $settings.profiles.defaults "cursorShape" "filledBox"
    Set-JsonProperty $settings.profiles.defaults "intenseTextStyle" "bright"
    Set-JsonProperty $settings.profiles.defaults "opacity" 96
    Set-JsonProperty $settings.profiles.defaults "useAcrylic" $true

    $list = @($settings.profiles.list)
    $psProfile = $list | Where-Object { $_.guid -eq $psGuid } | Select-Object -First 1
    if (-not $psProfile) {
        $psProfile = [pscustomobject][ordered]@{
            guid = $psGuid
            name = "PowerShell 7"
            commandline = "pwsh.exe"
            hidden = $false
            startingDirectory = "%USERPROFILE%"
        }
        $settings.profiles.list = @($psProfile) + $list
    } else {
        Set-JsonProperty $psProfile "name" "PowerShell 7"
        Set-JsonProperty $psProfile "commandline" "pwsh.exe"
        Set-JsonProperty $psProfile "hidden" $false
        Set-JsonProperty $psProfile "startingDirectory" "%USERPROFILE%"
    }

    $scheme = [pscustomobject][ordered]@{
        name = $schemeName
        background = "#111318"
        foreground = "#E6E8EF"
        cursorColor = "#F7768E"
        selectionBackground = "#2C3343"
        black = "#15161E"
        red = "#F7768E"
        green = "#9ECE6A"
        yellow = "#E0AF68"
        blue = "#7AA2F7"
        purple = "#BB9AF7"
        cyan = "#7DCFFF"
        white = "#A9B1D6"
        brightBlack = "#414868"
        brightRed = "#FF899D"
        brightGreen = "#B9F27C"
        brightYellow = "#FFD580"
        brightBlue = "#8DB0FF"
        brightPurple = "#C7A9FF"
        brightCyan = "#A4DFFF"
        brightWhite = "#FFFFFF"
    }

    $existingScheme = @($settings.schemes) | Where-Object { $_.name -eq $schemeName } | Select-Object -First 1
    if ($existingScheme) {
        foreach ($property in $scheme.PSObject.Properties) {
            Set-JsonProperty $existingScheme $property.Name $property.Value
        }
    } else {
        $settings.schemes = @($settings.schemes) + $scheme
    }

    $settings | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $SettingsPath -Encoding utf8
}

Write-Step "Installing command-line tools"
if (-not $SkipWinget) {
    Install-WingetPackage "Microsoft.PowerShell"
    Install-WingetPackage "JanDeDobbeleer.OhMyPosh"
    Install-WingetPackage "ajeetdsouza.zoxide"
    Sync-PathFromRegistry
} else {
    Write-Host "Skipping winget installs"
}

Write-Step "Installing PowerShell modules"
Install-PowerShellModules

Write-Step "Installing Nerd Font"
Install-OhMyPoshFont

Write-Step "Writing PowerShell profile files"
Write-ProfileFiles

if (-not $SkipTerminalSettings) {
    Write-Step "Updating Windows Terminal settings"
    Update-WindowsTerminalSettings (Join-Path $env:LOCALAPPDATA "Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json")
    Update-WindowsTerminalSettings (Join-Path $env:LOCALAPPDATA "Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json")
} else {
    Write-Host "Skipping Windows Terminal settings"
}

Write-Step "Done"
Write-Host "Restart Windows Terminal to use the new PowerShell 7 profile."
Write-Host "Backup directory: $BackupRoot"
