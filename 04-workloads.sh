#!/usr/bin/env bash
# Team workloads on both clusters + one hand-applied "legacy-batch" in prod only.
set -euo pipefail
cd "$(dirname "$0")"; source env.sh

for c in $CLUSTERS; do
  say "[$c] Team workloads"
  kubectl --context "$(ctx "$c")" apply -f manifests/teams.yaml
done

say "[prod] legacy-batch (not in Git)"
kubectl --context kind-prod apply -f manifests/legacy-batch.yaml
