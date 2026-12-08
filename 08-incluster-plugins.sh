#!/usr/bin/env bash
# Adds plugins to the in-cluster Headlamp on kind-prod (run after 07-headlamp-incluster.sh).
# A sidecar (node:lts-alpine) downloads them from Artifact Hub into the plugins folder.
set -euo pipefail
cd "$(dirname "$0")"; source env.sh
C=kind-prod
NODE_IMG=node:lts-alpine

say "Pre-loading $NODE_IMG into prod (plugin manager sidecar)"
docker pull "$NODE_IMG"
docker save --platform linux/amd64 "$NODE_IMG" -o /tmp/node.tar 2>/dev/null || docker save "$NODE_IMG" -o /tmp/node.tar
docker exec -i prod-control-plane ctr -n k8s.io images import --platform linux/amd64 - < /tmp/node.tar

say "Upgrading Headlamp with pluginsManager"
helm upgrade headlamp headlamp/headlamp --version 0.46.0 \
  --kube-context $C -n headlamp --reuse-values \
  -f manifests/headlamp-plugins-values.yaml
kubectl --context $C -n headlamp rollout status deploy/headlamp --timeout=10m

say "Plugin install log (Ctrl+C when you see all plugins installed)"
kubectl --context $C -n headlamp logs deploy/headlamp -c headlamp-plugin -f --tail=50
