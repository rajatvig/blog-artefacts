# Custom agent images on Agent Substrate

The files for a three-part series on building an agent's image for [Agent Substrate](https://github.com/agent-substrate/substrate) and running it from [kagent](https://github.com/kagent-dev/kagent) and from [AX](https://github.com/google/ax).

| Part | Builds | Images |
|---|---|---|
| [1](part-1/) | A small base, and a thin layer for each of kagent and AX | `kagent`, `ax` |
| [2](part-2/) | Nix (as Lix) and mise, each as a layer over part 1's images | `kagent-nix`, `ax-nix`, `kagent-mise`, `ax-mise` |
| [3](part-3/) | A rootless Docker daemon as a layer over part 1's images | `kagent-docker`, `ax-docker` |

Parts 2 and 3 take part 1's images from the registry, so build part 1 first. Neither needs the other.

## Needs

Docker with Buildx, kind and kubectl. `./lab.sh` makes the two local clusters with each project's own installer and a registry on `localhost:5001`:

```sh
./lab.sh ax        # a kind cluster with Agent Substrate and AX
./lab.sh kagent    # a kind cluster with Agent Substrate and kagent, from a checkout
./lab.sh images    # build all three parts and print the digests
./lab.sh down all  # delete both clusters; `down ax` or `down kagent` for one
```

The manifests name images by digest. After a build, put your own digests in them: `./lab.sh images` prints each one.

## Run on

kind on an arm64 Mac: kagent on Agent Substrate 1.1.0-alpha1 and AX 0.4.0 on Agent Substrate 1.0.0, both on gVisor workers. Of `lab.sh`, only `images` has been run as written. Its kagent cluster is named `kagent`; set `KAGENT_CLUSTER` if you already have one of that name.
