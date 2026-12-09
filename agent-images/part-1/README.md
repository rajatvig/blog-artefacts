# Part 1: a custom image, on kagent and on AX

A base image that keeps to what an Agent Substrate actor expects (a non-root user, home on the volume), and one thin layer for each of kagent and AX.

```sh
docker buildx bake --push                 # base, kagent, ax
kubectl apply -f kagent.yaml              # an EgressPolicy, a Harness and an Agent
ax apply -f ax.yaml && ax resume task hello
ax ssh hello -- cat /workspace/hello.log
```

| File | Holds |
|---|---|
| `base/Dockerfile` | Ubuntu, a few tools, user `agent` (uid 65532), `HOME=/data` |
| `kagent/Dockerfile` | The base plus kagent's runtime at `/app` |
| `ax/Dockerfile` | The base with `HOME` under `/workspace` |
| `docker-bake.hcl` | The three targets, with Ubuntu and kagent's runtime pinned by digest |
| `kagent.yaml`, `ax.yaml` | The same small job on each: clone a repository, try a host that is not allowed, leave a note |

Set `KAGENT_RUNTIME` to the digest of the runtime image your kagent runs, and `PLATFORM` to build for one architecture.
