# bootstrap.ps1 - Windows 10/11 (Windows PowerShell 5.1 or PowerShell 7).
#
# Remote usage (fresh machine, in a normal - non elevated - PowerShell window):
#   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
#   irm https://raw.githubusercontent.com/JurosL/dotfiles/main/bootstrap.ps1 | iex
#
# Local usage (repository already cloned):
#   powershell -ExecutionPolicy Bypass -File .\bootstrap.ps1
#
# Environment overrides:
#   $env:DOTFILES_REPO    GitHub "owner/name" of the repository (default: JurosL/dotfiles)
#   $env:DOTFILES_BRANCH  branch to apply (default: main)
#
# The script installs the prerequisites (Git, chezmoi) with winget, then hands
# over to chezmoi: packages, mise tools, dotfiles and secrets.

$ErrorActionPreference = 'Stop'

$Repo   = if ($env:DOTFILES_REPO)   { $env:DOTFILES_REPO }   else { 'JurosL/dotfiles' }
$Branch = if ($env:DOTFILES_BRANCH) { $env:DOTFILES_BRANCH } else { 'main' }

function Write-Step($Message) { Write-Host "[bootstrap] $Message" -ForegroundColor Cyan }

function Update-SessionPath {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user    = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machine;$user"
}

# --source winget: a failing msstore source must not block the installation.
function Install-WingetPackage([string]$Id) {
    winget list --id $Id --exact --source winget --accept-source-agreements *> $null
    if ($LASTEXITCODE -eq 0) {
        Write-Step "$Id already installed"
        return
    }
    Write-Step "Installing $Id"
    winget install --id $Id --exact --source winget --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { throw "winget failed to install $Id (exit code $LASTEXITCODE)" }
}

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw 'winget is missing. Install or update "App Installer" from the Microsoft Store, then run this script again.'
}

# Allow local scripts (chezmoi run_ scripts) for the current user only.
# RemoteSigned still requires downloaded scripts to be signed.
$policy = Get-ExecutionPolicy -Scope CurrentUser
if ($policy -eq 'Undefined' -or $policy -eq 'Restricted' -or $policy -eq 'AllSigned') {
    Write-Step 'Setting execution policy to RemoteSigned for the current user'
    try {
        Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
    } catch {
        # The setting is saved, but PowerShell reports an error because this window
        # runs with a more specific policy (-ExecutionPolicy Bypass, as documented above).
        if ($_.FullyQualifiedErrorId -notlike 'ExecutionPolicyOverride*') { throw }
    }
}

Install-WingetPackage 'Git.Git'
Install-WingetPackage 'twpayne.chezmoi'
Update-SessionPath

$chezmoi = Get-Command chezmoi -ErrorAction SilentlyContinue
if (-not $chezmoi) { throw 'chezmoi is not on PATH yet. Open a new PowerShell window and run the script again.' }

# Local mode: the script runs from a clone that contains .chezmoiroot.
if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot '.chezmoiroot'))) {
    Write-Step "Applying from local clone: $PSScriptRoot"
    & chezmoi init --apply --source $PSScriptRoot
} else {
    Write-Step "Applying from https://github.com/$Repo (branch $Branch)"
    & chezmoi init --apply --branch $Branch "https://github.com/$Repo.git"
}
if ($LASTEXITCODE -ne 0) { throw "chezmoi failed (exit code $LASTEXITCODE)" }

Write-Step 'Done. Open a new terminal (PowerShell 7 / Windows Terminal) to load the new profile.'
