#!/usr/bin/env bash
# Installs Headlamp IN-CLUSTER on kind-prod (Helm), with user-added clusters enabled.
# Demo F: same UI, but running as a shared web app inside the cluster.
set -euo pipefail
cd "$(dirname "$0")"; source env.sh
C=kind-prod
VER=0.46.0
IMG=ghcr.io/headlamp-k8s/headlamp:v$VER

say "Pre-loading Headlamp image into prod (avoids slow in-cluster pull)"
docker pull "$IMG"
docker save --platform linux/amd64 "$IMG" -o /tmp/headlamp.tar 2>/dev/null || docker save "$IMG" -o /tmp/headlamp.tar
docker exec -i prod-control-plane ctr -n k8s.io images import --platform linux/amd64 - < /tmp/headlamp.tar

say "Installing Headlamp chart $VER in namespace headlamp"
helm repo add headlamp https://kubernetes-sigs.github.io/headlamp/ >/dev/null 2>&1 || true
helm repo update headlamp >/dev/null
helm upgrade --install headlamp headlamp/headlamp --version "$VER" \
  --kube-context $C -n headlamp --create-namespace \
  --set 'config.extraArgs={-enable-dynamic-clusters}'
kubectl --context $C -n headlamp rollout status deploy/headlamp --timeout=5m

say "Login user (demo only: cluster-admin token)"
kubectl --context $C -n headlamp create sa headlamp-admin --dry-run=client -o yaml | kubectl --context $C apply -f -
kubectl --context $C create clusterrolebinding demo-headlamp-admin --clusterrole=cluster-admin \
  --serviceaccount=headlamp:headlamp-admin --dry-run=client -o yaml | kubectl --context $C apply -f -
kubectl --context $C -n headlamp create token headlamp-admin --duration=72h > ~/headlamp-token.txt

say "Staging kubeconfig as seen from INSIDE the docker network (for 'Add cluster' in the browser)"
kind get kubeconfig --internal --name staging > ~/staging-internal-kubeconfig.yaml

echo
echo "Token:            ~/headlamp-token.txt"
echo "Staging kubeconfig: ~/staging-internal-kubeconfig.yaml"
echo "Open the UI with:  ./demo/open-incluster.sh   then browse http://localhost:8080"
