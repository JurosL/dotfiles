# Shared PowerShell profile - managed by chezmoi.
# Loaded from $PROFILE (5.1 and 7) by the line the chezmoi script adds there.

# Public variables (no secrets here)
$env:EDITOR = 'code --wait'
$env:AWS_PAGER = ''

# Load secrets from ~/.config/shell/secrets.env (KEY=VALUE lines), decrypted by chezmoi.
$secretsFile = Join-Path $HOME '.config\shell\secrets.env'
if (Test-Path $secretsFile) {
    Get-Content $secretsFile | ForEach-Object {
        if ($_ -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\s*$') {
            [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2].Trim('"', "'"), 'Process')
        }
    }
}

# Tools (activated only if installed)
if (Get-Command mise -ErrorAction SilentlyContinue) {
    (& mise activate pwsh) | Out-String | Invoke-Expression
}
if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (& starship init powershell)
}

# Aliases
Set-Alias -Name k -Value kubectl
Set-Alias -Name tf -Value terraform
Set-Alias -Name dot -Value chezmoi
function tfp { terraform plan @args }
function tfv { terraform validate @args }
function tff { terraform fmt -recursive @args }
function gs { git status -sb }
# Not "gl": it is a read-only built-in alias of Get-Location, and aliases win over functions.
function glog { git log --oneline --graph --decorate -20 }

# Machine-specific overrides, not tracked in Git.
$local = Join-Path $HOME '.config\powershell\profile.local.ps1'
if (Test-Path $local) { . $local }
