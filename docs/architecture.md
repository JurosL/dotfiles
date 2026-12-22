# Architecture

## Flux d'exécution

```text
bootstrap.sh / bootstrap.ps1
  1. prérequis : git, curl (apt/dnf/yum), Homebrew (macOS), winget (Windows)
  2. installe chezmoi (~/.local/bin ou winget)
  3. chezmoi init --apply <dépôt>
        |
        v
chezmoi init
  - clone le dépôt dans ~/.local/share/chezmoi
  - lit .chezmoiroot -> la source est home/
  - exécute .chezmoi.toml.tmpl -> questions -> ~/.config/chezmoi/chezmoi.toml
        |
        v
chezmoi apply (ordre garanti par les préfixes)
  run_onchange_before_00  déchiffre key.txt.age -> ~/.config/chezmoi/key.txt (passphrase, une fois)
  run_onchange_before_10  paquets système + installation de mise (+ Docker, + zsh par défaut)
  fichiers                dotfiles, templates rendus par OS, fichiers chiffrés déchiffrés
  run_onchange_after_20   mise install (outils CLI) ; Windows : raccorde $PROFILE
```

## Séparation des responsabilités

| Besoin | Où | Pourquoi |
|---|---|---|
| Paquets liés à l'OS (shell, Docker, apps graphiques) | `home/.chezmoidata/packages.yaml` | Seul le gestionnaire natif sait intégrer services, groupes et apps graphiques |
| Outils CLI avec version (kubectl, terraform...) | `home/dot_config/mise/config.toml.tmpl` | Même version sur les 3 OS, installation sans root, épinglage possible |
| Configuration | fichiers `dot_*` | Versionnés, rendus par template quand ils dépendent de l'OS |
| Variables publiques | `dot_config/shell/env.sh.tmpl`, `powershell/profile.ps1` | Lisibles dans le dépôt |
| Secrets | `dot_config/shell/encrypted_*.age`, clés chiffrées | Chiffrés avec age ; seule la clé publique est en clair |
| Réglages propres à une machine | `~/.zshrc.local`, `~/.gitconfig.local`, `config.local` SSH | Hors dépôt, chargés s'ils existent |

## Modèle de sécurité des secrets

- Une identité age (paire de clés) par personne. La clé privée est stockée dans le dépôt sous forme `key.txt.age`, chiffrée par une passphrase (mode scrypt d'age).
- Sur une nouvelle machine, la passphrase est demandée une seule fois ; la clé privée déchiffrée est écrite dans `~/.config/chezmoi/key.txt` (droits 600, ou ACL utilisateur sous Windows) et n'est jamais commitée.
- Les fichiers secrets sont chiffrés pour la clé publique (`recipient`) et déchiffrés à l'application.
- Conséquence : la sécurité repose sur la force de la passphrase. Elle doit être longue (phrase de 5 mots ou plus) et conservée dans un gestionnaire de mots de passe.

## Idempotence

- `run_onchange_` : chezmoi mémorise le hash du script rendu. Le script de paquets n'est relancé que si `packages.yaml` ou les réponses changent ; le script mise inclut le hash de sa configuration.
- `winget list`, `command -v` et `mise install` ne réinstallent pas ce qui existe déjà.
