# Déploiement GCP Cloud Run + IAP

Génère ou vérifie un plan de déploiement complet sur GCP avec Cloud Run, Load Balancer et Identity-Aware Proxy (IAP).

## Instructions

Analyse le projet courant et crée (ou met à jour) tous les fichiers nécessaires pour un déploiement sécurisé sur GCP Cloud Run avec accès restreint via IAP.

## Architecture cible

```
Internet
   │
   ▼
HTTPS Load Balancer (IP statique globale + SSL managé)
   │
   ├── /api/*  ─► Serverless NEG ─► Cloud Run backend
   │                                [IAP ACTIVÉ — Google OAuth]
   │                                --no-allow-unauthenticated
   │
   └── /*      ─► Serverless NEG ─► Cloud Run frontend
                                    [Public — SPA / nginx]
                                    --allow-unauthenticated
```

## Fichiers à créer / vérifier

```
Dockerfile.frontend       ← Multi-stage: node:20 → nginx:alpine
nginx.conf                ← SPA routing, port 8080, headers sécurité
backend/Dockerfile        ← node:20-slim + libs Chromium (si Puppeteer)
backend/middleware/
  iapAuth.ts              ← Vérification JWT IAP + rôle admin
.dockerignore             ← Exclure node_modules, .env, .git, audits
backend/.dockerignore
cloudbuild.yaml           ← CI/CD Cloud Build (push → deploy)
deploy/
  config.env              ← Template de configuration (commité)
  config.local.env        ← Config avec secrets (gitignored)
  1-init-gcp.sh           ← APIs GCP + Secret Manager + IAM
  2-build-push.sh         ← Build Docker + push GCR
  3-deploy-cloudrun.sh    ← Deploy services Cloud Run
  4-setup-lb-iap.sh       ← Load Balancer + IAP (étape principale)
  5-verify.sh             ← Vérification santé
```

## Checklist de déploiement

### 1. Containerisation

**Frontend (`Dockerfile.frontend`) :**
- [ ] Multi-stage build : `node:20-alpine` (build) → `nginx:alpine` (serve)
- [ ] `EXPOSE 8080` (Cloud Run exige 8080)
- [ ] `.dockerignore` : exclure `node_modules`, `.env`, `.git`, `audits`, `backend`
- [ ] `HEALTHCHECK` via wget ou curl sur `/healthz`

**Backend (`backend/Dockerfile`) :**
- [ ] Base image `node:20-slim` (Debian) pour compatibilité Chromium/Puppeteer
- [ ] Libs Chromium : `libnss3 libatk1.0-0 libgbm1 libpango-1.0-0 libcairo2 libasound2`
- [ ] Utilisateur non-root (`addgroup/adduser`)
- [ ] `ENV PUPPETEER_SKIP_CHROMIUM_DOWNLOAD=true` si `@sparticuz/chromium`
- [ ] Multi-stage : compile TypeScript → copie `dist/` + `node_modules` prod seulement
- [ ] `EXPOSE 8080`

### 2. nginx (`nginx.conf`)

- [ ] `listen 8080` (pas 80)
- [ ] SPA routing : `try_files $uri $uri/ /index.html`
- [ ] Headers de sécurité : `X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`
- [ ] Gzip activé avec les bons types MIME
- [ ] Cache `1y + immutable` pour les assets hashés (`.js`, `.css`)
- [ ] Cache `no-store` pour `index.html`
- [ ] Endpoint `/healthz` pour les health checks Cloud Run

### 3. Middleware IAP (`backend/middleware/iapAuth.ts`)

- [ ] Lit le header `x-goog-iap-jwt-assertion`
- [ ] Vérifie le JWT via `google-auth-library` (`OAuth2Client.verifyIdToken`)
- [ ] Audience = `/projects/{NUM}/global/backendServices/{ID}` (injectée via `IAP_AUDIENCE` env)
- [ ] Extrait `email` + `sub` du payload JWT
- [ ] `isAdmin` = email dans `ADMIN_EMAILS` env var
- [ ] Bypass automatique si `NODE_ENV !== production` (dev local)
- [ ] `requireAdmin` middleware séparé (après `verifyIAPJWT`)

