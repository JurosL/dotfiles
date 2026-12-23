# Retour d'expérience

## Création (2026-12-17)

- `chezmoi execute-template --promptBool` découpe ses arguments sur les virgules : un texte de question contenant une virgule casse le test non interactif. Les questions n'en contiennent plus.
- Un script `run_` qui se rend vide n'est pas exécuté : on garde donc les variantes `.sh` et `.ps1` côte à côte, chacune protégée par une condition sur `.chezmoi.os`.
- Le profil PowerShell se trouve sous `Documents`, que OneDrive peut rediriger. Le profil versionné vit dans `~/.config/powershell` et `$PROFILE` le charge par une ligne ajoutée au moment de l'exécution.

- Avec `core.autocrlf=true` (Git pour Windows), les scripts shell risquaient de passer en CRLF dans un clone Windows. `.gitattributes` force donc LF partout.

## Test en conteneurs (niveau 1), 2026-12-22

Contexte : Docker Desktop 29.9.2 sous Windows, mode `DOTFILES_CI=1`, contenu exact de l'index Git exporté avec `git checkout-index`.

| Image | Résultat | Durée totale | `mise install` |
|---|---|---|---|
| `debian:stable` | bootstrap OK, 15/15 outils | 192 s | 92 s |
| `fedora:latest` | bootstrap OK, 15/15 outils | 375 s (lancé en parallèle du test Debian) | 93 s |

- `kubectl`, `terraform`, `helm` et `aws` sont dans le PATH après le bootstrap.
- Bug trouvé : en mode local (`chezmoi init --source <clone>`), chezmoi ne gardait pas l'emplacement de la source. `chezmoi verify`, `apply` et `update` cherchaient ensuite `~/.local/share/chezmoi` et échouaient. Correctif : `sourceDir = {{ .chezmoi.workingTree | quote }}` dans `home/.chezmoi.toml.tmpl`, avec `workingTree` (racine du dépôt) et non `sourceDir`, qui pointe vers `home/` à cause de `.chezmoiroot`. Retest Debian : `chezmoi verify` et `chezmoi apply --dry-run` OK, 20 fichiers gérés.
- Leçon : vérifier ce qui se passe après le bootstrap (`chezmoi verify`, `chezmoi update`), pas seulement le code de sortie du bootstrap.

## Prise en charge de Windows et outils DevOps, 2026-12-23

- Bug : sous PowerShell, `gl` est un alias intégré en lecture seule vers `Get-Location`, et un alias passe avant une fonction. La fonction `gl` du profil n'était jamais appelée ; elle s'appelle maintenant `glog`. Leçon : vérifier `Get-Alias <nom>` avant de nommer une fonction PowerShell courte.
- `core.autocrlf = true` sous Windows convertit les scripts en CRLF à l'extraction, ce qui les casse dans les conteneurs. Passé à `input` partout (ADR-007).
- Git Bash partage `$HOME` avec PowerShell : `.bashrc` et `.bash_profile` sont maintenant déployés sous Windows (ADR-008). Piège évité : définir `XDG_DATA_HOME` dans Git Bash aurait fait chercher à mise ses outils ailleurs que dans `%LOCALAPPDATA%\mise`.
- Debian charge déjà `~/.bashrc` depuis `~/.profile` : le nouveau `.bash_profile` l'aurait chargé deux fois. Protection par une variable non exportée dans `.bashrc`.
- Ajout de 19 outils (vault, terragrunt, argocd, eksctl, tflint, trivy, checkov, kubeconform, hadolint, actionlint...). Leur prise en charge de Windows a été vérifiée dans les registres mise et aqua avant l'ajout. ansible-lint n'est pas dans le registre mise : backend explicite `pipx:ansible-lint`, hors Windows.
- Tests Windows sans toucher au poste : binaire chezmoi officiel (checksum vérifié) dans un dossier temporaire, `--destination` et `--config` isolés, rendu des templates, analyse syntaxique PowerShell (0 erreur), script de vérifications lancé sans droits administrateur (lecture seule).

## À compléter après le premier test en VM

- Temps total mesuré :
- Problèmes rencontrés :
- Ce que je ferais autrement :
