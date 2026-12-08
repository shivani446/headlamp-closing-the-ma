#!/usr/bin/env bash
# Installs Flux on both clusters and deploys:
#   - Kustomization "podinfo"  (GitRepository -> ./kustomize)  in ns podinfo
#   - HelmRelease   "frontend" (OCI HelmRepository podinfo chart) in ns frontend
# No Git token needed: we pull the public stefanprodan/podinfo repo.
set -euo pipefail
cd "$(dirname "$0")"; source env.sh

for c in $CLUSTERS; do
  C=$(ctx "$c"); SV_VAR="SEMVER_$c"; SEMVER="${!SV_VAR}"
  say "[$c] Installing Flux"
  flux install --context "$C"

  kubectl --context "$C" create ns podinfo  --dry-run=client -o yaml | kubectl --context "$C" apply -f -
  kubectl --context "$C" create ns frontend --dry-run=client -o yaml | kubectl --context "$C" apply -f -

  say "[$c] GitRepository + Kustomization (podinfo $SEMVER)"
  flux --context "$C" create source git podinfo \
    --url=https://github.com/stefanprodan/podinfo \
    --tag-semver="$SEMVER" --interval=1m

  flux --context "$C" create kustomization podinfo \
    --source=GitRepository/podinfo --path=./kustomize \
    --target-namespace=podinfo --prune=true --wait=true \
    --interval=1m --timeout=3m

  say "[$c] HelmRepository (OCI) + HelmRelease frontend"
  flux --context "$C" create source helm podinfo \
    --url=oci://ghcr.io/stefanprodan/charts --interval=10m

  REPLICAS=1; [ "$c" = "prod" ] && REPLICAS=3
  cat > /tmp/frontend-values-$c.yaml <<EOF
replicaCount: $REPLICAS
ui:
  message: "Hello from $c"
  color: "#7b2d8e"
resources:
  requests:
    cpu: 100m
    memory: 64Mi
EOF
  flux --context "$C" create helmrelease frontend \
    --source=HelmRepository/podinfo --chart=podinfo \
    --target-namespace=frontend --values=/tmp/frontend-values-$c.yaml \
    --interval=1m
done

for c in $CLUSTERS; do
  say "[$c] Flux status"
  flux --context "$(ctx "$c")" get all -A
done
