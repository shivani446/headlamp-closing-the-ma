#!/usr/bin/env bash
# Deletes both demo clusters and the demo kubeconfig
set -euo pipefail
cd "$(dirname "$0")"; source env.sh
for c in $CLUSTERS; do kind delete cluster --name "$c"; done
rm -f "$KUBECONFIG"
