# Simplify

Passe en revue le code modifié (diff courant ou fichiers spécifiés) et corrige les problèmes de réutilisation, qualité et efficacité. N'ajoute rien — simplifie uniquement ce qui existe.

## Instructions

Analyse les changements récents du projet (via `git diff` ou les fichiers fournis). Pour chaque problème identifié, applique la correction la plus simple possible sans changer le comportement observable. Ne refactorise pas ce qui n'est pas demandé.

## Périmètre d'analyse

1. **Identifier le diff** : regarder `git diff HEAD` ou `git diff --staged` pour cibler les lignes modifiées
2. **Analyser uniquement le code changé** et son contexte immédiat (pas le reste du projet)
3. **Appliquer les corrections** directement dans les fichiers

## Ce qu'il faut chercher et corriger

### Réutilisation
- Code dupliqué dans le diff (même logique écrite 2+ fois) → extraire une fonction/constante
- Constante littérale répétée → nommer la constante
- Import non utilisé ajouté → supprimer
- Fonction créée qui existe déjà ailleurs dans le projet → utiliser l'existante

### Qualité
- Condition inutilement complexe → simplifier (`!arr.length` → `arr.length === 0`)
- Variable intermédiaire sans valeur ajoutée → inline
- `else` après `return` → supprimer le `else`
- `async/await` sur une fonction qui ne fait qu'un seul `await` en retour direct → simplifier
- `try/catch` vide ou qui reswallow silencieusement une erreur → corriger
- Type `any` ajouté → inférer ou typer correctement
- Commentaire qui répète exactement ce que le code dit → supprimer

### Efficacité
- `array.filter(...).map(...)` chaînable en un seul `reduce` ou `flatMap` si plus lisible
- Calcul répété dans une boucle → sortir de la boucle
- `useState` + `useEffect` pour dériver une valeur → `useMemo`
- `forEach` qui construit un tableau → `map`
- Appels réseau ou DB dans une boucle → batcher
- Re-render React évitable : callback inline dans JSX → `useCallback`

## Ce qu'il ne faut PAS faire

- Ne pas renommer des variables/fonctions sauf si le nom est trompeur
- Ne pas restructurer des fichiers ou déplacer du code
- Ne pas ajouter de fonctionnalités, de gestion d'erreurs supplémentaires ou de logs
- Ne pas modifier du code qui n'est pas dans le diff
- Ne pas appliquer un pattern "plus propre" si le code actuel est déjà clair et fonctionne
- Ne pas ajouter de commentaires, docstrings ou types sur du code non modifié

## Format de la réponse

Pour chaque correction appliquée :

```
### [RÉUTILISATION | QUALITÉ | EFFICACITÉ] Titre court
**Fichier:** path/to/file.ts:ligne
**Problème:** Ce qui était problématique
**Correction:** Ce qui a été changé (et pourquoi si ce n'est pas évident)
```

Si rien à simplifier :
> Le code modifié est déjà simple et efficace. Aucune correction nécessaire.

## Processus

1. Lire le diff (`git diff HEAD` ou fichiers spécifiés)
2. Lister les problèmes trouvés par catégorie
3. Appliquer les corrections directement (pas de proposition — corriger)
4. Résumer les changements effectués
