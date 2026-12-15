# Deploy hello-kupe with Argo CD

Deploy [hello-kupe](https://github.com/kupecloud/hello-kupe), a small memory
game, to a Kupe cluster with managed Argo CD. Git holds the manifests. Argo CD
applies them and keeps the cluster in step with every commit.

| File | What it is |
| --- | --- |
| `deployment.yaml` | The game: one replica of the signed `ghcr.io/kupecloud/hello-kupe` image, pinned to its digest |
| `service.yaml` | A `ClusterIP` Service in front of the pods |
| `httproute.yaml` | The game's HTTPS address |
| `kustomization.yaml` | The list of files Argo CD applies |
| `application.yaml` | The Argo CD `Application` you apply to your cluster |

## Before you start

* A Kupe cluster that reads **Running**, and the **admin** role in your tenant.
* `kubectl` with your cluster's kubeconfig
  ([Cluster access](https://docs.kupe.cloud/platform/cluster-access/)).

## Deploy it

1. Fill in the placeholders in `application.yaml`:

   | Placeholder | Value |
   | --- | --- |
   | `<tenant>` | Your tenant name |
   | `<cluster>` | Your cluster name |
   | `<argocd-cluster-name>` | The cluster's **NAME** in Argo CD, under **Settings**, **Clusters**. Copy it exactly. |

   Your cluster's **Endpoint** in the console reads
   `https://<cluster>.<tenant>.clusters.kupe.cloud`.

   The part of the address before `.kupe.run` is one DNS label of at most 63
   characters. `hello-kupe--` and `--` use 14 of them, so your cluster and
   tenant names together can be at most 49 characters.

2. Apply it to your cluster:

   ```bash
   kubectl --kubeconfig <kubeconfig> apply -f application.yaml
   ```

3. Open Argo CD from the console's app switcher. The `hello-kupe` application
   turns **Synced** and **Healthy**. Then open the game:

   ```text
   https://hello-kupe--<cluster>--<tenant>.kupe.run
   ```

`kubectl get application -n argocd` shows no status on a Kupe cluster. Look in
Argo CD, or run `kubectl get deploy,pods -n hello-kupe`.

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
kubectl --kubeconfig <kubeconfig> delete namespace hello-kupe
```
