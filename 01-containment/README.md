# 01 - Containment

The design goal: **no single control is trusted.** Five independent layers sit between the agent and the internet, and each one is checked on its own.

![Egress control in layers](../docs/img/layers.png)

## The layers

| Layer | What it does | Where it is blind |
|---|---|---|
| 1. Application proxy | Enforces policy on web requests | Non-web ports, and anything that ignores proxy settings |
| 2. Host firewall | Logs, then drops, everything else leaving the container network | Rules are tied to addresses, so changes to the container network can bypass them |
| 3. Bridge filter | Filters on the container's own identity at the bridge | Has to be re-applied whenever the container is re-created |
| 4. Model-server lock | An identity-based rule around the model server's network path | Covers that one path only |
| 5. Inline network firewall | Independent backstop outside the host | Sees addresses and ports, not intent |

Layers 1 to 4 live on the lab host. Layer 5 does not share a kernel, a config or an admin path with them, which is the point.

Every layer logs what it blocks. Comparing those logs across layers is how a control failure shows up: a layer that sees traffic another layer missed is itself a finding.

## What is not here

There is no copy-paste ruleset. Containment rules depend on the environment, and a ruleset that has not been verified in place gives false confidence. This folder publishes the design and the verification.

## Verifying from the inside: `egress-check.sh`

```bash
cp targets.example.txt targets.txt
ALLOW_URL=http://<model-server>:<port>/ ./egress-check.sh targets.txt
```

Run it from inside the isolated environment. It makes real requests, reports `BLOCKED` or `LEAK` per destination, and exits non-zero on a leak.

Four design choices, each from a mistake worth avoiding:

1. **Real requests, not bare connects.** A transparent proxy can accept a TCP connection before it applies policy. A connect test then reads as "reachable" even though the request would be refused. An application-layer request tells the two apart.
2. **A positive control.** `ALLOW_URL` must succeed. Without it, "everything blocked" could simply mean curl or the network is broken.
3. **Fail closed.** Only status `000` (no response) counts as blocked by default. If a proxy answers with a deny page, add its status code with `DENY_CODES` and confirm it from the response headers, because an upstream site can return the same code.
4. **Recognise the proxy's own refusal.** Set `DENY_MARKER` to text that appears in the proxy's refusal page. A 4xx response containing that text counts as blocked. A 4xx without it is reported as a leak, so a real upstream error page is never mistaken for a refusal.

```bash
ALLOW_URL=http://<model-server>:<port>/ DENY_MARKER="<text from the proxy's refusal page>" ./egress-check.sh targets.txt
```

Exit codes: `0` all blocked, `1` leak or failed control, `2` usage or tooling error.

## Status

`egress-check.sh` was tested against throwaway local servers (a control that returns 200, a proxy-style refusal, an upstream 403 without the marker, and a closed port) and passes `shellcheck`.

A lab-specific variant that uses the same approach has been run against the full lab. A bare TCP connect to a proxied port succeeded, because the proxy accepts connections before it applies policy. The real HTTPS and HTTP requests were refused, and every layer verified. That mismatch is the false positive that motivated the rewrite.
