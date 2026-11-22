---
name: suivi-failles
description: Suivre les failles de sécurité (CVE, npm audit, pip-audit, secrets, images Docker, fin de vie Node) de tous mes projets dans ~/dev et appliquer les corrections. À utiliser pour « audit de sécurité », « failles », « CVE », « npm audit », « mettre à jour les dépendances », « suivi sécu ».
---

# Suivi des failles de sécurité

Guide complet : `~/.claude/skills/suivi-failles/references/guide-correction.md`. Le lire avant de corriger.

## 1. Auditer (lecture seule, faire sans demander)

1. Lancer `~/.claude/skills/suivi-failles/scripts/audit-all.sh` (tous mes projets) ou le passer un dossier en argument. Il ne modifie rien, lance `gitleaks` sur tout l'historique (installer avec `brew install gitleaks`) et n'affiche jamais la valeur d'un secret.
2. Chercher les CVE récentes sur la stack concernée (WebSearch, mode `standard`) : React, Vite, Vitest, Express, Node, nginx, paquets signalés. Confirmer sur GitHub Advisory Database ou OSV avant de conclure. Une source secondaire ne suffit pas.
3. Vérifier les fins de vie (Node, nginx, Python) : endoflife.date.
4. Lire chaque alerte dans le code : le paquet est-il importé ? L'entrée vient-elle d'un utilisateur ? Une alerte de secret peut être un exemple de doc (`sk-1234...`), une clé publique par conception (Supabase anon/publishable) ou un vrai secret. Trier par nom de variable et longueur, jamais en affichant la valeur. Si tu dois montrer du contexte, masquer tout jeton de 8 caractères ou plus.

## 2. Rapporter

Rapport court et trié (tableau) : projet, paquet, gravité, exposition réelle, correctif, priorité P0 à P4 (voir le guide). Enregistrer dans `~/dev/docs/securite/AUDIT-AAAA-MM-JJ.md`. Signaler ce qui n'a pas pu être vérifié.

## 3. Corriger (après accord sur la liste, projet par projet)

Appliquer la procédure du guide, dans cet ordre :
1. Secret réel : révoquer d'abord (action de l'utilisateur chez le fournisseur). Ne jamais réécrire l'historique sans demande explicite.
2. `npm audit fix` sans `--force`, puis `npm run build` et `tsc --noEmit`.
3. Paquet inutilisé : le retirer. Changement majeur : branche `chore/upgrade-<paquet>`, build, rendu mobile et desktop dans Chrome.
4. Sans correctif : alternative maintenue, `overrides`, ou limiter l'usage.
5. Docker : image LTS maintenue, `USER` non-root.

## 4. Règles

- Jamais `--force`, jamais supprimer un lockfile, jamais push ou commit sans demande (voir `commit-push`).
- Un commit par sujet : `chore(deps): ...`.
- Après correction, relancer l'audit et donner le avant et après. Si un build ou un test échoue, le dire avec la sortie.
- Ne jamais copier un secret dans un rapport, une requête externe ou une URL.
- Mettre à jour `~/dev/README.md` si un point d'attention change.
