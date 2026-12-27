def valid_hostname:
  (contains("*") or contains("clusters.kupe.cloud") | not)
  and (
    endswith("--example--example-tenant.kupe.run")
    or (
      (contains("--") | not)
      and test("\\A[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\\.kupe\\.run\\z")
    )
  );

def invalid_route_hostnames:
  select(.kind == "HTTPRoute") | .metadata.name as $route |
  .spec.hostnames[]? |
  select(valid_hostname | not) |
  "HTTPRoute \($route): invalid hostname \(.)";
