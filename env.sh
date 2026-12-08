# Shared settings for every script. Source it: `source env.sh`
# A separate kubeconfig so the demo never touches your main ~/.kube/config
export KUBECONFIG="${KUBECONFIG_DEMO:-$HOME/.kube/headlamp-demo.yaml}"

export CLUSTERS="staging prod"

# podinfo version per cluster -> creates visible version drift for the multi-cluster demo
export SEMVER_staging=">=6.5.0 <6.6.0"
export SEMVER_prod=">=6.0.0"             # latest

ctx() { echo "kind-$1"; }

say() { printf '\n\033[1;35m==> %s\033[0m\n' "$*"; }
