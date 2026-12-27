# Projet : dotfiles multi-OS

## Objectif

Rendre un poste de travail DevOps opérationnel en moins d'une heure, sans intervention manuelle autre que la passphrase, sur Linux, macOS et Windows.

## Valeur

- Problème résolu : réinstaller un poste prend une journée, avec des oublis (outils, alias, configuration Git, secrets copiés à la main).
- Risques réduits : secrets dispersés ou envoyés en clair, versions d'outils différentes d'une machine à l'autre.
- Mesure : temps entre la machine vierge et `chezmoi verify` OK (à chronométrer lors du premier test en VM, ne pas inventer de chiffre) ; CI verte sur les 5 environnements.

## Jalons

1. [x] Structure du dépôt, scripts de bootstrap, dotfiles de base, CI.
2. [ ] Créer l'identité age et chiffrer `secrets.env`.
3. [x] Publier le dépôt sur GitHub (public, sans aucun secret en clair) et vérifier la CI. Fait le 2026-12-26.
4. [ ] Test en VM Windows et en VM Ubuntu ; chronométrer. Windows Sandbox : fait le 2026-12-26 en mode automatique (20 min) ; en mode interactif avec les applications graphiques le 2026-12-27. Ubuntu dans WSL2 : fait le 2026-12-27 (20 min). Restent Docker Desktop, l'installation de WSL2 sur un Windows vierge (vraie VM) et la VM Ubuntu.
5. [ ] Épingler les versions des outils mise.
6. [ ] Article LinkedIn ou blog : "Mon poste DevOps en une commande : chezmoi + mise + age".

## Exigences de sécurité

- Aucun secret en clair dans Git ; contrôle à chaque commit.
- Passphrase age longue, stockée dans un gestionnaire de mots de passe.
- Clé SSH par machine (ADR-004).
- Aucune configuration d'employeur dans ce dépôt (fichiers `.local` hors dépôt pour cela).
