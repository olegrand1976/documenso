# Déploiement Documenso — GCP Premedica

Documenso est déployé sur le projet GCP **`premedica-prod-2025`**, en réutilisant
l'infrastructure partagée Premedica (Cloud SQL, réseau VPC `default` en sortie directe, Load Balancer).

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
| Sortie VPC | directe, réseau/sous-réseau `default`, `private-ranges-only` (le connecteur `premedica-connector` n'existe plus) |
| Entrée (ingress) | `internal-and-cloud-load-balancing` : seul le Load Balancer joint le service |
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

## Sécurité (revue du 20/12/2026)

| Réglage | Valeur | Pourquoi |
|---------|--------|----------|
| `NEXT_PUBLIC_DISABLE_SIGNUP` | `true` | Instance privée : pas d'inscription publique (les comptes sont créés par un admin ou par invitation). |
| `NEXT_PRIVATE_TRUSTED_PROXY_HOPS` | `2` | Adresse client = avant-dernière entrée de `X-Forwarded-For` (ajoutée par le Load Balancer). Sans ce réglage, la limitation de débit lit la première entrée, fournie par le client : contournable. |
| `--ingress` | `internal-and-cloud-load-balancing` | L'URL `*.run.app` n'est plus joignable directement (sinon le nombre de sauts du proxy change et la limitation redevient contournable). |
| Webhooks | filtre amont `assertNotPrivateUrl` + 0.0.0.0/8 et 100.64.0.0/10 | Pas d'appel vers le réseau interne ni la métadonnée GCP depuis un webhook. |

Vérifier `NEXT_PRIVATE_TRUSTED_PROXY_HOPS` après un déploiement : se connecter, puis comparer l'adresse IP
affichée dans *Paramètres → Sécurité → Activité récente* avec sa propre adresse publique. Si c'est l'IP du
Load Balancer (`34.54.99.89`), passer à `1` ; si c'est une IP fournie par le client, augmenter.

## Montée de version (ex. 2.13 → 2.23.1)

Les migrations Prisma sont appliquées **au démarrage du conteneur** (`docker/start.sh` : `prisma migrate deploy`) :
le premier démarrage de la nouvelle révision modifie la base. Certaines migrations ne sont pas réversibles
(ex. `20261111000000_lowercase_user_emails` réécrit des adresses e-mail ; colonnes `NOT NULL` sans valeur par
défaut que l'ancienne version ne sait pas remplir). Un retour arrière = révision précédente **et** restauration
de l'export de la base.

```bash
PROJECT=premedica-prod-2025
STAMP=$(date +%Y%m%d-%H%M)

# 0. Noter la révision en service (retour arrière)
gcloud run services describe documenso-web --project=$PROJECT --region=europe-west9 \
  --format='value(status.traffic[0].revisionName)'

# 1. Export de la base documenso seule (l'instance est partagée : ne pas restaurer une sauvegarde d'instance)
gcloud sql export sql premedica-db-staging \
  gs://premedica-prod-2025-db-exports/documenso/avant-maj-$STAMP.sql.gz \
  --database=documenso --project=$PROJECT

# 2. Build + déploiement (Cloud Build : image web:$BUILD_ID puis gcloud run deploy)
gcloud builds submit --project=$PROJECT --config=infra/gcp/cloudbuild.yaml .

# 3. Vérifications
gcloud run services logs read documenso-web --project=$PROJECT --region=europe-west9 --limit=100 \
  | grep -E 'migrat|error|Error'
#    puis dans un navigateur : /signin (pas de lien d'inscription), /signup (refusé), signature d'un document test.

# 4. Retour arrière si besoin (REVISION = valeur notée à l'étape 0)
gcloud run services update-traffic documenso-web --project=$PROJECT --region=europe-west9 \
  --to-revisions=REVISION=100
#    + restauration de l'export : l'export ne contient pas de DROP, il faut repartir d'une base vide
#      (service documenso-web arrêté ou à 0 trafic pendant l'opération) :
# gcloud sql databases delete documenso --instance=premedica-db-staging --project=$PROJECT
# gcloud sql databases create documenso --instance=premedica-db-staging --project=$PROJECT
# gcloud sql import sql premedica-db-staging gs://premedica-prod-2025-db-exports/documenso/avant-maj-$STAMP.sql.gz \
#   --database=documenso --user=documenso_app --project=$PROJECT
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
