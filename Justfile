# Day-to-day commands, available after the first bootstrap (just is installed by mise).
# Run `just` to list the recipes.

set windows-shell := ["pwsh", "-NoLogo", "-NoProfile", "-Command"]

default:
    @just --list

# Show what chezmoi would change in $HOME
diff:
    chezmoi diff

# Apply the repository to $HOME (packages, tools, dotfiles)
apply:
    chezmoi apply --verbose

# Pull the latest version of the repository and apply it
update:
    chezmoi update --verbose

# Install or upgrade the CLI tools declared in mise
tools:
    mise install
    mise upgrade

# Upgrade every app and system package of the machine
[windows]
upgrade:
    winget upgrade --all --source winget --silent --accept-package-agreements --accept-source-agreements

# Upgrade every app and system package of the machine
[macos]
upgrade:
    brew update
    brew upgrade

# Upgrade every app and system package of the machine
[linux]
upgrade:
    if command -v apt-get >/dev/null; then sudo apt-get update && sudo apt-get upgrade --with-new-pkgs -y; else sudo dnf upgrade -y; fi
    if command -v flatpak >/dev/null; then sudo flatpak update -y; fi

# Check the health of chezmoi and mise
doctor:
    chezmoi doctor
    mise doctor

# Encrypt a file with age and add it to the repository: just add-secret <path>
add-secret file:
    chezmoi add --encrypt {{file}}

# Edit the encrypted secrets file (decrypted only in a temporary file)
edit-secrets:
    chezmoi edit --apply ~/.config/shell/secrets.env

# Lint the repository: shell scripts and GitHub Actions workflows
lint:
    shellcheck bootstrap.sh home/dot_config/shell/aliases.sh home/dot_bash_profile
    actionlint
