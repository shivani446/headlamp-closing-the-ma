#!/usr/bin/env bash
# Copies the demo kubeconfig to Windows so Headlamp Desktop (Windows) can load it.
# Usage: ./06-export-for-windows.sh <your-windows-username>
set -euo pipefail
cd "$(dirname "$0")"; source env.sh

WINUSER="${1:-$(cmd.exe /c 'echo %USERNAME%' 2>/dev/null | tr -d '\r')}"
DEST="/mnt/c/Users/$WINUSER/.kube"
mkdir -p "$DEST"
kubectl config view --flatten > "$DEST/headlamp-demo.yaml"

say "Written: C:\\Users\\$WINUSER\\.kube\\headlamp-demo.yaml"
echo "Headlamp: Home -> Add Cluster -> Load from KubeConfig -> pick that file -> select kind-staging, kind-prod, prod-viewer"
echo "Quick test from PowerShell:  kubectl --kubeconfig \$HOME\\.kube\\headlamp-demo.yaml --context kind-prod get nodes"
