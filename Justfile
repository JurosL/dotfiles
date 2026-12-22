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

# Lint shell scripts (requires shellcheck)
lint:
    shellcheck bootstrap.sh
