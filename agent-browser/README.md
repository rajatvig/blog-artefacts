# A headless browser in an agent's sandbox

A layer that adds headless Chromium, Node and Playwright to an agent image for [Agent Substrate](https://github.com/agent-substrate/substrate), with the objects that run it from [kagent](https://github.com/kagent-dev/kagent) and from [AX](https://github.com/google/ax).

| File | What it is |
|---|---|
| `browser/Dockerfile` | The layer. `FROM base` is an agent image: uid 65532, `HOME` on the volume |
| `browser/trust-egress-ca` | Puts the egress gateway's CA where Chromium reads it. Run once in a sandbox |
| `browser/check/` | A page with no file from another host, and a Playwright script that drives it |
| `docker-bake.hcl` | Builds the layer over a kagent image and an AX image |
| `kagent.yaml` | An EgressPolicy, a Harness and an Agent |
| `ax.yaml` | A Gateway and a Task that runs the check with no model |

```sh
docker buildx bake --push            # REGISTRY, TAG and PLATFORM are variables
docker buildx imagetools inspect localhost:5001/agent-images/kagent-browser:dev   # the digest for the manifests
```

The check, in any sandbox on the image:

```sh
node /opt/browser-check/check.js /data/workspace https://api.github.com/zen
trust-egress-ca
node /opt/browser-check/check.js /data/workspace https://api.github.com/zen
```

The first run fails its last step with `net::ERR_CERT_AUTHORITY_INVALID`; the second passes.
