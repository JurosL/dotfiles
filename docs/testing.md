# Tester et utiliser le système sur une machine vierge

Principe : ne jamais tester sur ta machine principale. Utilise un environnement jetable, du plus rapide au plus réaliste.

## Niveau 1 : conteneurs Linux (2 à 5 minutes)

Depuis le clone, avec Docker :

```sh
docker run --rm -it -e DOTFILES_CI=1 -v "$PWD:/src:ro" debian:stable sh -c \
  'apt-get update && apt-get install -y git curl && cp -r /src /root/d && cd /root/d && sh ./bootstrap.sh'
docker run --rm -it -e DOTFILES_CI=1 -v "$PWD:/src:ro" fedora:latest sh -c \
  'cp -r /src /root/d && cd /root/d && sh ./bootstrap.sh'
```

Pour la famille RHEL, remplace `fedora:latest` par `rockylinux/rockylinux:8`, `:9` ou `:10`, `almalinux:9` ou `quay.io/centos/centos:stream10`. N'installe pas `curl` avant : ces images le fournissent déjà, et le paquet `curl` entre en conflit avec `curl-minimal` sur EL9.

`DOTFILES_CI=1` désactive les questions, Docker, les applications graphiques, `chsh` et les secrets. Pour tester le mode interactif, retire la variable.

## Niveau 2 : CI GitHub Actions (à chaque push)

`.github/workflows/ci.yml` lance shellcheck et PSScriptAnalyzer, puis le bootstrap complet sur Ubuntu 22.04/24.04/26.04, Debian stable et oldstable, Fedora, Rocky Linux 8/9/10, AlmaLinux 9, CentOS Stream 10 et Windows. Le job Windows est bloquant et contrôle le code de sortie de chaque commande.

Le job macOS se lance à la demande (ADR-011), avant une version importante ou après un changement qui touche macOS (Homebrew, zsh, `bootstrap.sh`) :

```sh
gh workflow run ci.yml --ref <branche>
gh run watch
```

S'il est annulé après 15 minutes sans aucune étape, aucun runner n'était disponible : `gh run rerun <id> --failed`.

## Niveau 3 : VM complète (test final avant de faire confiance au dépôt)

| OS | Environnement jetable |
|---|---|
| Ubuntu / Fedora | Multipass (`multipass launch --name dot 24.04`), VirtualBox ou VM cloud |
| Windows | Windows Sandbox (Windows Pro), automatisé : voir ci-dessous ; ou VM d'évaluation Microsoft |
| macOS | Seconde session utilisateur, VM UTM (Apple Silicon) ou runner CI |

### Windows Sandbox

Depuis le clone, dans PowerShell, avec la fonctionnalité Windows Sandbox activée :

| Commande | Effet |
|---|---|
| `powershell -ExecutionPolicy Bypass -File tests\windows-sandbox\run.ps1` | Test automatique (`DOTFILES_CI=1`), verdict PASS ou FAIL, puis fermeture |
| Même commande avec `-KeepOpen` | Même test, la sandbox reste ouverte pour l'inspecter |
| Même commande avec `-Interactive` | Prépare winget, puis lance le bootstrap avec les questions |

- Rien n'est installé sur le poste : le clone est monté en lecture seule, y compris les changements non commités.
- Journaux dans `%TEMP%\dotfiles-sandbox\<date>`. Les contrôles (`tests/verify-windows.ps1`) sont les mêmes que dans la CI.
- Prévois environ 30 minutes et 4 Go de mémoire (`-MemoryInMB 3072` suffit). L'espace disque est rendu à la fermeture :

  | Scénario | Espace consommé | Libre conseillé au départ |
  |---|---|---|
  | Sans applications graphiques | environ 7 Go (mesuré) | 15 Go |
  | Avec applications graphiques | jusqu'à 15 Go (mesuré sur le poste, autres programmes compris) | 25 Go |

- Le script refuse de démarrer sous 12 Go libres, 20 Go en mode `-Interactive`. En mode automatique, il s'arrête s'il reste moins de 5 Go ; en mode `-Interactive`, il ne surveille plus rien une fois lancé.
- Après un test `-Interactive`, dans la fenêtre du bootstrap (le copier-coller est désactivé, il faut taper les commandes) :

  ```powershell
  powershell -ExecutionPolicy Bypass -File tests\verify-windows.ps1 > C:\results\verify.log
  winget list --source winget --accept-source-agreements > C:\results\apps.log
  ```

  Sans ces deux options, `winget list` attend une réponse invisible, car la question part dans le fichier.
- winget est absent de la sandbox : le script l'installe d'abord. La session y est administrateur, contrairement à un poste normal.
- Limites : Docker Desktop, WSL2 et les redémarrages ne se testent pas dans la sandbox.
- Les mesures d'espace datent du 2026-12-27, avant l'ajout de Node, Go, Java, Python et de huit applications graphiques : prévoir davantage.

### Ubuntu dans WSL2

Sur un Windows où WSL2 est déjà actif, une distribution séparée sert de machine jetable (environ 12 Go utilisés au plus haut, prévoir 20 Go libres) :

```powershell
wsl --install -d Ubuntu --name dotfiles-test --no-launch
wsl -d dotfiles-test
```

Dans Ubuntu, crée un utilisateur avec sudo, puis lance le one-liner du README. À la fin, **ce qui suit efface la distribution** :

```powershell
wsl --unregister dotfiles-test
```

## Procédure sur une machine vierge réelle

1. Prérequis : connexion internet ; compte utilisateur avec droit sudo (Linux/macOS) ou session Windows standard avec winget (App Installer à jour).
2. Lance le one-liner du README pour ton OS.
3. Réponds aux questions : identité Git (noreply GitHub par défaut), type de machine, Docker, applications graphiques.
4. Saisis la passphrase age quand elle est demandée (une fois).
5. Ouvre un nouveau terminal. Sous Linux, déconnecte-toi puis reconnecte-toi pour activer zsh et le groupe docker.
6. Vérifie :

   ```sh
   chezmoi doctor
   chezmoi verify --exclude scripts && echo OK
   mise doctor && mise ls
   kubectl version --client && terraform version && aws --version
   git config user.email
   ```

7. SSH (recommandation ADR-004) : génère une clé dédiée à cette machine avec `ssh-keygen -t ed25519`, ajoute la clé publique sur GitHub avec `gh ssh-key add`, puis teste avec `ssh -T git@github.com`.
8. Réglages propres à la machine : `~/.zshrc.local`, `~/.gitconfig.local`.

## Dépannage

| Symptôme | Cause probable | Action |
|---|---|---|
| `mise: command not found` après le bootstrap | PATH pas rechargé | Ouvrir un nouveau terminal |
| Un outil mise échoue (limite de l'API GitHub) | Trop d'appels anonymes | Exporter un `GITHUB_TOKEN` en lecture seule, puis `mise install` |
| `ansible` échoue au premier passage | uv pas encore disponible | Relancer `mise install` |
| Script PowerShell bloqué | Politique d'exécution | `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` |
| `chezmoi: age: ... no identity` | Clé privée pas déchiffrée | `chezmoi init --apply`, puis saisir la passphrase |
| Le script de paquets ne se relance pas | `run_onchange_` déjà exécuté avec le même contenu | `chezmoi state delete-bucket --bucket=entryState`, puis `chezmoi apply` |
