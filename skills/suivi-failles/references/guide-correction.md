# Guide de correction des failles

Applicable à tous mes projets (`~/dev`, remote `ytremblais`). Pilotable par le skill `suivi-failles`.

## 1. Principe

1. **Mesurer** : lancer l'audit (`~/.claude/skills/suivi-failles/scripts/audit-all.sh`).
2. **Trier** : une faille compte selon son **exposition**, pas seulement sa note.
3. **Corriger** par ordre de risque, un projet à la fois, avec build après chaque étape.
4. **Prouver** : relancer l'audit, noter le résultat.
5. **Jamais** : `npm audit fix --force`, suppression de lockfile, commit ou push sans demande.

## 2. Tri : exposition avant note

| Priorité | Cas | Délai |
|---|---|---|
| P0 | Secret réel exposé (clé, token) | Immédiat : révoquer d'abord, nettoyer ensuite |
| P1 | Faille haute ou critique dans une dépendance de **production** qui traite des données utilisateur (ex. `adm-zip` sur des PPTX envoyés) | Sous 7 jours |
| P2 | Faille haute en production, entrée non atteignable | Sous 30 jours |
| P3 | Faille dans une dépendance de **dev** ou de build (vite, vitest, esbuild) | Au fil de l'eau, mais avant d'ouvrir un serveur de dev sur le réseau |
| P4 | Runtime ou image de base en fin de vie (Node 20, EOL 30 avr. 2026) | Planifier une migration |

Questions de tri : la dépendance est-elle chargée en production ? L'entrée vient-elle d'un utilisateur ? Y a-t-il une version corrigée ? Le projet est-il exposé sur Internet ?

## 3. Procédure par type de correction

### A. Correctif sans changement majeur (`fix=oui`)
```
cd <projet> && npm audit fix && npm run build
```
Contrôler que seuls `package-lock.json` (et au besoin `package.json`) changent.

### B. Changement majeur (`fix=MAJEUR`)
1. Créer une branche : `git switch -c chore/upgrade-<paquet>`.
2. Chercher d'abord si le paquet est **utilisé** : `grep -rnE "from ['\"]<paquet>['\"]" src`. Inutilisé = le retirer (`npm uninstall`), c'est la meilleure correction.
3. Sinon : lire le guide de migration, `npm install <paquet>@<majeure>`, corriger les erreurs `tsc`, builder, tester le rendu (mobile et desktop dans Chrome).
4. Commit sur la branche, merge après vérification.

### C. Aucun correctif disponible (`fix=non`)
Exemple : `xlsx` (SheetJS) n'est plus publié sur npm.
- Remplacer par une alternative maintenue (ex. `exceljs`), ou installer la version corrigée du site officiel SheetJS (tarball), ou
- Limiter l'usage à des fichiers de confiance, valider la taille et le type en amont.

### D. Dépendance transitive bloquée
Utiliser `overrides` dans `package.json` pour forcer une version corrigée, puis tester :
```json
{ "overrides": { "<paquet>": "^<version corrigée>" } }
```

### E. Image Docker et runtime
- Passer à une image **LTS maintenue** (Node 22 jusqu'au 30 avr. 2027, Node 24 jusqu'au 30 avr. 2028).
- Ajouter `USER node` (ou `nginx` non-root) quand l'image tourne en root.
- Épingler la version mineure, rebuilder régulièrement pour récupérer les correctifs de l'OS.
- Aligner `engines` dans `package.json` et la version utilisée en CI.

### F. Python
```
uv export --no-hashes --no-emit-project > req.txt && uvx pip-audit -r req.txt --no-deps --disable-pip
```
Corriger avec `uv lock --upgrade-package <paquet>`. Pour un `requirements.txt` non épinglé : `uv pip compile requirements.txt` puis auditer.

### G. Secret exposé (P0)
1. **Révoquer ou régénérer** la clé chez le fournisseur. C'est l'étape qui compte : une clé dans l'historique reste compromise.
2. Lancer `gitleaks git <repo> --redact` (historique complet) puis trier chaque résultat : exemple de doc, clé publique par conception (Supabase `anon`/`publishable`, protégée par RLS) ou vrai secret. Regarder le nom de variable et la longueur, **jamais afficher la valeur** (masquer tout jeton de 8 caractères ou plus, un mot de passe court passe sinon au travers).
3. Retirer du code, passer par variable d'environnement ou Secret Manager.
4. Réécrire l'historique (`git filter-repo`) **seulement** sur demande explicite, car cela impose un force push. Jamais sans accord.
5. Ajouter le motif au `.gitignore`.

## 4. Vérification avant de dire « corrigé »

- [ ] `npm audit` relancé : le compte baisse, résultat noté
- [ ] `npm run build` et `tsc --noEmit` passent
- [ ] Tests lancés s'ils existent
- [ ] Interface modifiée : rendu mobile et desktop vérifié dans Chrome
- [ ] Un seul sujet par commit (`chore(deps): ...`)
- [ ] Rien poussé sans demande

## 5. Suivi récurrent

- **Mensuel** : lancer le skill `suivi-failles` (« audit de sécurité de mes projets »).
- **À chaque nouveau CVE** annoncé sur la stack (React, Vite, Express, Node, nginx) : relancer l'audit sur les projets concernés.
- **Chaque trimestre** : vérifier les dates de fin de vie (Node, nginx, Python) sur endoflife.date.
- Tenir le rapport daté dans `~/dev/docs/securite/AUDIT-AAAA-MM-JJ.md`.

## 6. Sources officielles

- GitHub Advisory Database : https://github.com/advisories
- OSV : https://osv.dev
- Calendrier Node.js : https://nodejs.org/en/about/previous-releases
- Fin de vie des logiciels : https://endoflife.date
