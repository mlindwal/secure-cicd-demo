#!/usr/bin/env bash
# Live-demo helpers. Usage: scripts/demo.sh <unsigned|unsafe|drift|status>
set -euo pipefail

case "${1:-}" in
  unsigned)
    echo "\$ kubectl -n parts-dev run rogue --image=nginx:1.27   # not built by our pipeline"
    kubectl -n parts-dev run rogue --image=nginx:1.27 || echo -e "\n==> Rejected at admission: no valid CI signature."
    ;;
  unsafe)
    echo "\$ deploy a pod that wants to run as root"
    kubectl -n parts-dev apply -f - <<'YAML' || echo -e "\n==> Rejected: hardening policy enforced by the cluster."
apiVersion: v1
kind: Pod
metadata: { name: root-pod }
spec:
  containers:
    - name: c
      image: busybox:1.36
      command: ["sleep", "3600"]
YAML
    ;;
  drift)
    echo "\$ kubectl -n parts-dev scale deploy/parts-api --replicas=5   # a 'quick fix' outside git"
    kubectl -n parts-dev scale deploy/parts-api --replicas=5
    echo "==> Watching Argo CD revert it to what git says (Ctrl-C to stop)"
    kubectl -n parts-dev get deploy parts-api -w
    ;;
  status)
    kubectl -n argocd get applications
    for ns in parts-dev parts-prod; do echo "--- $ns"; kubectl -n "$ns" get deploy,pods 2>/dev/null || true; done
    ;;
  *)
    echo "usage: $0 <unsigned|unsafe|drift|status>"; exit 1 ;;
esac
