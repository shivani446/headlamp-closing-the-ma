#!/usr/bin/env bash
# Adds a read-only context "prod-viewer" (ClusterRole view) for the RBAC-aware UI demo.
# In Headlamp, switch to prod-viewer: Edit / Delete / Scale buttons disappear.
set -euo pipefail
cd "$(dirname "$0")"; source env.sh
C=kind-prod

kubectl --context $C -n default create sa demo-viewer --dry-run=client -o yaml | kubectl --context $C apply -f -
kubectl --context $C create clusterrolebinding demo-viewer \
  --clusterrole=view --serviceaccount=default:demo-viewer \
  --dry-run=client -o yaml | kubectl --context $C apply -f -

TOKEN=$(kubectl --context $C -n default create token demo-viewer --duration=72h)
kubectl config set-credentials prod-viewer --token="$TOKEN" >/dev/null
kubectl config set-context prod-viewer --cluster=kind-prod --user=prod-viewer >/dev/null

say "Check: viewer can list pods but cannot delete"
kubectl --context prod-viewer auth can-i list pods -A
kubectl --context prod-viewer auth can-i delete pods -n frontend || true
