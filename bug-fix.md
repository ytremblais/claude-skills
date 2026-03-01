# Correction de Bugs

Effectue une analyse systématique et corrige tous les bugs du projet courant par ordre de priorité.

## Instructions

Analyse l'ensemble du projet, identifie les bugs existants, classe-les par sévérité et corrige-les méthodiquement. Pour chaque bug, documente le problème, l'impact et la correction appliquée.

## Processus d'analyse

### 1. Lecture du code source
- Lire tous les composants React / fichiers TypeScript principaux
- Identifier les patterns problématiques connus
- Vérifier la cohérence entre types et implémentation

### 2. Catégories de bugs à rechercher

#### P0 — Critique (bloque l'application)
- Erreurs JavaScript non catchées (crashs)
- Imports manquants ou chemins incorrects
- Types TypeScript incorrects causant des erreurs runtime
- Boucles infinies dans les hooks React (dépendances `useEffect` incorrectes)
- Memory leaks (subscriptions, timers non nettoyés)

#### P1 — Haute (comportement incorrect)
- Logique métier erronée (calculs, filtres, tri)
- État React incohérent (mutations directes, setState asynchrone mal géré)
- Données non affichées ou mal formatées
- Gestion des cas `null`/`undefined` manquante

#### P2 — Moyenne (dégradation UX)
- Performances : composants qui re-rendent trop souvent (useMemo/useCallback manquants)
- Variables déclarées mais non utilisées (dead code)
- Constantes en dur qui devraient être des variables
- Gestion d'erreur absente (fetch sans catch, pas de fallback UI)

#### P3 — Faible (améliorations mineures)
- Messages d'erreur peu clairs ou dans la mauvaise langue
- Valeurs par défaut manquantes
- Cas limites non gérés (listes vides, chaînes vides, valeurs 0)

### 3. Bugs React spécifiques à vérifier
- `useEffect` avec dépendances manquantes ou incorrectes
- Fonctions créées dans le corps du composant (instabilité de référence)
- Clés (`key`) absentes ou non uniques dans les listes
- Accès à des propriétés d'objets potentiellement `null`
- Hooks appelés conditionnellement (violation des règles des hooks)
- Composants non mémorisés recevant des callbacks inline
- `useState` initialisé avec une valeur calculée (utiliser une fonction d'initialisation)

### 4. Bugs TypeScript à vérifier
- Types `any` masquant des erreurs potentielles
- Assertions de type (`as`) sans vérification
- Propriétés optionnelles accédées sans vérification
- Interfaces incomplètes par rapport à l'usage réel

## Format du rapport

Pour chaque bug trouvé :
```
### [P0|P1|P2|P3] Titre court du bug
**Fichier:** path/to/file.ts:ligne
**Problème:** Description précise du bug
**Impact:** Ce qui se passe en production / ce que l'utilisateur voit
**Correction:**
```typescript
// Avant (bugué)
// code problématique

// Après (corrigé)
// code corrigé
```
```

## Processus de correction

1. **Lister** tous les bugs trouvés avec leur priorité
2. **Corriger P0 en premier** — les bugs critiques bloquants
3. **Corriger P1** — les bugs de comportement incorrect
4. **Corriger P2** — les problèmes de performance et UX
5. **Proposer P3** — les améliorations mineures (sans les appliquer sauf demande explicite)
6. **Vérifier** que les corrections ne cassent pas d'autres parties du code

## Actions après correction

1. Vérifier que le build TypeScript passe (`npm run build` ou `tsc --noEmit`)
2. Vérifier qu'il n'y a pas de nouveaux avertissements ESLint
3. Tester manuellement les flux principaux si possible
4. Committer avec un message descriptif listant les bugs corrigés

## Points de vigilance

- Ne pas corriger ce qui n'est pas demandé (éviter le scope creep)
- Ne pas refactorer le code autour d'un bug fix — corriger uniquement le bug
- Si un bug nécessite une refonte architecturale, le signaler sans l'appliquer
- Préserver les tests existants — les corrections ne doivent pas les casser
