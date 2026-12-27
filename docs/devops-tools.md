# Outils DevOps installés et usage au quotidien

Tous les outils ci-dessous sont installés par mise (`home/dot_config/mise/config.toml.tmpl`), avec la même version sur chaque OS.

Prise en charge de Windows vérifiée le 2026-12-23 dans le registre de mise (`registry/<outil>.toml`) et dans le registre aqua (`supported_envs` de la dernière version). C'est la prise en charge déclarée : l'installation réelle sous Windows reste à valider (CI Windows, Windows Sandbox).

## Inventaire

| Domaine | Outil | Rôle | Windows |
|---|---|---|---|
| Kubernetes | kubectl, helm, kustomize | client, charts, overlays | oui |
| Kubernetes | k9s, kubectx, kubens, stern | interface terminal, contexte/namespace, logs multi-pods | oui |
| Kubernetes | kubectl-tree, kubectl-cost | hiérarchie des objets ; coûts (Kubecost requis dans le cluster) | oui |
| GitOps | argocd | CLI Argo CD (diff, sync, état des Applications) | oui |
| Cloud | aws-cli, eksctl | AWS, clusters EKS | oui |
| IaC | terraform, terragrunt | infrastructure, orchestration multi-modules | oui |
| Secrets | vault, sops, age | coffre HashiCorp, chiffrement de valeurs, chiffrement de fichiers | oui |
| FinOps | infracost | coût estimé d'un plan Terraform (clé d'API gratuite requise) | oui |
| Dépôts Git | gitleaks | détection de fuites dans l'historique Git | oui |
| Conteneurs | dive, crane | analyse des couches d'une image, inspection et copie d'images sans Docker | oui |
| Langages | node (LTS), go (dernière stable), java (Temurin 25 LTS), python 3.14 | exécution et compilation | oui |
| Lint IaC | tflint, terraform-docs | règles Terraform par provider, documentation des modules | oui |
| Sécurité | trivy, checkov | vulnérabilités et mauvaises configurations (images, IaC, Kubernetes) | oui |
| Validation | kubeconform, conftest | schémas Kubernetes, politiques OPA/Rego | oui |
| Lint | hadolint, actionlint, shellcheck, yamllint | Dockerfile, GitHub Actions, shell, YAML | oui |
| Format | shfmt, `terraform fmt` | formatage shell et Terraform | oui |
| Observabilité | promtool | vérification des règles et configs Prometheus | oui |
| Automatisation | pre-commit | lance les contrôles avant chaque commit | oui (via uv) |
| Utilitaires | gh, jq, yq, just, starship, uv | GitHub, JSON, YAML, tâches, prompt, Python | oui |
| Configuration | ansible, ansible-lint | gestion de configuration | non : utiliser WSL2 |

Les outils Python (checkov, yamllint, pre-commit, ansible-lint) passent par le backend pipx de mise, qui utilise uv. uv étant dans la config, mise l'installe avant eux.

Le plugin `aylei/kubectl-debug` n'est pas installé : le projet est abandonné (dernière version 0.1.1) et remplacé par la sous-commande `debug` intégrée à kubectl ([documentation](https://kubernetes.io/docs/tasks/debug/debug-application/debug-running-pod/)).

`kubectl-cost` n'a pas de binaire Linux arm64 : il y est ignoré.

## Applications graphiques

Installées si la réponse à « Install GUI apps » est oui (non par défaut pour une machine de type `server`). Liste : `home/.chezmoidata/packages.yaml`.

| Application | Windows | macOS | Linux (x86_64) |
|---|---|---|---|
| VS Code, Chrome, Cursor | winget | Homebrew | paquet officiel deb/rpm |
| Postman, DBeaver, pgAdmin, Termius | winget | Homebrew | Flathub |
| WinSCP, Lightshot | winget | – | – |

OpenVPN fait partie des paquets système : winget, Homebrew, apt, dnf (EPEL requis sur la famille RHEL).

Sous WSL, les applications graphiques sont ignorées : utiliser celles de Windows.

## Avant d'appliquer : dry-run

| Cible | Commande | Ce qu'elle montre |
|---|---|---|
| Terraform | `terraform plan -out=tfplan` puis `terraform show tfplan` | changements prévus, sans rien modifier |
| Terragrunt | `terragrunt run-all plan` | plan de tous les modules |
| Kubernetes | `kubectl apply --dry-run=server -f <fichier>` | validation par l'API server (admission, schémas) |
| Kubernetes | `kubectl diff -f <fichier>` | différence avec l'état réel du cluster |
| Helm | `helm template <release> <chart> -f values.yaml` | manifests rendus, en local |
| Helm | `helm upgrade --install <release> <chart> --dry-run=server` | rendu validé par le cluster |
| Kustomize | `kustomize build <overlay>` | manifests finaux d'un overlay |
| Argo CD | `argocd app diff <app>` | écart entre Git et le cluster |
| chezmoi | `chezmoi diff` | ce qui changerait dans `$HOME` |

`actionlint` : mise le signale comme déprécié et propose `arbitre`, un fork maintenu par l'auteur de mise. actionlint reste l'outil de référence (pas archivé, dernière version v1.7.12 en mars 2026) : il est gardé pour l'instant. À réévaluer si sa maintenance s'arrête.

`helm diff` (plugin helm-diff) n'est pas installé automatiquement : le système de plugins change avec Helm 4. À ajouter à la main si besoin.

## Avant de commiter : lint, syntaxe, format

| Cible | Format | Syntaxe / lint | Sécurité / politiques |
|---|---|---|---|
| Terraform | `terraform fmt -recursive` | `terraform validate`, `tflint --recursive` | `trivy config .`, `checkov -d .` |
| Kubernetes | – | `kubeconform -strict -summary <dossier>` | `trivy config <dossier>`, `conftest test <fichier>` |
| Helm | – | `helm lint <chart>` | `helm template ... \| kubeconform -strict` |
| Dockerfile | – | `hadolint Dockerfile` | `trivy image <image>` |
| GitHub Actions | – | `actionlint` | `checkov -d .github/workflows` |
| Shell | `shfmt -d -i 2 .` | `shellcheck <script>` | – |
| YAML | – | `yamllint .` | – |
| Prometheus | – | `promtool check rules <fichier>`, `promtool check config <fichier>` | – |

## Automatiser avec pre-commit

Dans un projet, un fichier `.pre-commit-config.yaml` lance ces contrôles à chaque commit :

```sh
pre-commit install            # active le hook Git dans le dépôt
pre-commit run --all-files    # lance tous les contrôles une fois
```

Les dépôts de hooks publics (par exemple `antonbabenko/pre-commit-terraform`) appellent les binaires déjà installés par mise.
