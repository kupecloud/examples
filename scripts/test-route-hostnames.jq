include "route-hostnames";

[
  ["hello-kupe--example--example-tenant.kupe.run", true],
  ["myshop.kupe.run", true],
  ["my-shop.kupe.run", true],
  ["a.kupe.run", true],
  [("a" * 63 + ".kupe.run"), true],
  [("a" * 64 + ".kupe.run"), false],
  ["my--shop.kupe.run", false],
  ["hello-kupe--other--example-tenant.kupe.run", false],
  ["*.kupe.run", false],
  ["*.hello-kupe--example--example-tenant.kupe.run", false],
  ["kupe.run", false],
  ["foo.myshop.kupe.run", false],
  ["-myshop.kupe.run", false],
  ["myshop-.kupe.run", false],
  ["myshop.example.clusters.kupe.cloud", false]
][] |
.[0] as $host | .[1] as $valid |
({kind: "HTTPRoute", metadata: {name: "example"}, spec: {hostnames: [$host]}}
  | [invalid_route_hostnames] | length == 0) as $accepted |
if $accepted == $valid then empty
else error("hostname \($host): expected accepted=\($valid), got \($accepted)")
end
