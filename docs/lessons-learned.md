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

## Famille RHEL et Python 3.15, 2026-12-26

Bootstrap complet en conteneurs (`DOTFILES_CI=1`), 36 outils mise, `chezmoi verify` OK :

| Image | Durée totale |
|---|---|
| `rockylinux/rockylinux:8` | 1159 s |
| `rockylinux/rockylinux:9` | 677 s |
| `rockylinux/rockylinux:10` | 855 s |
| `almalinux:9` | 714 s |
| `quay.io/centos/centos:stream10` | 673 s |

Durées indicatives : plusieurs tests en parallèle sur une connexion lente.

Après le correctif `checkov` ci-dessous, même test réussi (36 outils) sur `debian:stable`, `debian:oldstable`, `ubuntu:22.04`, `ubuntu:24.04`, `ubuntu:26.04`, `fedora:latest` et `rockylinux/rockylinux:9`.

- Bug : sur EL9, `dnf install curl` échoue, car l'image fournit `curl-minimal`. Correctif : installer seulement les commandes manquantes (ADR-010).
- Bug : sur Fedora 45, `checkov` échouait, car sa dépendance `pycares` n'a pas de paquet précompilé pour Python 3.15 et la compilation demande les en-têtes Python. Correctif : `install_env = { UV_PYTHON = "3.13" }` pour cet outil seulement.
- Leçon : avec des versions "latest", un bootstrap qui passait le 2026-12-22 peut casser sans aucun changement dans le dépôt. L'épinglage (ADR-005) reste à faire.
- Leçon : cinq bootstraps en parallèle ont saturé la mémoire de Docker Desktop ; la copie du dépôt était incomplète et le test échouait pour une fausse raison. Se limiter à trois ou quatre et vérifier la copie.
- `get.docker.com` reconnaît Rocky Linux et AlmaLinux (vérifié avec `--dry-run`, installation réelle non testée).

## Premier bootstrap Windows réel en CI, 2026-12-26

- Bootstrap complet réussi sur `windows-latest`, 34 outils installés par mise.
- Bug : `checkov` s'installait mais ne démarrait pas (`No module named 'checkov'`). Le `checkov.cmd` du paquet lance le premier `python` du PATH, pas celui de son environnement. Correctif : un `postinstall` mise réécrit ce lanceur après chaque installation.
- Le job était pourtant vert : PowerShell ne s'arrête pas quand une commande native échoue au milieu d'un script. Chaque commande passe maintenant par `Invoke-Checked`, et le job est bloquant.
- Leçon : un job vert ne prouve que ce qu'il contrôle. Lire le journal du premier passage.

## Premier bootstrap dans Windows Sandbox, 2026-12-26

Bootstrap réussi en 20 minutes (Windows vierge, 3 Go de mémoire), 34 outils mise, tous les contrôles OK. Deux bugs invisibles en CI, corrigés :

- Lancé avec `-ExecutionPolicy Bypass`, comme le demande le README, `bootstrap.ps1` s'arrêtait tout de suite : `Set-ExecutionPolicy -Scope CurrentUser` enregistre le réglage, mais signale une erreur quand une politique plus spécifique est active. Cette erreur précise est maintenant ignorée.
- La source winget `msstore` était en erreur (`0x8a15003b`), et winget refusait alors d'installer un paquet pourtant trouvé dans la source `winget`. Les commandes utilisent maintenant `--source winget`.
- Le client OpenSSH est absent de la sandbox : le script de vérifications le signale, sans l'installer.
- Leçon : un runner CI n'est pas une machine vierge ; winget et la politique d'exécution y sont déjà configurés.

## Job macOS instable en CI, 2026-12-26

- Le job macOS était annulé quand aucun runner n'était libre, ce qui mettait `main` en rouge sans bug. Il se lance maintenant à la demande (ADR-011).
- Leçon : regarder si un job a exécuté des étapes avant de chercher un bug. Zéro étape = problème de runner, pas de code.

## Test interactif dans Windows Sandbox, 2026-12-27

- Résultat : tous les contrôles OK. Git, chezmoi, mise, PowerShell 7, Windows Terminal, VS Code et la police JetBrainsMono Nerd Font figurent dans `winget list` ; VS Code et PowerShell 7 vus à l'écran. Docker non installé, volontairement.
- Durée : moins d'une heure entre le lancement du bootstrap et la fin des contrôles, questions comprises. Non chronométré plus précisément.
- Espace disque : 20,4 Go libres au départ, environ 5 Go au plus bas. L'estimation de 8 à 10 Go était trop basse.
- Piège : `winget list > fichier` reste bloqué sur l'accord de la source `msstore`, invisible une fois la sortie redirigée. Utiliser `--source winget --accept-source-agreements`.
- Prompt de PowerShell 7 affiché correctement, confirmé à l'écran.

## Bootstrap dans Ubuntu WSL2, 2026-12-27

Distribution temporaire `dotfiles-test` (Ubuntu 26.04, WSL 3.0.5, utilisateur sudo non root), one-liner du README, puis suppression.

- Mode CI : réussi en 20 minutes sur une connexion lente, 46 outils mise, tous les contrôles de la CI OK, plus ansible et ansible-lint. bash et zsh trouvent les outils.
- Mode normal : applications graphiques ignorées sous WSL comme prévu ; mise à jour finale OK (178 paquets) ; `chezmoi verify` OK.
- `wsl --install --no-launch` enregistre bien la distribution et renvoie 0 quand WSL2 est déjà actif. Non testé : un Windows sans WSL2, l'élévation UAC, le code de retour quand un redémarrage est nécessaire.
- Point d'attention : WSL ajoute le PATH de Windows. `docker` y est trouvé si Docker Desktop est installé, donc le script n'installe pas Docker dans Ubuntu. Il faut alors activer l'intégration WSL de cette distribution dans Docker Desktop.
- Piège : les réponses de l'init sont conservées. Après un premier passage avec `DOTFILES_CI=1`, `docker` et `gui` restent à `false` ; les modifier dans `~/.config/chezmoi/chezmoi.toml`.
- `chsh` échoue sans bloquer quand l'utilisateur n'a pas de mot de passe (cas de ce test).

## À compléter après le premier test en VM

- Temps total mesuré :
- Problèmes rencontrés :
- Ce que je ferais autrement :
