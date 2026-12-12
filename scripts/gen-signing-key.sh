#!/usr/bin/env bash
# Creates the CI signing key pair and stores the private half as GitHub Actions secrets.
# cosign.pub is committed (Kyverno needs it); cosign.key never is (see .gitignore).
# Production: the private key would live in an HSM or Vault transit engine instead.
set -euo pipefail
cd "$(dirname "$0")/.."

command -v cosign >/dev/null || { echo "cosign not installed (brew install cosign)"; exit 1; }
command -v gh >/dev/null || { echo "gh not installed"; exit 1; }

if [[ ! -f cosign.key ]]; then
  read -rsp "Choose a password for the signing key: " COSIGN_PASSWORD; echo
  export COSIGN_PASSWORD
  cosign generate-key-pair
else
  read -rsp "cosign.key exists. Enter its password: " COSIGN_PASSWORD; echo
fi

gh secret set COSIGN_PRIVATE_KEY < cosign.key
printf '%s' "$COSIGN_PASSWORD" | gh secret set COSIGN_PASSWORD
echo "Secrets COSIGN_PRIVATE_KEY and COSIGN_PASSWORD set. Commit cosign.pub."
