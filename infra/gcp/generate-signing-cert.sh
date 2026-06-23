#!/usr/bin/env bash
# Génère un certificat .p12 auto-signé pour la signature PDF Documenso,
# puis l'injecte dans Secret Manager.
#
# Usage:
#   ./infra/gcp/generate-signing-cert.sh
#
# Variables optionnelles :
#   CERT_PASSPHRASE   — passphrase du .p12 (générée aléatoirement si absente)
#   CERT_SUBJ         — sujet du certificat (valeur par défaut ci-dessous)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/gcp-env.sh
source "${SCRIPT_DIR}/lib/gcp-env.sh"

CERT_PASSPHRASE="${CERT_PASSPHRASE:-$(openssl rand -base64 18 | tr -d '/+=' | head -c 24)}"
CERT_SUBJ="${CERT_SUBJ:-/C=BE/ST=Bruxelles/L=Bruxelles/O=LL-IT Software and Computer/OU=Signing/CN=documenso.ll-it-sc.be}"

TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT

echo "→ Génération clé RSA 2048 bits"
openssl genrsa -out "$TMPDIR/signing.key" 2048

echo "→ Certificat auto-signé (10 ans)"
openssl req -new -x509 \
  -key "$TMPDIR/signing.key" \
  -out "$TMPDIR/signing.crt" \
  -days 3650 \
  -subj "$CERT_SUBJ"

echo "→ Export .p12"
openssl pkcs12 -export \
  -inkey "$TMPDIR/signing.key" \
  -in "$TMPDIR/signing.crt" \
  -out "$TMPDIR/signing.p12" \
  -passout "pass:${CERT_PASSPHRASE}" \
  -name "documenso-signing"

CERT_B64="$(base64 -w 0 "$TMPDIR/signing.p12")"

echo "→ Injection dans Secret Manager"
gcloud config set project "$GCP_PROJECT_ID" >/dev/null

if ! gcloud secrets describe "documenso-signing-cert" --project="$GCP_PROJECT_ID" >/dev/null 2>&1; then
  gcloud secrets create "documenso-signing-cert" --replication-policy=automatic --project="$GCP_PROJECT_ID" --quiet
fi
echo -n "$CERT_B64" | gcloud secrets versions add "documenso-signing-cert" \
  --data-file=- --project="$GCP_PROJECT_ID" --quiet
echo "  documenso-signing-cert mis à jour"

if ! gcloud secrets describe "documenso-signing-passphrase" --project="$GCP_PROJECT_ID" >/dev/null 2>&1; then
  gcloud secrets create "documenso-signing-passphrase" --replication-policy=automatic --project="$GCP_PROJECT_ID" --quiet
fi
echo -n "$CERT_PASSPHRASE" | gcloud secrets versions add "documenso-signing-passphrase" \
  --data-file=- --project="$GCP_PROJECT_ID" --quiet
echo "  documenso-signing-passphrase mis à jour"

cat <<EOF

Certificat de signature créé et stocké dans Secret Manager.
Passphrase : ${CERT_PASSPHRASE}

EOF
