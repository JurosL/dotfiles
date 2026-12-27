# Tests bootstrap.ps1 on a blank Windows, in Windows Sandbox. Nothing is installed on the host.
#
#   powershell -ExecutionPolicy Bypass -File tests\windows-sandbox\run.ps1                automatic test
#   powershell -ExecutionPolicy Bypass -File tests\windows-sandbox\run.ps1 -KeepOpen      same, sandbox left open
#   powershell -ExecutionPolicy Bypass -File tests\windows-sandbox\run.ps1 -Interactive   you answer the questions
param(
    [switch]$Interactive,
    [switch]$KeepOpen,
    [int]$MemoryInMB = 4096,
    [int]$TimeoutMinutes = 45,
    [int]$MinFreeGB = 5      # the sandbox disk lives on the system drive: stop before filling it
)
$ErrorActionPreference = 'Stop'

function Get-FreeGB { [math]::Round((Get-PSDrive $env:SystemDrive[0]).Free / 1GB, 1) }
function Get-Sandbox { Get-Process -Name 'WindowsSandbox*' -ErrorAction SilentlyContinue }

$exe = "$env:SystemRoot\System32\WindowsSandbox.exe"
if (-not (Test-Path $exe)) { throw 'Windows Sandbox is not enabled (optional feature Containers-DisposableClientVM).' }
if (Get-Sandbox) { throw 'A sandbox is already open: close it first.' }
# Measured: about 7 GB for the automatic test, up to 15 GB with the GUI apps.
$neededGB = $MinFreeGB + $(if ($Interactive) { 15 } else { 7 })
if ((Get-FreeGB) -lt $neededGB) { throw "Only $(Get-FreeGB) GB free on $env:SystemDrive, $neededGB GB needed." }

$repo = (Resolve-Path "$PSScriptRoot\..\..").Path
$results = Join-Path $env:TEMP "dotfiles-sandbox\$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Path $results | Out-Null

$guestArgs = ''
if ($Interactive) { $guestArgs += ' -Interactive' }
if ($KeepOpen) { $guestArgs += ' -KeepOpen' }
$esc = { param($s) [Security.SecurityElement]::Escape($s) }
$wsb = Join-Path $results 'dotfiles.wsb'
@"
<Configuration>
  <Networking>Enable</Networking>
  <ClipboardRedirection>Disable</ClipboardRedirection>
  <AudioInput>Disable</AudioInput>
  <VideoInput>Disable</VideoInput>
  <PrinterRedirection>Disable</PrinterRedirection>
  <MemoryInMB>$MemoryInMB</MemoryInMB>
  <MappedFolders>
    <MappedFolder>
      <HostFolder>$(& $esc $repo)</HostFolder>
      <SandboxFolder>C:\repo</SandboxFolder>
      <ReadOnly>true</ReadOnly>
    </MappedFolder>
    <MappedFolder>
      <HostFolder>$(& $esc $results)</HostFolder>
      <SandboxFolder>C:\results</SandboxFolder>
      <ReadOnly>false</ReadOnly>
    </MappedFolder>
  </MappedFolders>
  <LogonCommand>
    <Command>cmd.exe /c start "dotfiles" powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\repo\tests\windows-sandbox\guest.ps1$guestArgs</Command>
  </LogonCommand>
</Configuration>
"@ | Set-Content -Path $wsb -Encoding UTF8

Write-Host "Logs: $results ($(Get-FreeGB) GB free)"
Start-Process -FilePath $exe -ArgumentList "`"$wsb`""
if ($Interactive) { return }

$deadline = (Get-Date).AddMinutes($TimeoutMinutes)
$status = Join-Path $results 'status.log'
$result = Join-Path $results 'result.txt'
$shown = 0
$problem = $null
while (-not (Test-Path $result)) {
    Start-Sleep -Seconds 5
    if (Test-Path $status) {
        $lines = @(Get-Content $status)
        $lines | Select-Object -Skip $shown
        $shown = $lines.Count
    }
    if ((Get-Date) -gt $deadline) { $problem = "timeout after $TimeoutMinutes min" }
    elseif ((Get-FreeGB) -lt $MinFreeGB) { $problem = "less than $MinFreeGB GB free on the host" }
    if ($problem) {
        # No sandbox was open before this run, so these processes are ours.
        Get-Sandbox | Stop-Process -Force -ErrorAction SilentlyContinue
        Write-Host "FAIL: $problem. Logs: $results"
        exit 1
    }
}
Get-Content $status | Select-Object -Skip $shown
$verdict = (Get-Content $result -Raw).Trim()
Write-Host "$verdict. Logs: $results"
if ($verdict -ne 'PASS') { exit 1 }
