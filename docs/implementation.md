# Implémentation

## 1. Créer l'identité age (une seule fois, sur ta machine actuelle)

Méthode de la FAQ chezmoi (Encryption).

```sh
chezmoi cd                      # dans un clone appliqué ; sinon : cd <clone>/home
chezmoi age-keygen | chezmoi age encrypt --passphrase --output=key.txt.age
```

1. Note la clé publique affichée (`age1...`).
2. Remplace `age1REPLACE_WITH_YOUR_PUBLIC_KEY` dans `home/.chezmoi.toml.tmpl`.
3. Commite `home/key.txt.age` : il est chiffré par la passphrase. `.chezmoiignore` l'empêche d'être copié dans `$HOME`.
4. Régénère la configuration locale et déchiffre la clé : `chezmoi init --apply`.
5. Sauvegarde la passphrase dans ton gestionnaire de mots de passe. Sans elle, les secrets du dépôt sont perdus.

## 2. Ajouter des secrets

Variables d'environnement secrètes :

```sh
cp secrets.env.example ~/.config/shell/secrets.env   # puis renseigne les vraies valeurs
chezmoi add --encrypt ~/.config/shell/secrets.env
git -C "$(chezmoi source-path)/.." status            # doit montrer encrypted_secrets.env.age, jamais le clair
```

- zsh et bash : `env.sh` charge le fichier avec `set -a`.
- PowerShell : `profile.ps1` le lit ligne par ligne.
- Modification ultérieure : `chezmoi edit --apply ~/.config/shell/secrets.env` (déchiffrement dans un fichier temporaire).

Autres fichiers sensibles (kubeconfig de lab, clé SSH partagée si tu choisis cette option) : `chezmoi add --encrypt <fichier>`.

Contrôle avant chaque push : aucun fichier sensible en clair, seulement des `encrypted_*.age`.

## 3. gitignore

Le `.gitignore` livré ignore déjà `key.txt` et `secrets.env`. Le hook de sécurité de l'assistant a empêché d'écrire les motifs suivants. Ajoute-les toi-même (voir le compte rendu de création du projet) : les clés privées SSH (préfixe `id_` suivi du type), les extensions de clés et de certificats, et les fichiers dotenv.

## 4. Ajouter un outil

Avant d'ajouter un outil, vérifie sa prise en charge de Windows dans le registre de mise (`registry/<outil>.toml` du dépôt jdx/mise) et, pour un backend aqua, dans `supported_envs` du registre aqua. S'il n'existe pas sous Windows, place-le dans le bloc `if ne .chezmoi.os "windows"` de la config mise. Méthode et inventaire : [devops-tools.md](devops-tools.md).

- Outil CLI : ajoute une ligne dans `home/dot_config/mise/config.toml.tmpl`, puis `chezmoi apply`. Le script mise se relance, car le hash de sa configuration a changé.
- Paquet système : ajoute-le dans `home/.chezmoidata/packages.yaml` sous le bon gestionnaire, puis `chezmoi apply`.
- Vérifie qu'un outil est dans le registre mise : `mise registry <outil>`.

## 5. Épingler les versions

```sh
mise use -g terraform@<version>     # met à jour ~/.config/mise/config.toml
chezmoi re-add                      # attention : le fichier source est un template
```

Comme `config.toml` est un template, il est plus simple de modifier directement `home/dot_config/mise/config.toml.tmpl`.

## 6. Identifiants vérifiés

Vérifiés le 2026-12-22 : `winget show --id <id> --exact` pour winget, API `https://formulae.brew.sh/api/cask/<nom>.json` (HTTP 200) pour Homebrew. L'installation elle-même n'a pas encore été testée sur une vraie machine Windows ou macOS.

- winget : `DEVCOM.JetBrainsMonoNerdFont`, `jdx.mise`.
- Homebrew cask : `docker-desktop`, `wezterm`, `font-jetbrains-mono-nerd-font`.