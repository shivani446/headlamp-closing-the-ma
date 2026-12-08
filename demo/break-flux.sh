#!/usr/bin/env bash
# DEMO: break the podinfo Kustomization on staging (path that doesn't exist in Git)
set -euo pipefail
cd "$(dirname "$0")/.."; source env.sh
kubectl --context kind-staging -n flux-system patch kustomization podinfo \
  --type merge -p '{"spec":{"path":"./does-not-exist"}}'
flux --context kind-staging reconcile kustomization podinfo || true
flux --context kind-staging get kustomizations
