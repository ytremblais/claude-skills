# claude-skills

Collection de skills (slash commands) pour [Claude Code](https://claude.ai/code).

Ces skills s'installent dans `~/.claude/commands/` et sont disponibles dans toutes vos sessions Claude Code via `/nom-du-skill`.

## Installation

```bash
# Cloner le repo
git clone https://github.com/ytremblais/claude-skills.git

# Copier les skills dans Claude Code
cp claude-skills/*.md ~/.claude/commands/
```

Ou skill par skill :

```bash
cp claude-skills/deploy-gcp.md ~/.claude/commands/
```

Les skills complets (dossier avec scripts et références) vont dans `~/.claude/skills/` :

```bash
cp -R claude-skills/skills/suivi-failles ~/.claude/skills/
```

## Skills disponibles

### `/deploy-gcp` — Déploiement GCP Cloud Run + IAP

Génère ou vérifie un plan de déploiement complet sur Google Cloud Platform :
- Architecture HTTPS Load Balancer → IAP → Cloud Run
- Dockerfiles frontend (nginx) et backend (node:20-slim + Chromium)
- Pipeline CI/CD via Cloud Build (`cloudbuild.yaml`)
- Scripts de déploiement en 5 étapes (`deploy/`)
- Middleware IAP (`iapAuth.ts`) pour sécuriser les routes admin

**Usage :** `/deploy-gcp` dans n'importe quel projet web

---

### `/security-audit` — Audit de sécurité OWASP

Effectue un audit de sécurité complet du projet courant :
- Secrets & credentials exposés
- Injections (XSS, SQL, command)
- Dépendances vulnérables (`npm audit`)
- Configuration serveur / infrastructure
- OWASP Top 10

**Usage :** `/security-audit` pour obtenir un rapport structuré par sévérité (CRITIQUE / HAUTE / MOYENNE / FAIBLE)

---

### `/simplify` — Simplification du code

Passe en revue le code modifié (diff courant) et corrige les problèmes de réutilisation, qualité et efficacité — sans ajouter de fonctionnalités ni toucher au code non modifié.

- Réutilisation : code dupliqué, constantes répétées, imports inutiles
- Qualité : conditions complexes, `else` après `return`, `any` TypeScript, commentaires redondants
- Efficacité : `filter+map` fusionnables, calculs dans des boucles, `useMemo` manquant, callbacks React inline

**Usage :** `/simplify` après avoir écrit du code pour un passage en revue rapide

---

### `/bug-fix` — Correction de bugs systématique

Analyse et corrige tous les bugs du projet par ordre de priorité :
- P0 : bugs bloquants (crashes, imports manquants, boucles infinies)
- P1 : comportement incorrect (logique métier, état React incohérent)
- P2 : dégradation UX (re-renders excessifs, gestion d'erreur absente)
- P3 : améliorations mineures (proposées, non appliquées sans demande)

**Usage :** `/bug-fix` pour un rapport complet + corrections automatiques P0/P1

---

## Structure

```
claude-skills/
├── README.md
├── deploy-gcp.md       → /deploy-gcp
├── security-audit.md   → /security-audit
├── simplify.md         → /simplify
└── bug-fix.md          → /bug-fix
```

## Contribuer

Les skills sont des fichiers Markdown avec des instructions structurées pour Claude Code. Pour en créer un nouveau, suivre le format :

```markdown
# Nom du skill

Description courte.

## Instructions
[Ce que Claude doit faire]

## Checklist
[Points à vérifier]

## Format de la réponse
[Comment structurer la réponse]
```

---

### `suivi-failles` — Suivi des failles de sécurité (skill complet)

Audite tous les projets d'un dossier (`~/dev`), trie les failles par exposition réelle et applique les corrections :
- `npm audit` (dev inclus), `pip-audit`, fin de vie Node, images Docker (utilisateur root)
- `gitleaks` sur tout l'historique git, sans jamais afficher une valeur de secret
- Guide de correction : correctif simple, changement majeur, paquet sans correctif, Docker, Python, secret exposé
- Script `scripts/audit-all.sh` en lecture seule ; corrections toujours sans `--force`

**Usage :** « audit de sécurité de mes projets » (le skill se déclenche seul)

**Prérequis :** `brew install gitleaks`, `uv` pour `pip-audit`. Adapter `OWNER` (identifiant GitHub) et `DEV_DIR` dans le script.

