# Décisions techniques (ADR courts)

## ADR-001 : chezmoi comme orchestrateur

- Contexte : il faut un seul outil qui gère dotfiles, différences par OS, secrets et scripts, y compris sous Windows natif.
- Options : GNU Stow (pas de Windows, pas de templates, pas de secrets), yadm (dépend de bash, Windows via WSL seulement), dépôt Git nu + scripts maison (tout à écrire), `mise bootstrap`, chezmoi.
- Décision : chezmoi. Binaire unique, Windows natif, templates Go, chiffrement age intégré (pas besoin du binaire `age` pour déchiffrer), scripts `run_onchange_`, one-liner officiel.
- Conséquence : il faut apprendre la convention de nommage (`dot_`, `private_`, `encrypted_`, `run_onchange_`).

## ADR-002 : mise pour les outils CLI, gestionnaire natif pour le système

- Contexte : kubectl, terraform, helm, aws-cli doivent avoir la même version partout ; Docker, zsh et les applications graphiques dépendent de l'OS.
- Décision : mise (backends aqua et GitHub releases, multi-OS, sans root) pour les CLI ; apt, dnf, Homebrew et winget pour le reste.
- Alternative écartée pour l'instant : `mise bootstrap` (paquets, dotfiles et services déclarés dans `mise.toml`). La fonction est documentée sur mise.jdx.dev, mais elle est plus récente que chezmoi, en particulier pour les secrets. À réévaluer : elle pourrait remplacer les scripts de paquets à terme.

## ADR-003 : age plutôt que SOPS pour les fichiers du poste

- age suffit pour chiffrer des fichiers entiers et chezmoi l'intègre nativement.
- SOPS reste utile pour chiffrer des valeurs dans du YAML/JSON dans des projets (Kubernetes, Terraform) ; il est installé par mise et peut réutiliser la même identité age.

## ADR-004 : clés SSH, une par machine (recommandé) ou chiffrées dans le dépôt

- Plus sûr : générer une clé par machine et l'enregistrer sur GitHub. Une machine perdue se révoque seule.
- Plus pratique : chiffrer une clé partagée avec `chezmoi add --encrypt`. Une fuite de la passphrase expose alors toutes les machines.
- Décision par défaut : une clé par machine ; seule la configuration SSH est versionnée.

## ADR-005 : versions "latest" au départ, épinglage ensuite

- Les versions ne sont pas épinglées dans la première version pour ne pas figer des numéros non vérifiés.
- Étape suivante : épingler avec `mise use -g outil@version`, puis committer, pour que deux machines aient exactement les mêmes versions.

## ADR-006 : Ansible pas installé sous Windows

- Ansible ne supporte pas Windows comme nœud de contrôle. Sous Windows, utiliser WSL (Ubuntu) et y lancer `bootstrap.sh`.

## ADR-007 : `core.autocrlf = input` sur tous les OS, y compris Windows

- Contexte : avec `autocrlf = true` (valeur par défaut de Git pour Windows), les fichiers passent en CRLF à l'extraction. Les scripts shell, Dockerfiles et entrypoints copiés dans un conteneur Linux échouent alors (`/bin/sh^M: not found`).
- Décision : `input` partout (LF dans le dépôt et sur le disque). Les dépôts qui ont vraiment besoin de CRLF (scripts `.bat`/`.cmd`) le déclarent dans leur `.gitattributes`, qui l'emporte sur `core.autocrlf`.
- Conséquence : les éditeurs Windows doivent accepter LF, ce que VS Code et PowerShell font.

## ADR-008 : Git Bash pris en charge sous Windows

- Contexte : Git Bash est souvent le shell quotidien sous Windows (et celui de nombreux outils, dont les agents de code). Il partage `$HOME` avec PowerShell.
- Décision : `.bashrc`, `.bash_profile`, `aliases.sh` et `env.sh` sont déployés sous Windows ; seul `.zshrc` est exclu. `mise activate bash` fonctionne sous Git Bash d'après la documentation de mise.
- Point d'attention : `env.sh` ne définit pas `XDG_DATA_HOME` sous Windows. Sinon, mise chercherait ses outils dans `~/.local/share/mise` au lieu de `%LOCALAPPDATA%\mise` et réinstallerait tout.

## ADR-009 : réglages système Windows signalés, pas imposés

