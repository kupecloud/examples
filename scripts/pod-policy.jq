# Prints one line for each pod rule a Deployment's container breaks. The rules
# are the ones a Kupe cluster enforces (docs.kupe.cloud, Cluster Policies),
# plus CPU limits and a digest on every image: a ghcr.io/kupecloud image runs
# only when it is pinned to a signed digest.
select(.kind == "Deployment") | .metadata.name as $d | .spec.template.spec as $p |
$p.containers[] | .name as $c | (
  (select((if .securityContext.runAsNonRoot == null then $p.securityContext.runAsNonRoot else .securityContext.runAsNonRoot end) != true) | "runAsNonRoot is not true"),
  (select(.securityContext.allowPrivilegeEscalation != false) | "allowPrivilegeEscalation is not false"),
  (select((.securityContext.capabilities.drop // []) | index("ALL") | not) | "capabilities.drop has no ALL"),
  (select((.securityContext.seccompProfile.type // $p.securityContext.seccompProfile.type) != "RuntimeDefault") | "seccompProfile is not RuntimeDefault"),
  (select(.resources.requests.cpu == null or .resources.requests.memory == null) | "cpu or memory request missing"),
  (select(.resources.limits.cpu == null or .resources.limits.memory == null) | "cpu or memory limit missing"),
  (select(.image | test("@sha256:[0-9a-f]{64}$") | not) | "image is not pinned to a digest")
) | "Deployment \($d), container \($c): \(.)"
