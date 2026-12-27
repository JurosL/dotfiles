# dotfiles

Bootstrap reproductible d'un poste de travail DevOps sur Linux (Debian/Ubuntu, Fedora, Rocky Linux, AlmaLinux, CentOS Stream et RHEL 8 ou plus), macOS et Windows : paquets système, outils CLI versionnés, dotfiles et secrets chiffrés, en une commande.

| Couche | Outil | Rôle |
|---|---|---|
| Orchestration, dotfiles, templates par OS | [chezmoi](https://www.chezmoi.io) | Applique le dépôt dans `$HOME`, lance les scripts d'installation |
| Secrets | [age](https://age-encryption.org) (intégré à chezmoi) | Chiffre les fichiers sensibles stockés sur GitHub |
| Outils CLI versionnés | [mise](https://mise.jdx.dev) | kubectl, helm, argocd, terraform, terragrunt, aws-cli, vault, gh, et les outils de lint, validation et sécurité (tflint, trivy, checkov, kubeconform, hadolint, actionlint...) : voir [docs/devops-tools.md](docs/devops-tools.md) |
| Paquets système | apt, dnf, Homebrew, winget, Flathub | git, zsh, Docker, WSL2 (Windows), terminal, éditeurs, navigateur, clients SSH et bases de données |

## Installation sur une machine vierge

Linux et macOS :

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/JurosL/dotfiles/main/bootstrap.sh)"
```

Windows (PowerShell, session non élevée) :

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
irm https://raw.githubusercontent.com/JurosL/dotfiles/main/bootstrap.ps1 | iex
```

Le bootstrap pose quelques questions une seule fois (identité Git, type de machine, Docker, applications graphiques), puis demande la passphrase age pour déchiffrer les secrets. Ouvre ensuite un nouveau terminal.

Depuis un clone local : `./bootstrap.sh` ou `powershell -ExecutionPolicy Bypass -File .\bootstrap.ps1`.

## Utilisation quotidienne

| Action | Commande |
|---|---|
| Voir les écarts entre le dépôt et `$HOME` | `chezmoi diff` ou `just diff` |
| Récupérer et appliquer la dernière version | `chezmoi update` ou `just update` |
| Modifier un dotfile | `chezmoi edit --apply ~/.zshrc` |
| Ajouter un fichier | `chezmoi add ~/.config/xxx` |
| Ajouter un fichier chiffré | `chezmoi add --encrypt <fichier>` |
| Aller dans le dépôt | `chezmoi cd` |
| Mettre à jour les outils CLI | `just tools` |
| Mettre à jour toutes les applications et tous les paquets système | `just upgrade` |

## Arborescence

```text
.
├── bootstrap.sh / bootstrap.ps1     # amorçage : prérequis + chezmoi init --apply
├── Justfile                         # commandes quotidiennes
├── secrets.env.example              # modèle des variables secrètes (valeurs factices)
├── .chezmoiroot                     # indique à chezmoi que la source est dans home/
├── .github/workflows/ci.yml         # test du bootstrap sur Ubuntu, Debian, Fedora, famille RHEL, Windows ; macOS à la demande
├── docs/                            # architecture, décisions, implémentation, tests
└── home/                            # = $HOME (convention de nommage chezmoi)
    ├── .chezmoi.toml.tmpl           # questions posées à l'init + config age
    ├── .chezmoiignore               # fichiers exclus selon l'OS
    ├── .chezmoidata/packages.yaml   # paquets système par gestionnaire
    ├── run_onchange_before_00-*     # déchiffrement de l'identité age (une fois)
    ├── run_onchange_before_10-*     # paquets système (apt/dnf/brew/winget)
    ├── run_onchange_after_20-*      # mise install + raccordement du profil PowerShell
    ├── run_onchange_after_40-*      # mise à jour des applications et paquets système
    ├── dot_zshrc, dot_bashrc        # shells POSIX
    ├── dot_gitconfig.tmpl           # Git (identité et helper par OS)
    ├── private_dot_ssh/config.tmpl  # client SSH (sans clé)
    └── dot_config/
        ├── mise/config.toml.tmpl    # outils CLI
        ├── shell/                   # env.sh public, aliases.sh, secrets.env chiffré
        ├── powershell/profile.ps1   # profil PowerShell partagé
        ├── starship.toml            # prompt
        └── git/ignore               # gitignore global
```

## Documentation

- [Architecture](docs/architecture.md)
- [Décisions techniques](docs/decisions.md)
- [Implémentation et mise en place des secrets](docs/implementation.md)
- [Outils DevOps : inventaire, dry-run et lint](docs/devops-tools.md)
- [Procédure de test sur machine vierge](docs/testing.md)
- [Retour d'expérience](docs/lessons-learned.md)
