#!/usr/bin/env bash
# Prépare DB Cloud SQL, secrets et IAM pour documenso sur Cloud Run.
# Usage: ./infra/gcp/predeploy.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/gcp-env.sh
source "${SCRIPT_DIR}/lib/gcp-env.sh"

gcloud config set project "$GCP_PROJECT_ID" >/dev/null

echo "=== documenso predeploy — ${GCP_PROJECT_ID} ==="

# ---------------------------------------------------------------------------
# Helpers secrets
# ---------------------------------------------------------------------------
ensure_secret() {
  local name="$1"
  if ! gcloud secrets describe "$name" --project="$GCP_PROJECT_ID" >/dev/null 2>&1; then
    echo "→ CREATE secret ${name}"
    gcloud secrets create "$name" --replication-policy=automatic --project="$GCP_PROJECT_ID" --quiet
  fi
}

add_secret_version() {
  local name="$1"
  local value="$2"
  ensure_secret "$name"
  echo -n "$value" | gcloud secrets versions add "$name" --data-file=- --project="$GCP_PROJECT_ID" --quiet
}

has_secret_version() {
  local name="$1"
  gcloud secrets versions access latest --secret="$name" --project="$GCP_PROJECT_ID" >/dev/null 2>&1
}

# ---------------------------------------------------------------------------
# Compte de service Cloud Run
# ---------------------------------------------------------------------------
SA_EMAIL="${SERVICE_ACCOUNT}@${GCP_PROJECT_ID}.iam.gserviceaccount.com"
CB_SA="$(gcloud projects describe "$GCP_PROJECT_ID" --format='value(projectNumber)')@cloudbuild.gserviceaccount.com"

if ! gcloud iam service-accounts describe "$SA_EMAIL" --project="$GCP_PROJECT_ID" >/dev/null 2>&1; then
  echo "→ CREATE service account ${SERVICE_ACCOUNT}"
  gcloud iam service-accounts create "$SERVICE_ACCOUNT" \
    --display-name="documenso Cloud Run" --project="$GCP_PROJECT_ID" --quiet
fi

echo "→ IAM Cloud Build"
for role in roles/run.admin roles/artifactregistry.writer roles/iam.serviceAccountUser roles/secretmanager.secretAccessor; do
  gcloud projects add-iam-policy-binding "$GCP_PROJECT_ID" \
    --member="serviceAccount:${CB_SA}" --role="$role" --quiet >/dev/null 2>&1 || true
done

gcloud iam service-accounts add-iam-policy-binding "$SA_EMAIL" \
  --member="serviceAccount:${CB_SA}" --role="roles/iam.serviceAccountUser" --quiet >/dev/null 2>&1 || true

echo "→ IAM ${SA_EMAIL}"
for role in roles/cloudsql.client roles/secretmanager.secretAccessor roles/run.invoker roles/run.developer; do
  gcloud projects add-iam-policy-binding "$GCP_PROJECT_ID" \
    --member="serviceAccount:${SA_EMAIL}" --role="$role" --quiet >/dev/null 2>&1 || true
done

# ---------------------------------------------------------------------------
# Artifact Registry
# ---------------------------------------------------------------------------
if ! gcloud artifacts repositories describe "$AR_REPO" \
  --location="$GCP_AR_REGION" --project="$GCP_PROJECT_ID" >/dev/null 2>&1; then
  echo "→ CREATE Artifact Registry ${AR_REPO}"
  gcloud artifacts repositories create "$AR_REPO" \
    --repository-format=docker --location="$GCP_AR_REGION" \
    --project="$GCP_PROJECT_ID" --quiet
fi

# ---------------------------------------------------------------------------
# PostgreSQL — base et utilisateur sur l'instance partagée
# ---------------------------------------------------------------------------
echo "→ PostgreSQL (${SQL_INSTANCE})"
if ! gcloud sql databases describe "$DB_NAME" \
  --instance="$SQL_INSTANCE" --project="$GCP_PROJECT_ID" >/dev/null 2>&1; then
  gcloud sql databases create "$DB_NAME" \
    --instance="$SQL_INSTANCE" --project="$GCP_PROJECT_ID" --quiet
  echo "  Base ${DB_NAME} créée"
else
  echo "  Base ${DB_NAME} existe"
fi

if ! gcloud sql users list --instance="$SQL_INSTANCE" --project="$GCP_PROJECT_ID" \
  --format='value(name)' | grep -qx "$DB_USER"; then
  DB_PASS="${DOCUMENSO_DB_PASSWORD:-$(openssl rand -base64 24 | tr -d '/+=' | head -c 32)}"
  echo "→ CREATE USER ${DB_USER}"
  gcloud sql users create "$DB_USER" \
    --instance="$SQL_INSTANCE" --project="$GCP_PROJECT_ID" --password="$DB_PASS" --quiet
  add_secret_version "documenso-db-password" "$DB_PASS"
else
  DB_PASS="$(gcloud secrets versions access latest \
    --secret=documenso-db-password --project="$GCP_PROJECT_ID" 2>/dev/null || true)"
  if [[ -z "$DB_PASS" ]]; then
    echo "ERREUR: utilisateur ${DB_USER} existe mais secret documenso-db-password vide" >&2
    exit 1
  fi
  echo "  Utilisateur ${DB_USER} existe"
