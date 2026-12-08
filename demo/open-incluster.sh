#!/usr/bin/env bash
# Port-forwards in-cluster Headlamp to http://localhost:8080 (works from the Windows browser too)
set -euo pipefail
cd "$(dirname "$0")/.."; source env.sh
echo "Login token (copy it):"
cat ~/headlamp-token.txt; echo
echo
echo "Open http://localhost:8080   (Ctrl+C to stop)"
kubectl --context kind-prod -n headlamp port-forward svc/headlamp 8080:80
