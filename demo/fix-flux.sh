#!/usr/bin/env bash
# DEMO: fix it again
set -euo pipefail
cd "$(dirname "$0")/.."; source env.sh
kubectl --context kind-staging -n flux-system patch kustomization podinfo \
  --type merge -p '{"spec":{"path":"./kustomize"}}'
flux --context kind-staging reconcile kustomization podinfo --with-source
flux --context kind-staging get kustomizations
