# ma-plugin: Closing the Ma (間)

A small Headlamp plugin used in the talk. It shows **three extension points**:

| Extension point | What it adds | Gap it closes |
|---|---|---|
| `registerAppBarAction` | Badge in the top bar: **PROD** is red, **STAGING** is orange | "Which cluster am I in?" |
| `registerResourceTableColumnsProcessor` | **GitOps** column on the Deployments list (`ks/podinfo`, `hr/frontend` or **Not in Git**) | "Is this even in Git?" |
| `registerDetailsViewSection` | **Ma (間) · GitOps** section on Deployment, StatefulSet and DaemonSet pages: owner, Ready, message, revision, suspended | "Did Flux actually reconcile it?" |

`dist/main.js` is already built, so you don't need npm on the talk laptop.

## Install into Headlamp Desktop (Windows)

1. Close Headlamp.
2. Create the folder `%APPDATA%\Headlamp\Config\plugins\ma-plugin\`.
3. Copy `dist\main.js` and `package.json` into it.
4. Start Headlamp and check **Settings → Plugins**: `ma-plugin` should be listed and enabled.

If it isn't listed, Headlamp's plugin folder is somewhere else on your version. Settings → Plugins shows the path. On Linux the folder is `~/.config/Headlamp/plugins/`.

## Develop (live reload)

```bash
npm install
npm start      # watches src/ and rebuilds; on Linux/macOS desktop it installs into the plugins dir
npm run build  # produces dist/main.js
```

## Scaffold your own (for the slide)

```bash
npx --yes @kinvolk/headlamp-plugin create my-plugin
cd my-plugin && npm start
```
