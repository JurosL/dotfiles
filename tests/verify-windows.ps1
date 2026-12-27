# Checks a Windows machine after bootstrap.ps1. Shared by the CI and Windows Sandbox.
$ErrorActionPreference = 'Stop'
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')

# PowerShell does not stop when a native command fails: check every exit code.
function Invoke-Checked([string]$Command) {
    Write-Host "> $Command"
    $global:LASTEXITCODE = 0
    Invoke-Expression $Command
    if ($LASTEXITCODE -ne 0) { throw "'$Command' failed (exit code $LASTEXITCODE)" }
}

if (-not (Test-Path "$HOME\.gitconfig")) { throw '.gitconfig missing' }
if (-not (Test-Path "$HOME\.bashrc")) { throw '.bashrc missing (Git Bash support)' }
if ((git config --global core.autocrlf) -ne 'input') { throw 'core.autocrlf is not input' }
$missing = mise ls --missing --no-header
if ($LASTEXITCODE -ne 0 -or $missing) { throw "mise tools missing: $missing" }
Invoke-Checked 'mise exec -- kubectl version --client'
Invoke-Checked 'mise exec -- terraform version'
Invoke-Checked 'mise exec -- vault version'
Invoke-Checked 'mise exec -- tflint --version'
Invoke-Checked 'mise exec -- trivy --version'
Invoke-Checked 'mise exec -- checkov --version'
Invoke-Checked 'mise exec -- node --version'
Invoke-Checked 'mise exec -- go version'
Invoke-Checked 'mise exec -- java -version'
Invoke-Checked 'mise exec -- python --version'
Invoke-Checked 'mise exec -- infracost --version'
Invoke-Checked 'mise exec -- gitleaks version'
Invoke-Checked 'mise exec -- dive --version'
Invoke-Checked 'mise exec -- crane version'
Invoke-Checked 'mise exec -- kubectl tree --help'
Invoke-Checked 'mise exec -- kubectl cost --help'
Invoke-Checked 'chezmoi verify --exclude scripts'
Write-Host 'All checks passed'
