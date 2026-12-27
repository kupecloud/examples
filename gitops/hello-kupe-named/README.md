# Deploy hello-kupe at a chosen kupe.run name

This example serves Hello Kupe at a short address you choose, like `myshop.kupe.run`.
Deploy the [hello-kupe](https://github.com/kupecloud/hello-kupe) memory game
to a Kupe cluster with managed Argo CD. Argo CD applies the manifests from Git
and keeps the cluster in step with every commit.

| File | What it is |
| --- | --- |
| `deployment.yaml` | The game: one replica of the signed `ghcr.io/kupecloud/hello-kupe` image, pinned to its digest |
| `service.yaml` | A `ClusterIP` Service in front of the pods |
| `httproute.yaml` | The game's HTTPS address |
| `kustomization.yaml` | The list of files Argo CD applies |
| `application.yaml` | The Argo CD `Application` you apply to your cluster |

## Before you start

* A Kupe cluster that reads **Running**, and the **admin** role in your tenant.
* The `kupe` CLI to claim the name.
* `kubectl` with your cluster's kubeconfig
  ([Cluster access](https://docs.kupe.cloud/platform/cluster-access/)).

## Deploy it

Claim the name first:

```bash
kupe run-name create <name> --cluster <cluster>
```

Then fill in the placeholders and apply:

1. Fill in the placeholders in `application.yaml`:

   | Placeholder | Value |
   | --- | --- |
   | `<name>` | The name you claimed, without `.kupe.run` |
   | `<tenant>` | Your tenant name |
   | `<argocd-cluster-name>` | The cluster's **NAME** in Argo CD, under **Settings**, **Clusters**. Copy it exactly. |

2. Apply it to your cluster:

   ```bash
   kubectl --kubeconfig <kubeconfig> apply -f application.yaml
   ```

3. Open Argo CD from the console's app switcher. The `hello-kupe-named` application
   turns **Synced** and **Healthy**. Then open the game:

   ```text
   https://<name>.kupe.run
   ```

`kubectl get application -n argocd` shows no status on a Kupe cluster. Look in
Argo CD, or run `kubectl get deploy,pods -n hello-kupe-named`.

## Change it in Git

Argo CD deploys what is in Git, so a change starts with a commit. To make your
own changes, fork this repository and set `repoURL` in `application.yaml` to
your fork. Then change `replicas` in `deployment.yaml`:

```diff
 spec:
-  replicas: 1
+  replicas: 2
```

Commit and push. Argo CD picks up the commit within about three minutes, or straight
away when you select **Refresh** on the application. The application shows
**OutOfSync**, syncs, and returns to **Synced** and **Healthy** with two pods.

Self-heal is on. A change made with `kubectl` that differs from Git is put back
to match Git.

The game keeps each game in the memory of the pod that started it. With more
than one replica, a request can reach a different pod and the game starts
again. To keep games across pods, the game needs a database: see the
[hello-kupe chart](https://github.com/kupecloud/hello-kupe#deploy-with-gitops).

## Clean up

Delete the `Application` first, so Argo CD stops recreating the game. Then
delete its namespace.

```bash
kubectl --kubeconfig <kubeconfig> delete -f application.yaml
kubectl --kubeconfig <kubeconfig> delete namespace hello-kupe-named
```
