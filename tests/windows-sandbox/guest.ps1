# Runs INSIDE Windows Sandbox, started by run.ps1. Never run it on a real machine.
# C:\repo    = the clone, read-only
# C:\results = logs and verdict, shared with the host
param([switch]$Interactive, [switch]$KeepOpen)
$ErrorActionPreference = 'Stop'
if ($env:USERNAME -ne 'WDAGUtilityAccount') { throw 'This script only runs inside Windows Sandbox.' }

$results = 'C:\results'
function Write-Status([string]$Message) {
    $line = "$(Get-Date -Format 'HH:mm:ss') $Message"
    Write-Host $line -ForegroundColor Cyan
    Add-Content -Path "$results\status.log" -Value $line
}

# cmd handles the redirection: PowerShell 5.1 turns native stderr into errors.
function Invoke-Logged([string]$Name, [string]$Script) {
    Write-Status "$Name started"
    cmd.exe /c "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$Script`" > $results\$Name.log 2>&1"
    if ($LASTEXITCODE -ne 0) { throw "$Name failed (exit code $LASTEXITCODE), see $Name.log" }
    Write-Status "$Name OK"
}

$verdict = 'FAIL'
try {
    # Windows Sandbox ships without winget, a prerequisite of bootstrap.ps1.
    Write-Status 'winget installation started'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Install-PackageProvider -Name NuGet -Force | Out-Null
    Install-Module -Name Microsoft.WinGet.Client -Repository PSGallery -Force
    Repair-WinGetPackageManager -AllUsers
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
    Write-Status "winget $(winget --version)"

    # chezmoi needs a writable source, and Git refuses a clone owned by another user.
    $clone = "$HOME\dotfiles"
    Copy-Item -Path 'C:\repo' -Destination $clone -Recurse -Force

    if ($Interactive) {
        Write-Status 'Ready: answer the questions in the new window'
        Start-Process powershell.exe -WorkingDirectory $clone -ArgumentList '-NoExit -ExecutionPolicy Bypass -File .\bootstrap.ps1'
        return
    }

    $env:DOTFILES_CI = '1'
    Invoke-Logged 'bootstrap' "$clone\bootstrap.ps1"
    Invoke-Logged 'verify' "$clone\tests\verify-windows.ps1"
    $verdict = 'PASS'
} catch {
    Write-Status "ERROR: $($_.Exception.Message)"
} finally {
    if (-not $Interactive) {
        Write-Status "Result: $verdict"
        Set-Content -Path "$results\result.txt" -Value $verdict
        if (-not $KeepOpen) { Stop-Computer -Force }
    }
}
