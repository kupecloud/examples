# Kupe examples

Example deploy configurations for [Kupe Cloud](https://kupe.cloud). Each
example works on a Kupe cluster as it is, once you fill in the placeholders
its README lists.

| Example | What it shows |
| --- | --- |
| [`gitops/hello-kupe`](gitops/hello-kupe/) | Deploy the hello-kupe game from Git with managed Argo CD, and change it with a commit |
| [`gitops/hello-kupe-named`](gitops/hello-kupe-named/) | Deploy hello-kupe at a kupe.run name you claim |

The [Kupe docs](https://docs.kupe.cloud) cover each step in full.

## Checks

`scripts/check-gitops.sh` renders each GitOps example as Argo CD does, with
its `Application`'s patches and sample values for the placeholders. It
validates the result against the Kubernetes, Argo CD and Gateway API schemas
and checks each pod against the rules a Kupe cluster enforces. It needs Go
and `jq`. Pull requests run it with the other
[pre-commit](https://pre-commit.com) hooks:

```bash
pre-commit install
pre-commit run --all-files --hook-stage manual
```
