# shellcheck shell=bash
# Aliases shared by bash and zsh.

alias ll='ls -lah'
alias ..='cd ..'
alias g='git'
alias gs='git status -sb'
alias gl='git log --oneline --graph --decorate -20'

# Kubernetes
alias k='kubectl'
alias kgp='kubectl get pods'
alias kctx='kubectl config current-context'

# Terraform
alias tf='terraform'
alias tfp='terraform plan'
alias tfv='terraform validate'
alias tff='terraform fmt -recursive'

# Dotfiles
alias dot='chezmoi'
alias dotcd='cd "$(chezmoi source-path)/.."'
