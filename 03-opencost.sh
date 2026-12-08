#!/usr/bin/env bash
# Installs Prometheus (prometheus-system) + OpenCost (opencost) on both clusters.
# OpenCost chart defaults already point at prometheus-server.prometheus-system:80.
# The Headlamp OpenCost plugin auto-discovers the service via label app.kubernetes.io/name=opencost.
set -euo pipefail
cd "$(dirname "$0")"; source env.sh

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null 2>&1 || true
helm repo add opencost-charts https://opencost.github.io/opencost-helm-chart >/dev/null 2>&1 || true
helm repo update >/dev/null

for c in $CLUSTERS; do
  C=$(ctx "$c")
  say "[$c] Prometheus"
  helm upgrade --install prometheus prometheus-community/prometheus \
    --kube-context "$C" -n prometheus-system --create-namespace \
    --set prometheus-pushgateway.enabled=false \
    --set alertmanager.enabled=false \
    -f manifests/opencost-scrape.yaml

  say "[$c] OpenCost"
  helm upgrade --install opencost opencost-charts/opencost \
    --kube-context "$C" -n opencost --create-namespace
done

for c in $CLUSTERS; do
  say "[$c] Waiting for pods"
  kubectl --context "$(ctx "$c")" -n prometheus-system rollout status deploy/prometheus-server --timeout=5m
  kubectl --context "$(ctx "$c")" -n opencost rollout status deploy/opencost --timeout=5m
done

say "Done. Cost data needs ~15-30 min of scrapes before it shows in Headlamp."