fi

# URL Prisma via Cloud SQL Auth Proxy socket
ENC_PASS="$(python3 -c "import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1], safe=''))" "$DB_PASS")"
DATABASE_URL="postgresql://${DB_USER}:${ENC_PASS}@localhost/${DB_NAME}?host=/cloudsql/${CLOUDSQL_INSTANCE}"
add_secret_version "documenso-database-url" "$DATABASE_URL"
echo "→ documenso-database-url mis à jour"

# ---------------------------------------------------------------------------
# Secrets crypto (générés si absents)
# ---------------------------------------------------------------------------
if ! has_secret_version "documenso-nextauth-secret"; then
  SECRET="$(openssl rand -base64 48 | tr -d '/+=' | head -c 64)"
  add_secret_version "documenso-nextauth-secret" "$SECRET"
  echo "→ documenso-nextauth-secret créé"
else
  echo "  documenso-nextauth-secret existe"
fi

if ! has_secret_version "documenso-encryption-key"; then
  KEY="$(openssl rand -base64 32 | tr -d '/+=' | head -c 32)"
  add_secret_version "documenso-encryption-key" "$KEY"
  echo "→ documenso-encryption-key créé"
else
  echo "  documenso-encryption-key existe"
fi

if ! has_secret_version "documenso-encryption-secondary-key"; then
  KEY="$(openssl rand -base64 32 | tr -d '/+=' | head -c 32)"
  add_secret_version "documenso-encryption-secondary-key" "$KEY"
  echo "→ documenso-encryption-secondary-key créé"
else
  echo "  documenso-encryption-secondary-key existe"
fi

# ---------------------------------------------------------------------------
# Secret SMTP OVH (mot de passe à fournir via DOCUMENSO_SMTP_PASSWORD)
# ---------------------------------------------------------------------------
ensure_secret "documenso-smtp-password"
if ! has_secret_version "documenso-smtp-password"; then
  if [[ -n "${DOCUMENSO_SMTP_PASSWORD:-}" ]]; then
    add_secret_version "documenso-smtp-password" "$DOCUMENSO_SMTP_PASSWORD"
    echo "→ documenso-smtp-password créé"
  else
    echo "  documenso-smtp-password sans version"
    echo "  → DOCUMENSO_SMTP_PASSWORD='...' ./infra/gcp/predeploy.sh"
  fi
else
  echo "  documenso-smtp-password existe"
fi

# ---------------------------------------------------------------------------
# Secret certificat signature PDF (base64 .p12 à fournir via DOCUMENSO_SIGNING_CERT)
# ---------------------------------------------------------------------------
ensure_secret "documenso-signing-cert"
ensure_secret "documenso-signing-passphrase"
if ! has_secret_version "documenso-signing-cert"; then
  if [[ -n "${DOCUMENSO_SIGNING_CERT:-}" ]]; then
    add_secret_version "documenso-signing-cert" "$DOCUMENSO_SIGNING_CERT"
    echo "→ documenso-signing-cert créé"
  else
    echo "  documenso-signing-cert sans version"
    echo "  → DOCUMENSO_SIGNING_CERT=\$(base64 -w0 cert.p12) ./infra/gcp/predeploy.sh"
  fi
else
  echo "  documenso-signing-cert existe"
fi
if ! has_secret_version "documenso-signing-passphrase"; then
  if [[ -n "${DOCUMENSO_SIGNING_PASSPHRASE:-}" ]]; then
    add_secret_version "documenso-signing-passphrase" "$DOCUMENSO_SIGNING_PASSPHRASE"
    echo "→ documenso-signing-passphrase créé"
  fi
else
  echo "  documenso-signing-passphrase existe"
fi

# ---------------------------------------------------------------------------
# Accès secrets au compte de service Cloud Run
# ---------------------------------------------------------------------------
COMPUTE_SA="$(gcloud projects describe "$GCP_PROJECT_ID" \
  --format='value(projectNumber)')-compute@developer.gserviceaccount.com"

for secret in \
  documenso-nextauth-secret \
  documenso-encryption-key \
  documenso-encryption-secondary-key \
  documenso-database-url \
  documenso-smtp-password \
  documenso-signing-cert \
  documenso-signing-passphrase; do
  if gcloud secrets describe "$secret" --project="$GCP_PROJECT_ID" >/dev/null 2>&1; then
    for member in "serviceAccount:${SA_EMAIL}" "serviceAccount:${COMPUTE_SA}"; do
      gcloud secrets add-iam-policy-binding "$secret" \
        --project="$GCP_PROJECT_ID" \
        --member="$member" \
        --role=roles/secretmanager.secretAccessor \
        --quiet >/dev/null 2>&1 || true
    done
  fi
done

echo ""
echo "Prêt pour :"
echo "  gcloud builds submit --config=infra/gcp/cloudbuild.yaml"
echo "  ./infra/gcp/setup-custom-domain.sh"
