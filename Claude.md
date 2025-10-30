# Documenso - Documentation Projet

## 📋 Description

**Documenso** est une alternative open-source à DocuSign pour la signature électronique de documents. C'est une plateforme de confiance pour la signature numérique de documents qui permet l'auto-hébergement et la transparence totale du code.

### Vision

Documenso vise à devenir l'outil de signature de documents le plus fiable au monde en permettant aux utilisateurs de l'auto-héberger et de vérifier comment il fonctionne sous le capot.

## 🏗️ Architecture

### Type de Projet
- **Monorepo** géré avec Turborepo
- **Architecture** : Full-stack moderne avec séparation front/back
- **Pattern** : Applications multiples avec packages partagés

### Structure du Monorepo

```
documenso/
├── apps/                           # Applications
│   ├── remix/                      # Application principale (React Router 7)
│   ├── documentation/              # Site de documentation (Next.js)
│   └── openpage-api/               # API publique pour les stats
│
├── packages/                       # Packages partagés
│   ├── api/                        # API Hono
│   ├── auth/                       # Authentification
│   ├── prisma/                     # Schéma et migrations de base de données
│   ├── trpc/                       # API tRPC (routeurs et types)
│   ├── ui/                         # Composants UI (Shadcn + Radix)
│   ├── lib/                        # Bibliothèque utilitaire partagée
│   ├── email/                      # Templates d'emails (React Email)
│   ├── signing/                    # Logique de signature de documents
│   └── ee/                         # Fonctionnalités Enterprise Edition
│
└── docker/                         # Configuration Docker
    ├── development/                # Docker Compose pour le développement
    ├── production/                 # Docker Compose pour la production
    └── testing/                    # Docker Compose pour les tests
```

## 🛠️ Stack Technique

### Frontend
- **Framework** : React Router 7 (anciennement Remix)
- **Langage** : TypeScript
- **Styling** : Tailwind CSS
- **Composants** : Shadcn UI + Radix UI
- **Forms** : React Hook Form + Zod
- **État** : React Hooks + Context
- **Animations** : Framer Motion
- **Visualisation PDF** : React-PDF
- **Manipulation PDF** : PDF-Lib, @documenso/pdf-sign
- **Canvas** : Konva (pour le dessin de signatures)
- **Internationalisation** : Lingui

### Backend
- **Runtime** : Node.js (v22+)
- **Framework API** : Hono + tRPC
- **ORM** : Prisma
- **Base de données** : PostgreSQL
- **Authentification** : Auth personnalisé (basé sur Oslo/crypto)
- **WebAuthn** : @simplewebauthn (signatures biométriques)
- **Jobs en arrière-plan** : Inngest
- **Emails** : React Email + Nodemailer
- **Paiements** : Stripe
- **Analytics** : PostHog, Plausible

### DevOps & Tooling
- **Build System** : Turborepo
- **Package Manager** : npm (v10.7.0+)
- **Bundler** : Vite + Rollup
- **Linting** : ESLint
- **Formatting** : Prettier
- **Git Hooks** : Husky + Lint-staged
- **Commits** : Commitlint (conventional commits)
- **Tests E2E** : Playwright
- **Docker** : Containers optimisés pour développement et production

### Infrastructure
- **Stockage** : S3 (ou compatible) / Database
- **SMTP** : Support multiple (SMTP, Resend, MailChannels)
- **Signing** : Local (.p12) ou Google Cloud HSM
- **Cache** : Base de données
- **Monitoring** : PostHog

## 🚀 Commandes Principales

### Développement

```bash
# Installation et démarrage rapide
npm run d                           # Installation + migrations + seed + dev

# Développement standard
npm run dx                          # Lance Docker (DB, mail, S3)
npm run dev                         # Lance l'app en mode dev

# Développement détaillé
npm i                               # Installer les dépendances
npm run dx:up                       # Démarrer les services Docker
npm run prisma:migrate-dev          # Exécuter les migrations DB
npm run prisma:seed                 # Seed la base de données
npm run translate:compile           # Compiler les traductions
```

### Build & Production

```bash
npm run build                       # Build tous les packages
npm run start                       # Lancer en production
npm run lint                        # Linter le code
npm run lint:fix                    # Corriger automatiquement le lint
npm run format                      # Formatter avec Prettier
```

### Base de données

```bash
npm run prisma:generate             # Générer le client Prisma
npm run prisma:migrate-dev          # Créer/appliquer migrations (dev)
npm run prisma:migrate-deploy       # Appliquer migrations (prod)
npm run prisma:migrate-reset        # Reset la base de données
npm run prisma:seed                 # Seed la base de données
npm run prisma:studio               # Ouvrir Prisma Studio
```

### Tests

```bash
npm run test:e2e                    # Lancer les tests E2E
npm run test:dev -w @documenso/app-tests    # Test E2E en mode dev
npm run test-ui:dev -w @documenso/app-tests # Tests E2E avec UI
```

### Traductions

```bash
npm run translate                   # Extract + compile les traductions
npm run translate:extract           # Extraire les traductions
npm run translate:compile           # Compiler les traductions
```

### Background Jobs

```bash
npm run inngest:dev                 # Lancer Inngest en dev
```

## 📝 Standards de Code

### Style TypeScript
- ✅ Utiliser `type` plutôt que `interface`
- ✅ Composants fonctionnels : `const Component = () => {}`
- ❌ Jamais de classes
- ✅ Noms descriptifs avec verbes auxiliaires (`isLoading`, `hasError`)
- ✅ Exports nommés pour les composants
- ❌ Jamais de directive `'use client'`
- ❌ Jamais de if à une ligne

### Structure des fichiers
1. Composant exporté
2. Sous-composants
3. Helpers
4. Contenu statique
5. Types

