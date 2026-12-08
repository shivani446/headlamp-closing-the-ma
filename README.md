# Closing the Ma (間): Filling the Gaps in Kubernetes Visibility with Headlamp

Demo kit for the talk by **Shivani Rathod** and **Rushabh Shah** at **Open Source Summit Japan 2026** (Tokyo, December 2026).

> In Japanese, *Ma* (間) is the space between things: a gap that exists not because something is missing, but because nothing has filled it yet.
> This repo shows how [Headlamp](https://headlamp.dev) and its plugins put Flux reconciliation state, OpenCost data and cluster state into one operator view.

Everything runs locally on two [kind](https://kind.sigs.k8s.io) clusters. No cloud account and no Git token needed.

```
kind-staging  podinfo 6.5.x   frontend ×1   Flux · Prometheus · OpenCost
kind-prod     podinfo 7.x     frontend ×3   Flux · Prometheus · OpenCost
              + legacy-batch (NOT in Git) + prod-viewer (read-only user)
              + Headlamp in-cluster with 8 plugins
              + cert-manager · Kyverno · KEDA · Velero + MinIO (optional)
```

## What's inside

| Path | What it is |
|---|---|
| `00`–`06-*.sh`, `setup-all.sh` | Core setup: tools, clusters, Flux, Prometheus + OpenCost, workloads, read-only user, kubeconfig export |
| `07-headlamp-incluster.sh` | Headlamp in-cluster via Helm, with `-enable-dynamic-clusters` |
| `08-incluster-plugins.sh` | Plugins for in-cluster Headlamp via the chart's `pluginsManager` sidecar |
| `09-ecosystem.sh` | Real backends for the plugin tour: cert-manager, Kyverno, KEDA, Velero + MinIO, each with an example object |
| `ma-plugin/` | Our custom Headlamp plugin (source + prebuilt `dist/main.js`) |
| `demo/` | Break/fix and drift scripts used live on stage |
| `manifests/` | All YAML the scripts apply |

## ma-plugin: three extension points, three gaps

| Extension point | What it adds | Gap it closes |
|---|---|---|
| `registerAppBarAction` | Red **PROD** / orange **STAGING** badge in the top bar | "Which cluster am I in?" |
| `registerResourceTableColumnsProcessor` | **GitOps** column on Deployments: `ks/<name>`, `hr/<name>` or **Not in Git** | "Is this even in Git?" |
| `registerDetailsViewSection` | **Ma (間) · GitOps** section: Flux owner, Ready, revision, suspended | "Did Flux actually reconcile it?" |

The column reads only the labels Flux already stamps on objects (`kustomize.toolkit.fluxcd.io/name`, `helm.toolkit.fluxcd.io/name`), so it costs zero extra API calls. The details section makes one `ApiProxy.request` to the owning Flux object. See [`ma-plugin/README.md`](ma-plugin/README.md) to install or build it.

## Quick start

Requirements: Linux or WSL2 with Docker (Docker Desktop with WSL integration on Windows), **6 GB+ RAM for Docker**, and [Headlamp Desktop](https://headlamp.dev).

```bash
git clone https://github.com/<you>/<this-repo>.git && cd <this-repo>
chmod +x *.sh demo/*.sh
./setup-all.sh                 # ~20 min: clusters, Flux, Prometheus, OpenCost, workloads, read-only user
./06-export-for-windows.sh     # only if Headlamp Desktop runs on Windows

# optional
./07-headlamp-incluster.sh     # Headlamp in-cluster on kind-prod
./08-incluster-plugins.sh      # 8 plugins for it, declared in Helm values
./09-ecosystem.sh              # cert-manager, Kyverno, KEDA, Velero for the plugin tour
```

Everything uses its own kubeconfig, `~/.kube/headlamp-demo.yaml`; run `source env.sh` to use kubectl against the demo clusters.

Then in **Headlamp Desktop**:
1. **Home → Add Cluster → Load from KubeConfig** → the exported file → tick `kind-staging`, `kind-prod`, `prod-viewer`.
2. **Plugin Catalog** → open each plugin → **Install**: Flux, OpenCost, Velero, Kyverno, cert-manager, KEDA. Reload.
3. Copy `ma-plugin/dist/main.js` and `ma-plugin/package.json` into the Headlamp plugins folder (`ma-plugin/README.md`), restart Headlamp.

OpenCost needs 15–30 minutes of data before costs appear.

## The demos

| Demo | Shows | How |
|---|---|---|
| A | Headlamp without plugins: map, logs/exec, RBAC-aware UI | Open `prod-viewer`: Edit/Scale/Delete disappear |
| B | Multi-cluster drift | Select staging + prod together: podinfo 6.5.x vs 7.x, frontend 1 vs 3 replicas |
| C | ma-plugin | Deployments → GitOps column. Only the Flux-managed apps are in Git |
| D | Flux plugin | `./demo/break-flux.sh` → Kustomization goes red with its reason → `./demo/fix-flux.sh` |
| E | OpenCost + Prometheus | Cost column on Namespaces/Deployments; GitOps + cost + metrics on one page |
| F | Desktop vs in-cluster | `./demo/open-incluster.sh` → http://localhost:8080 → log in with `~/headlamp-token.txt` |

Optional: `./demo/drift-image.sh` makes a manual "hotfix" on prod and lets Flux restore the Git version.

## Lessons learned while building this

Real problems we hit, kept here because they're useful:

- **`context deadline exceeded` from `flux create kustomization`** hid the real cause: podinfo 6.0.x ships an `autoscaling/v2beta2` HPA that current Kubernetes no longer serves. Headlamp's Flux view shows the actual reason on the Kustomization.
- **Slow networks:** large images (Prometheus is ~116 MB) can time out in-cluster pulls. The scripts pull once with Docker and import into the kind node.
- **`kind load docker-image` fails** with `content digest ... not found` for multi-arch images under Docker Desktop's containerd store. Workaround used here: `docker save --platform linux/amd64 … | docker exec -i <node> ctr -n k8s.io images import --platform linux/amd64 -`.
- **RBAC name collision:** the Headlamp Helm chart already creates a ClusterRoleBinding called `headlamp-admin` for its own ServiceAccount. Ours silently didn't apply, so the token logged in but saw nothing. Our binding is now `demo-headlamp-admin`.
- **Port-forwards die with their pod.** After a `helm upgrade` replaces the Headlamp pod, restart `./demo/open-incluster.sh`.
- **Custom plugins in-cluster** can't be copied into a folder the way they can on Desktop: the plugin manager installs from Artifact Hub, so a private plugin needs publishing or a custom image.

## Troubleshooting

| Problem | Fix |
|---|---|
| Flux step times out | Check `kubectl --context kind-prod get pods -A`; when pods are Running, re-run the same script (all scripts are idempotent). |
| Cost column empty | Wait 15–30 min. Check `kubectl --context kind-prod -n opencost logs deploy/opencost -c opencost`. |
| Pods Pending | Raise Docker's RAM to 6–8 GB. |
| `context "kind-prod" does not exist` | Run `source env.sh` first. |
| In-cluster Headlamp "Unauthorized" | Copy the token without line breaks: `tr -d '\n' < ~/headlamp-token.txt \| clip.exe` (WSL), log out, paste again. |
| prod-viewer token expired | Re-run `./05-rbac-viewer.sh` and `./06-export-for-windows.sh`. |

## Cleanup

```bash
./cleanup.sh    # deletes both kind clusters and the demo kubeconfig
```

## Credits

- [Headlamp](https://github.com/kubernetes-sigs/headlamp) (Kubernetes SIG UI) and the [official plugins](https://github.com/headlamp-k8s/plugins)
- [Flux](https://fluxcd.io), [OpenCost](https://www.opencost.io), [podinfo](https://github.com/stefanprodan/podinfo) by Stefan Prodan
- Demo credentials in this repo (MinIO, tokens) are for throwaway local clusters only.
