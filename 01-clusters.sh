#!/usr/bin/env bash
# Creates two kind clusters: kind-staging and kind-prod
set -euo pipefail
cd "$(dirname "$0")"; source env.sh
mkdir -p "$(dirname "$KUBECONFIG")"

for c in $CLUSTERS; do
  if kind get clusters 2>/dev/null | grep -qx "$c"; then
    say "Cluster $c already exists"
  else
    say "Creating cluster $c"
    kind create cluster --name "$c" --wait 120s
  fi
done

kubectl config get-contexts