### Routing & Routes (React Router)
- Utiliser `(params: Route.Params)` pour les paramètres
- Utiliser `(loaderData: Route.LoaderData)` pour les données du loader
- Retourner directement les données (pas `json()`)
- Utiliser `superLoaderJson` pour les données complexes (dates, decimals)

### Forms
- Validation : Zod
- Gestion : React Hook Form
- Wrapper : `<Form>`, `<FormItem>`
- Fieldset avec `:disabled` pendant le chargement

### API tRPC
- Un fichier par route : `routers/teams/create-team.ts`
- Fichier types associé : `routers/teams/create-team.types.ts`
- Schémas : `Z[RouteName]RequestSchema`, `Z[RouteName]ResponseSchema`
- OpenAPI : uniquement GET et POST
- Déconstruire l'input sur sa propre ligne
- Noms de routes : `get`, `getMany`, `find`, `create`, `update`, `delete`

### UI & Styling
- Mobile-first avec Tailwind CSS
- Shadcn UI, Radix, Tailwind Aria
- Icônes Lucide avec noms complets (`HomeIcon` vs `Home`)

### Gestion des erreurs
- Classe `AppError` personnalisée pour les erreurs
- Frontend : `const error = AppError.parse(error)` pour obtenir le code d'erreur
- Early returns et guard clauses
- Error boundaries pour les erreurs inattendues

### Traductions
- JSX : `<Trans>string</Trans>` (from `@lingui/react/macro`)
- TypeScript : `t\`string\`` (with `const { t } = useLingui()`)

## 🔐 Variables d'Environnement Requises

### Essentielles
```env
NEXTAUTH_SECRET="secret"
NEXT_PRIVATE_ENCRYPTION_KEY="<random-32-chars>"
NEXT_PRIVATE_ENCRYPTION_SECONDARY_KEY="<random-32-chars>"
NEXT_PUBLIC_WEBAPP_URL="http://localhost:3000"
NEXT_PRIVATE_INTERNAL_WEBAPP_URL="http://localhost:3000"
NEXT_PRIVATE_DATABASE_URL="postgres://documenso:password@127.0.0.1:54320/documenso"
NEXT_PRIVATE_DIRECT_DATABASE_URL="postgres://documenso:password@127.0.0.1:54320/documenso"
NEXT_PRIVATE_SMTP_FROM_NAME="Documenso"
NEXT_PRIVATE_SMTP_FROM_ADDRESS="noreply@documenso.com"
```

### Optionnelles mais courantes
```env
# OAuth
NEXT_PRIVATE_GOOGLE_CLIENT_ID=""
NEXT_PRIVATE_GOOGLE_CLIENT_SECRET=""

# Stockage S3
NEXT_PUBLIC_UPLOAD_TRANSPORT="database"  # ou "s3"
NEXT_PRIVATE_UPLOAD_ENDPOINT="http://127.0.0.1:9002"
NEXT_PRIVATE_UPLOAD_BUCKET="documenso"

# SMTP
NEXT_PRIVATE_SMTP_HOST="127.0.0.1"
NEXT_PRIVATE_SMTP_PORT=2500

# Features
NEXT_PUBLIC_FEATURE_BILLING_ENABLED=""
NEXT_PUBLIC_DISABLE_SIGNUP=""
```

## 🐳 Services Docker (Développement)

Le fichier `docker/development/compose.yml` lance :

1. **PostgreSQL** (port 54320)
   - User: documenso
   - Password: password
   - Database: documenso

2. **Inbucket** (serveur mail de dev)
   - Web UI: http://localhost:9000
   - SMTP: localhost:2500

3. **MinIO** (stockage S3-compatible)
   - Console: http://localhost:9001
   - API: http://localhost:9002
   - Credentials: documenso / password

## 🌐 Points d'accès en développement

| Service | URL | Description |
|---------|-----|-------------|
| Application | http://localhost:3001 | Interface principale |
| Emails | http://localhost:9000 | Inbucket mailserver |
| Base de données | localhost:54320 | PostgreSQL |
| Stockage S3 | http://localhost:9001 | MinIO console |

## 📦 Packages Principaux

### `@documenso/remix`
Application principale React Router avec toute la logique métier.

### `@documenso/prisma`
Schéma de base de données, migrations, seed, types générés.

### `@documenso/trpc`
Routeurs API tRPC avec validation Zod et types TypeScript.

### `@documenso/ui`
Composants UI réutilisables basés sur Shadcn et Radix.

### `@documenso/lib`
Utilitaires, constantes, helpers partagés entre tous les packages.

### `@documenso/auth`
Logique d'authentification, sessions, WebAuthn.

### `@documenso/email`
Templates d'emails avec React Email.

### `@documenso/signing`
Logique de signature de documents PDF.

### `@documenso/ee`
Fonctionnalités Enterprise Edition (license séparée).

## 🔄 Workflow de Développement

1. **Fork & Clone** le repository
2. **Copier** `.env.example` vers `.env`
3. **Lancer** `npm run d` (installation + docker + migrations + dev)
4. **Créer une branche** pour votre feature
5. **Développer** en suivant les standards de code
6. **Tester** avec Playwright
7. **Commit** avec conventional commits
8. **Push** et créer une Pull Request

## 📄 License

- **Code principal** : AGPL-3.0
- **Enterprise Edition** : License commerciale séparée

## 🔗 Liens Utiles

- **Documentation** : https://docs.documenso.com
- **Discord** : https://documen.so/discord
- **Roadmap** : https://documen.so/roadmap
- **Issues** : https://github.com/documenso/documenso/issues

## 👥 Contribution

Voir [CONTRIBUTING.md](CONTRIBUTING.md) pour les guidelines de contribution.

## 🏷️ Version

Version actuelle : **1.13.1**

