#!/usr/bin/env bash
# Installs real backends for the plugin ecosystem tour, on kind-prod:
#   cert-manager (+ self-signed Certificate)   -> cert-manager plugin
#   Kyverno      (+ Audit policy, reports)     -> Kyverno plugin
#   KEDA         (+ cron ScaledObject)         -> KEDA plugin
#   Velero+MinIO (+ Backup and Schedule)       -> Velero plugin
# Karpenter needs a cloud provider, so it stays catalog-only.
# Images are pre-loaded into the kind node first (slow-network safe).
set -uo pipefail
cd "$(dirname "$0")"; source env.sh
C=kind-prod
NODE=prod-control-plane

load() {  # load <image>: docker pull once, import into the kind node
  local img="$1"
  if docker exec "$NODE" crictl inspecti "$img" >/dev/null 2>&1; then echo "  ✓ $img (already in node)"; return; fi
  echo "  ↓ $img"
  for i in 1 2 3; do docker pull -q "$img" >/dev/null && break; echo "    retry $i"; sleep 3; done
  docker save --platform linux/amd64 "$img" -o /tmp/img.tar 2>/dev/null || docker save "$img" -o /tmp/img.tar
  docker exec -i "$NODE" ctr -n k8s.io images import --platform linux/amd64 - < /tmp/img.tar >/dev/null && echo "  ✓ $img"
}
images_of() {  # images_of <helm template args...>: list every image a chart would run
  helm template x "$@" 2>/dev/null | grep -oE 'image: *"?[^" ]+' | sed -E 's/image: *"?//' | sort -u
}

helm repo add jetstack https://charts.jetstack.io >/dev/null 2>&1 || true
helm repo add kyverno https://kyverno.github.io/kyverno/ >/dev/null 2>&1 || true
helm repo add kedacore https://kedacore.github.io/charts >/dev/null 2>&1 || true
helm repo add vmware-tanzu https://vmware-tanzu.github.io/helm-charts >/dev/null 2>&1 || true
helm repo update >/dev/null

# ---------------- cert-manager ----------------
say "cert-manager"
for i in $(images_of jetstack/cert-manager --set crds.enabled=true); do load "$i"; done
helm upgrade --install cert-manager jetstack/cert-manager --kube-context $C \
  -n cert-manager --create-namespace --set crds.enabled=true --wait --timeout 10m
kubectl --context $C apply -f manifests/eco-cert-manager.yaml

# ---------------- Kyverno ----------------
say "Kyverno"
KY_ARGS="--set cleanupController.enabled=false"
for i in $(images_of kyverno/kyverno $KY_ARGS); do load "$i"; done
helm upgrade --install kyverno kyverno/kyverno --kube-context $C \
  -n kyverno --create-namespace $KY_ARGS --wait --timeout 10m
kubectl --context $C apply -f manifests/eco-kyverno.yaml

# ---------------- KEDA ----------------
say "KEDA"
for i in $(images_of kedacore/keda); do load "$i"; done
helm upgrade --install keda kedacore/keda --kube-context $C \
  -n keda --create-namespace --wait --timeout 10m
kubectl --context $C apply -f manifests/eco-keda.yaml

# ---------------- Velero + MinIO ----------------
say "MinIO (backup storage)"
load cgr.dev/chainguard/minio:latest; load cgr.dev/chainguard/minio-client:latest
kubectl --context $C apply -f manifests/eco-minio.yaml
kubectl --context $C -n minio rollout status deploy/minio --timeout=5m

say "Velero"
for i in $(images_of vmware-tanzu/velero -f manifests/eco-velero-values.yaml); do load "$i"; done
load velero/velero-plugin-for-aws:v1.14.5
helm upgrade --install velero vmware-tanzu/velero --kube-context $C \
  -n velero --create-namespace -f manifests/eco-velero-values.yaml --wait --timeout 10m
sleep 20
kubectl --context $C apply -f manifests/eco-velero-backup.yaml

say "Status"
for ns in cert-manager kyverno keda minio velero; do
  echo "--- $ns"; kubectl --context $C -n $ns get pods --no-headers | awk '{print "  "$1, $2, $3}'
done
echo
kubectl --context $C get certificate -A
kubectl --context $C get scaledobject -A
kubectl --context $C -n velero get backups.velero.io
echo
echo "Policy reports appear within ~1 min:  kubectl --context $C get policyreport -A"
