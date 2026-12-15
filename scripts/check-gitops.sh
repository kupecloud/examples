#!/usr/bin/env bash
# Render every GitOps example the way Argo CD does, with the kustomize patches
# from its application.yaml applied, and validate the result and the
# Application against the Kubernetes, Argo CD and Gateway API schemas.
set -euo pipefail

KUSTOMIZE="go run sigs.k8s.io/kustomize/kustomize/v5@v5.8.2"
YQ="go run github.com/mikefarah/yq/v4@v4.52.5"
KUBECONFORM="go run github.com/yannh/kubeconform/cmd/kubeconform@v0.8.0"
# CRD schemas, pinned to one commit of datreeio/CRDs-catalog.
CRD_SCHEMAS="https://raw.githubusercontent.com/datreeio/CRDs-catalog/784ec895547a36e548e6810b41f27baade3a0890/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json"

root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

validate() {
  $KUBECONFORM -strict -summary \
    -schema-location default -schema-location "$CRD_SCHEMAS" "$@"
}

found=0
for app in "$root"/gitops/*/application.yaml; do
  found=1
  dir="$(dirname "$app")"
  name="$(basename "$dir")"
  echo "== $name"

  # Fill the placeholders the way a reader does. Any placeholder left over is
  # one the README does not list.
  mkdir -p "$work/$name"
  sed -e 's/<tenant>/example-tenant/g' \
    -e 's/<cluster>/example/g' \
    -e 's/<argocd-cluster-name>/example-tenant--example-abc123/g' \
    "$app" > "$work/$name/application.yaml"
  if grep -n '<[a-z-]*>' "$work/$name/application.yaml"; then
    echo "::error file=$app::unknown placeholder in application.yaml" >&2
    exit 1
  fi
  filled="$work/$name/application.yaml"

  validate "$filled"

  path="$($YQ '.spec.source.path' "$filled")"
  if [ "$path" != "gitops/$name" ]; then
    echo "::error file=$app::spec.source.path is '$path', want 'gitops/$name'" >&2
    exit 1
  fi

  # A copy of the example as the base, and an overlay holding the
  # Application's patches, as Argo CD applies them.
  mkdir -p "$work/$name/overlay"
  cp -R "$dir" "$work/$name/base"
  overlay="$work/$name/overlay"
  {
    echo "apiVersion: kustomize.config.k8s.io/v1beta1"
    echo "kind: Kustomization"
    echo "resources:"
    echo "  - ../base"
    echo "patches:"
    $YQ '.spec.source.kustomize.patches // []' "$filled" | sed 's/^/  /'
  } > "$overlay/kustomization.yaml"

  $KUSTOMIZE build "$overlay" > "$overlay/rendered.yaml"
  validate "$overlay/rendered.yaml"

  $YQ -o=json -I=0 eval-all '.' "$overlay/rendered.yaml" > "$overlay/rendered.json"
  problems="$(jq -r '
    select(.kind == "HTTPRoute") | .metadata.name as $route |
    .spec.hostnames[]? |
    select((endswith("--example--example-tenant.kupe.run") | not) or
      contains("*") or contains("clusters.kupe.cloud")) |
    "HTTPRoute \($route): invalid hostname \(.)"
  ' "$overlay/rendered.json")"
  if [ -n "$problems" ]; then
    echo "::error file=$dir::$name has invalid HTTPRoute hostnames:" >&2
    echo "$problems" >&2
    exit 1
  fi

  problems="$(jq -r -f "$root/scripts/pod-policy.jq" "$overlay/rendered.json")"
  if [ -n "$problems" ]; then
    echo "::error file=$dir::$name breaks a cluster policy:" >&2
    echo "$problems" >&2
    exit 1
  fi
  echo "pod policy: ok"
done

if [ "$found" = 0 ]; then
  echo "no gitops/*/application.yaml found" >&2
  exit 1
fi
