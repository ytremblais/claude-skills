# Security Audit

Effectue un audit de sécurité complet du projet courant.

## Instructions

Analyse systématiquement tous les fichiers du projet en cherchant des vulnérabilités de sécurité. Pour chaque vulnérabilité trouvée, indique la sévérité (CRITIQUE / HAUTE / MOYENNE / FAIBLE), le fichier et la ligne, la description précise, et la recommandation de correction.

## Checklist d'audit

### 1. Secrets & Credentials
- Recherche de clés API, tokens, mots de passe dans le code source et l'historique Git
- Variables d'environnement non protégées (`.env` commité, VITE_ exposées côté client)
- Credentials dans les commentaires, logs, messages d'erreur
- Commande : `git log --all --oneline -- .env .env.* *.key *.pem`

### 2. Injections & XSS
- HTML non sanitisé injecté dans le DOM (`dangerouslySetInnerHTML`, `innerHTML`, `marked`, `marked.parse` sans DOMPurify)
- SQL injection (si backend)
- Command injection (scripts shell, `exec`, `spawn`)
- Validation des entrées utilisateur (formulaires, imports de fichiers)

### 3. Validation des fichiers uploadés
- Vérification du magic number (pas seulement l'extension)
- Limite de taille
- Scan du contenu avant parsing

### 4. Authentification & Autorisation
- Routes protégées (accès non authentifié possible ?)
- Tokens stockés de façon non sécurisée (localStorage vs sessionStorage vs httpOnly cookie)
- Expiration des sessions

### 5. Dépendances
- Lancer `npm audit` et analyser les résultats
- Identifier les paquets avec CVEs critiques sans fix disponible
- Vérifier les versions des dépendances majeures

### 6. Configuration serveur / infrastructure
- Headers de sécurité HTTP manquants (CSP, HSTS, X-Frame-Options, etc.)
- Certificats SSL/TLS
- Ports exposés inutilement
- Permissions IAM trop larges (principe du moindre privilège)
- Utilisateur root dans les conteneurs Docker

### 7. Exposition d'informations
- Messages d'erreur révélant l'architecture interne
- Stack traces exposées en production
- Logs contenant des données sensibles
- Type `any` TypeScript désactivant les vérifications

### 8. OWASP Top 10
Vérifier : A01 Broken Access Control, A02 Cryptographic Failures, A03 Injection,
A04 Insecure Design, A05 Security Misconfiguration, A06 Vulnerable Components,
A07 Auth Failures, A08 Data Integrity Failures, A09 Logging Failures, A10 SSRF

## Format du rapport

Pour chaque vulnérabilité :
```
### [SÉVÉRITÉ] Titre court
**Fichier:** path/to/file.ts:ligne
**Problème:** Description précise
**Impact:** Ce qu'un attaquant peut faire
**Correction:**
```code
// code corrigé
```
```

## Actions immédiates après audit

1. Si credentials dans l'historique Git → invalider immédiatement + `git-filter-repo --path .env --invert-paths --force`
2. Si XSS → installer DOMPurify et sanitiser toutes les sorties HTML
3. Si dépendances critiques → `npm audit fix` puis gérer les cas manuellement
4. Créer un fichier `SECURITY.md` avec les vulnérabilités trouvées et leur statut de correction