- ssh-agent, chemins longs (`LongPathsEnabled`) et WSL2 demandent des droits administrateur, et WSL2 un redémarrage.
- Décision : `run_onchange_after_30-windows-checks.ps1` corrige ssh-agent et les chemins longs dans une session administrateur ; sinon il affiche la commande à lancer, sans échouer. WSL2 est traité par l'ADR-012.
- Git utilise OpenSSH de Windows (`core.sshCommand`) pour profiter du service ssh-agent, au lieu du `ssh.exe` fourni avec Git.

## ADR-010 : famille RHEL prise en charge à partir de la version 8

- Contexte : Rocky Linux, AlmaLinux et CentOS Stream utilisent `dnf` comme Fedora, mais les images EL9 fournissent `curl-minimal`, en conflit avec le paquet `curl`.
- Décision : `bootstrap.sh` n'installe `git` et `curl` que si la commande manque, et `curl` ne figure plus dans la liste `dnf`. Pas de `--allowerasing`, qui remplacerait des paquets du système.
- CentOS/RHEL 7 est refusé avec un message explicite : fin de vie, et le script de paquets ne gérait déjà pas `yum`.

## ADR-011 : job CI macOS lancé à la demande

- Contexte : le 2026-12-26, sur 7 exécutions, le job macOS a réussi 5 fois (moins de 2 minutes, après 0 à 10 minutes d'attente) et a été annulé 2 fois après 15 minutes sans runner. La CI apparaissait alors en échec sans aucun bug.
- macOS ne se teste pas en conteneur : un conteneur partage le noyau Linux de l'hôte. La licence d'Apple limite aussi les VM macOS au matériel Apple.
- Décision : le job reste dans `ci.yml`, avec les mêmes étapes que Linux, mais ne tourne que sur `workflow_dispatch`.
- Conséquence : une régression propre à macOS n'est plus détectée automatiquement. Lancer le job avant de fusionner un changement qui touche macOS.

## ADR-012 : WSL2 installé automatiquement sous Windows

- Contexte : Docker Desktop et Ansible ont besoin de WSL2 ; la simple détection laissait une étape manuelle.
- Décision : sans distribution WSL2, le script lance `wsl --install --no-launch -d Ubuntu` après une demande d'élévation (UAC). En cas de refus ou d'échec, il affiche la commande sans bloquer. Jamais en CI.
- Le redémarrage reste manuel. Ensuite : ouvrir Ubuntu, créer l'utilisateur, puis lancer `bootstrap.sh` dans Ubuntu pour y avoir les mêmes outils et Ansible.

## ADR-013 : applications graphiques sous Linux

- VS Code, Chrome et Cursor : paquets des éditeurs, qui ajoutent leur dépôt de mises à jour. Sous Flatpak, les éditeurs sont isolés et ne voient pas les outils mise.
- Postman, DBeaver, pgAdmin et Termius : Flathub, un seul mécanisme pour apt et dnf.
- L'échec d'une application est signalé, mais ne bloque ni les outils CLI ni les dotfiles.
- Termius est retenu plutôt que MobaXterm, qui n'existe que sous Windows.

## ADR-014 : mise à jour du système et des applications avant l'installation

- Décision : `run_onchange_before_05-upgrade-packages` lance `winget upgrade --all`, `apt-get update` puis `apt-get upgrade --with-new-pkgs`, ou `dnf upgrade` (et Flatpak), ou `brew upgrade`. Il passe avant `run_onchange_before_10-install-packages` : les nouveaux outils s'installent sur un système à jour. Il s'exécute au premier bootstrap et quand la liste de paquets change ; entre deux, `just upgrade`.
- Sous Linux, noyau et versions mineures compris (Rocky 9.x vers la dernière 9.x). Un noyau mis à jour ne sert qu'après un redémarrage, laissé à l'utilisateur. Le passage à une version majeure (Ubuntu 24.04 vers 26.04, Fedora N vers N+1) reste manuel : il demande une sauvegarde et peut casser des dépôts tiers.
- Windows Update est laissé de côté pour l'instant : sous Windows, seules les applications winget sont mises à jour.
- Un échec est signalé sans bloquer la suite. Exception possible sous Windows : si winget met à jour PowerShell 7 ou Windows Terminal pendant qu'ils exécutent le bootstrap, la fenêtre peut se fermer ; relancer alors la même commande.
- Il concerne toutes les applications connues du gestionnaire, pas seulement celles de ce dépôt. Pour en figer une sous Windows : `winget pin add --id <id>`.
- Exclu en CI et sur les machines `server`, où une mise à jour non surveillée peut redémarrer des services.