```typescript
// Pattern d'utilisation dans server.ts
app.use('/api', verifyIAPJWT);                     // toutes les routes API
app.use('/api/admin', verifyIAPJWT, requireAdmin); // routes admin uniquement
```

### 4. Infrastructure (`deploy/4-setup-lb-iap.sh`)

- [ ] IP statique globale réservée (`gcloud compute addresses create`)
- [ ] Serverless NEG frontend + backend (`--network-endpoint-type=serverless`)
- [ ] Backend Services frontend (no IAP) + backend (IAP)
- [ ] URL Map avec pathRules : `/api` et `/api/*` → backend BS, `/*` → frontend BS
- [ ] Certificat SSL managé par Google (`--domains=votre-domaine.com`)
- [ ] Target HTTPS Proxy + Forwarding Rule (port 443)
- [ ] IAP Brand OAuth2 (nécessite support_email)
- [ ] IAP OAuth2 Client créé
- [ ] `gcloud compute backend-services update --iap=enabled,...` sur le backend BS
- [ ] IAM : `roles/iap.httpsResourceAccessor` accordé aux `ADMIN_EMAILS`
- [ ] `IAP_AUDIENCE` injectée dans le service Cloud Run backend

### 5. Cloud Run (`deploy/3-deploy-cloudrun.sh`)

**Frontend :**
- [ ] `--allow-unauthenticated`
- [ ] `--memory=256Mi --cpu=1`
- [ ] `--min-instances=0 --max-instances=10`

**Backend :**
- [ ] `--no-allow-unauthenticated` ← CRITIQUE
- [ ] `--memory=2Gi --cpu=2` (Puppeteer nécessite de la mémoire)
- [ ] `--timeout=300s` (analyses IA peuvent être lentes)
- [ ] `--set-secrets=GEMINI_API_KEY=gemini-api-key:latest`
- [ ] `--min-instances=0 --max-instances=5`

### 6. CI/CD (`cloudbuild.yaml`)

- [ ] Tests en premier (`npm test -- --run`)
- [ ] Build frontend + backend en parallèle (`waitFor`)
- [ ] Push images avec tag `$SHORT_SHA` + `latest`
- [ ] Deploy frontend puis backend
- [ ] Substitutions : `_REGION`, `_BACKEND_URL`
- [ ] `timeout: 1800s`
- [ ] Secrets via `--set-secrets` (jamais en clair dans le YAML)

### 7. Secret Manager (`deploy/1-init-gcp.sh`)

- [ ] `GEMINI_API_KEY` → secret `gemini-api-key`
- [ ] `ADMIN_EMAILS` → secret `admin-emails`
- [ ] Service account Cloud Build : `roles/run.admin` + `roles/secretmanager.secretAccessor` + `roles/iam.serviceAccountUser`

### 8. Sécurité — Points critiques

- [ ] Backend Cloud Run `--no-allow-unauthenticated` + accès uniquement via LB
- [ ] IAP activé sur le Backend Service (pas directement sur Cloud Run)
- [ ] `IAP_AUDIENCE` correctement configurée (sinon JWT non vérifié)
- [ ] Aucune variable secrète dans `cloudbuild.yaml` — tout dans Secret Manager
- [ ] `.gitignore` : `deploy/config.local.env`, `deploy/.last-tag`, `deploy/.service-urls`

### 9. Documentation

- [ ] `docs/deployment/GCP_DEPLOYMENT_GUIDE.md` à jour avec l'architecture réelle
- [ ] `README.md` : section "Déploiement Cloud" avec les 5 commandes
- [ ] Architecture diagram ASCII dans le guide
- [ ] Section coûts estimés
- [ ] Section troubleshooting (SSL, DNS, IAP redirect, Puppeteer)

## Format de la réponse

1. **Analyse** : lister les fichiers existants et ce qui manque
2. **Génération** : créer ou mettre à jour chaque fichier manquant
3. **Checklist** : valider chaque point ci-dessus
4. **Prochaines étapes** : actions manuelles restantes (DNS, Cloud Build trigger, ajout utilisateurs IAP)
