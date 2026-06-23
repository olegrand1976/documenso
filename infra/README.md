# Déploiement Documenso — GCP Premedica

Documenso est déployé sur le projet GCP **`premedica-prod-2025`**, en réutilisant
l'infrastructure partagée Premedica (Cloud SQL, VPC connector, Load Balancer).

## Architecture

```
https://documenso.ll-it-sc.be
       ↓
Cloud Load Balancer (staging-premedica-care-urlmap) — IP 34.54.99.89
       ↓
Cloud Run documenso-web (europe-west9)
       ↓ (Cloud SQL Auth Proxy socket)
Cloud SQL premedica-db-staging → base documenso
```

## Ressources GCP utilisées

| Ressource | Valeur |
|-----------|--------|
| Projet | `premedica-prod-2025` |
| Région Cloud Run | `europe-west9` (Paris) |
| Région Artifact Registry | `europe-west1` (Belgique) |
| Instance Cloud SQL | `premedica-db-staging` (partagée) |
| Base de données | `documenso` |
| Utilisateur DB | `documenso_app` |
| VPC Connector | `premedica-connector` (partagé) |
| Compte de service | `documenso-run` |
| AR repo | `documenso` |
| Service Cloud Run | `documenso-web` |
| Domaine | `documenso.ll-it-sc.be` |
| LB IP | `34.54.99.89` |
| Email | OVH SMTP `pro1.mail.ovh.net:587` |

## Première installation

### 1. Prérequis

```bash
gcloud auth login
gcloud config set project premedica-prod-2025
```

### 2. Certificat de signature PDF (une seule fois)

```bash
# Génère un .p12 auto-signé et l'injecte dans Secret Manager
./infra/gcp/generate-signing-cert.sh
```

### 3. Predeploy — DB, secrets, IAM, Artifact Registry

```bash
# Mot de passe OVH requis au premier lancement
DOCUMENSO_SMTP_PASSWORD='<mot_de_passe_ovh>' ./infra/gcp/predeploy.sh
```

Le script est idempotent : il peut être relancé sans risque.

### 4. Build et déploiement

```bash
gcloud builds submit --config=infra/gcp/cloudbuild.yaml
```

### 5. Domaine custom

```bash
./infra/gcp/setup-custom-domain.sh
```

Puis ajouter l'enregistrement DNS OVH (zone `ll-it-sc.be`) :
```
documenso    A    34.54.99.89
```

## Déploiements suivants

Tout push sur `main` peut déclencher le pipeline via Cloud Build :

```bash
gcloud builds submit --config=infra/gcp/cloudbuild.yaml
```

## Secrets dans Secret Manager

| Secret | Contenu |
|--------|---------|
| `documenso-nextauth-secret` | Secret sessions NextAuth |
| `documenso-encryption-key` | Clé chiffrement symétrique |
| `documenso-encryption-secondary-key` | Clé secondaire |
| `documenso-database-url` | URL PostgreSQL (socket Cloud SQL) |
| `documenso-db-password` | Mot de passe DB (usage interne) |
| `documenso-smtp-password` | Mot de passe SMTP OVH |
| `documenso-signing-cert` | Certificat .p12 encodé base64 |
| `documenso-signing-passphrase` | Passphrase du .p12 |

## Fichiers

| Fichier | Rôle |
|---------|------|
| `gcp/lib/gcp-env.sh` | Configuration centralisée |
| `gcp/predeploy.sh` | Setup DB, secrets, SA, AR (idempotent) |
| `gcp/cloudbuild.yaml` | Pipeline build + deploy |
| `gcp/setup-custom-domain.sh` | Ajout du domaine au LB partagé |
| `gcp/generate-signing-cert.sh` | Génération certificat .p12 (première install) |
