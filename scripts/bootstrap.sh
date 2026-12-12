#!/usr/bin/env bash
# Spins up the whole demo platform locally: kind cluster + Argo CD + Kyverno + policies + apps.
# Usage: scripts/bootstrap.sh [repo-url]   (defaults to the git remote "origin")
set -euo pipefail
cd "$(dirname "$0")/.."

for t in docker kind kubectl helm; do
  command -v "$t" >/dev/null || { echo "missing: $t (brew install $t)"; exit 1; }
done
[[ -f cosign.pub ]] || { echo "cosign.pub missing: run scripts/gen-signing-key.sh first"; exit 1; }

REPO_URL="${1:-$(git remote get-url origin)}"
REPO_URL="${REPO_URL/git@github.com:/https://github.com/}"
echo "==> GitOps source: $REPO_URL"

if ! kind get clusters | grep -qx delivery-demo; then
  echo "==> Creating kind cluster"
  kind create cluster --config platform/kind-config.yaml
fi
kubectl config use-context kind-delivery-demo

echo "==> Installing Argo CD"
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd --server-side --force-conflicts \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s
kubectl -n argocd rollout status deploy/argocd-repo-server --timeout=300s

echo "==> Installing Kyverno"
helm repo add kyverno https://kyverno.github.io/kyverno/ >/dev/null 2>&1 || true
helm repo update kyverno >/dev/null
helm upgrade --install kyverno kyverno/kyverno --version 3.10.0 -n kyverno --create-namespace --wait --timeout 5m

echo "==> Applying admission policies"
kubectl apply -f platform/policies/pod-security.yaml
# Insert the public key, indented to match the YAML block scalar.
python3 - <<'PY' | kubectl apply -f -
import re, pathlib
policy = pathlib.Path("platform/policies/verify-image-signature.yaml").read_text()
key = pathlib.Path("cosign.pub").read_text().strip()
def indent(m):
    pad = m.group(1)
    return "\n".join(pad + line for line in key.splitlines())
print(re.sub(r"^( *)COSIGN_PUBLIC_KEY$", indent, policy, flags=re.M))
PY

echo "==> Registering applications with Argo CD"
sed "s#REPO_URL#${REPO_URL}#g" gitops/argocd/applications.yaml | kubectl apply -f -

cat <<MSG

Done.
  Argo CD UI : kubectl -n argocd port-forward svc/argocd-server 8443:443  ->  https://localhost:8443
  User/pass  : admin / $(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)
  App        : kubectl -n parts-dev port-forward svc/parts-api 8080:80  ->  curl localhost:8080/version
MSG
