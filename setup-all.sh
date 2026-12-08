#!/usr/bin/env bash
# One shot: everything except the Windows export. ~15-20 min.
set -euo pipefail
cd "$(dirname "$0")"
./00-prereqs.sh
./01-clusters.sh
./02-flux.sh
./03-opencost.sh
./04-workloads.sh
./05-rbac-viewer.sh
echo
echo "Setup done. Next: ./06-export-for-windows.sh <windows-user>  (if Headlamp runs on Windows)"
