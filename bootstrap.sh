#!/bin/sh
# bootstrap.sh - Linux (Debian/Ubuntu, Fedora, and the RHEL 8+ family: Rocky Linux,
# AlmaLinux, CentOS Stream) and macOS.
#
# Remote usage (fresh machine):
#   sh -c "$(curl -fsSL https://raw.githubusercontent.com/JurosL/dotfiles/main/bootstrap.sh)"
#
# Local usage (repository already cloned):
#   ./bootstrap.sh
#
# Environment overrides:
#   DOTFILES_REPO    GitHub "owner/name" of the repository (default: JurosL/dotfiles)
#   DOTFILES_BRANCH  branch to apply (default: main)
#
# The script only installs the prerequisites (git, curl, Homebrew on macOS) and
# chezmoi. chezmoi then takes over: packages, mise tools, dotfiles and secrets.

set -eu

DOTFILES_REPO="${DOTFILES_REPO:-JurosL/dotfiles}"
DOTFILES_BRANCH="${DOTFILES_BRANCH:-main}"
BIN_DIR="${HOME}/.local/bin"

log() { printf '\033[1;34m[bootstrap]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[bootstrap] ERROR:\033[0m %s\n' "$*" >&2; exit 1; }

# Use sudo only when not already root.
if [ "$(id -u)" -eq 0 ]; then SUDO=""; else SUDO="sudo"; fi

install_prerequisites() {
  case "$(uname -s)" in
    Linux)
      if command -v apt-get >/dev/null 2>&1; then
        log "Debian/Ubuntu detected: installing git, curl, ca-certificates"
        $SUDO apt-get update -y
        $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y git curl ca-certificates
      elif command -v dnf >/dev/null 2>&1; then
        # EL9 images (Rocky, AlmaLinux) ship curl-minimal, which provides the curl
        # command but conflicts with the curl package: install only what is missing.
        for tool in git curl; do
          if ! command -v "${tool}" >/dev/null 2>&1; then
            log "Fedora/RHEL family detected: installing ${tool}"
            $SUDO dnf install -y "${tool}"
          fi
        done
      elif command -v yum >/dev/null 2>&1; then
        die "CentOS/RHEL 7 is end-of-life and not supported: use version 8 or later."
      else
        die "Unsupported Linux distribution: no apt-get or dnf found."
      fi
      ;;
    Darwin)
      if ! command -v brew >/dev/null 2>&1; then
        log "macOS detected: installing Homebrew (also installs the Xcode Command Line Tools)"
        NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
      fi
      # Apple Silicon and Intel prefixes differ.
      if [ -x /opt/homebrew/bin/brew ]; then eval "$(/opt/homebrew/bin/brew shellenv)"; fi
      if [ -x /usr/local/bin/brew ]; then eval "$(/usr/local/bin/brew shellenv)"; fi
      command -v git >/dev/null 2>&1 || brew install git
      ;;
    *)
      die "Unsupported OS: $(uname -s). On Windows, use bootstrap.ps1."
      ;;
  esac
}

install_chezmoi() {
  if command -v chezmoi >/dev/null 2>&1; then
    CHEZMOI="$(command -v chezmoi)"
    log "chezmoi already installed: ${CHEZMOI}"
    return
  fi
  log "Installing chezmoi into ${BIN_DIR}"
  mkdir -p "${BIN_DIR}"
  sh -c "$(curl -fsSL https://get.chezmoi.io)" -- -b "${BIN_DIR}"
  CHEZMOI="${BIN_DIR}/chezmoi"
}

main() {
  install_prerequisites
  install_chezmoi
  export PATH="${BIN_DIR}:${PATH}"

  # Local mode: the script runs from a clone that contains .chezmoiroot.
  script_dir="$(cd "$(dirname "$0")" 2>/dev/null && pwd || true)"
  if [ -n "${script_dir}" ] && [ -f "${script_dir}/.chezmoiroot" ]; then
    log "Applying from local clone: ${script_dir}"
    exec "${CHEZMOI}" init --apply --source "${script_dir}"
  fi

  log "Applying from https://github.com/${DOTFILES_REPO} (branch ${DOTFILES_BRANCH})"
  exec "${CHEZMOI}" init --apply --branch "${DOTFILES_BRANCH}" "https://github.com/${DOTFILES_REPO}.git"
}

main "$@"
