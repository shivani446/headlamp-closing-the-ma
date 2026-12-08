#!/usr/bin/env bash
# Installs kind, kubectl, helm and the flux CLI if missing (Linux / WSL, amd64).
set -euo pipefail
cd "$(dirname "$0")"; source env.sh

BIN=/usr/local/bin

if ! command -v docker >/dev/null || ! docker info >/dev/null 2>&1; then
  echo "Docker is not running. Start Docker Desktop (with WSL integration) first."; exit 1
fi

if ! command -v kind >/dev/null; then
  say "Installing kind"
  curl -sSLo /tmp/kind https://github.com/kubernetes-sigs/kind/releases/latest/download/kind-linux-amd64
  sudo install /tmp/kind $BIN/kind
fi

if ! command -v kubectl >/dev/null; then
  say "Installing kubectl"
  curl -sSLo /tmp/kubectl "https://dl.k8s.io/release/$(curl -sL https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
  sudo install /tmp/kubectl $BIN/kubectl
fi

if ! command -v helm >/dev/null; then
  say "Installing helm"
  curl -sSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
fi

if ! command -v flux >/dev/null; then
  say "Installing flux CLI"
  curl -s https://fluxcd.io/install.sh | sudo bash
fi

say "Versions"
kind version; kubectl version --client | head -1; helm version --short; flux version --client
