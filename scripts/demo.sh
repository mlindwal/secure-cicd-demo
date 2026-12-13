#!/usr/bin/env bash
# Live-demo helpers. Usage: scripts/demo.sh <unsigned|unsafe|drift|status>
#
# Each rejection demo isolates ONE policy, so the rejection proves that policy works:
#   unsigned: fully hardened pod, but an image CI never built  -> only the signature check can fail
#   unsafe:   our own signed image, but no hardening settings  -> only the hardening check can fail
set -euo pipefail

reject_note() { echo -e "\n==> Rejected at admission. The reason above comes from the cluster, not from this script."; }

case "${1:-}" in
  unsigned)
    echo "\$ deploy a fully hardened pod running busybox: an image our pipeline never built or signed"
    kubectl -n parts-dev apply -f - <<'YAML' || reject_note
apiVersion: v1
kind: Pod
metadata: { name: rogue }
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
  containers:
    - name: c
      image: busybox:1.36
      command: ["sleep", "3600"]
      securityContext:
        allowPrivilegeEscalation: false
YAML
    ;;
  unsafe)
    image=$(kubectl -n parts-dev get deploy parts-api -o jsonpath='{.spec.template.spec.containers[0].image}')
    echo "\$ deploy OUR OWN signed image ($image), but without the hardening settings"
    kubectl -n parts-dev apply -f - <<YAML || reject_note
apiVersion: v1
kind: Pod
metadata: { name: root-pod }
spec:
  containers:
    - name: c
      image: $image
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
