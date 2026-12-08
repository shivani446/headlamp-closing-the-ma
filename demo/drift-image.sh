#!/usr/bin/env bash
# DEMO: someone "hotfixes" prod by hand -> pod breaks -> Flux puts Git's version back
set -euo pipefail
cd "$(dirname "$0")/.."; source env.sh
kubectl --context kind-prod -n podinfo set image deploy/podinfo podinfod=ghcr.io/stefanprodan/podinfo:hotfix-by-hand
echo "Pods now fail to pull (ImagePullBackOff). Show it in Headlamp, then press Enter to let Flux heal it."
read -r
flux --context kind-prod reconcile kustomization podinfo --with-source
kubectl --context kind-prod -n podinfo get deploy podinfo -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
