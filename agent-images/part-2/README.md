# Part 2: Nix and mise

Two layers over part 1's images. Nix is Lix, because a build by Nix fails under gVisor. mise keeps its tools under `$HOME`, which is on the volume.

```sh
docker buildx bake --push                 # four images; or name a group: nix, mise
docker buildx bake --push both            # both tools in one image: the mise layer over the Nix image
kubectl apply -f kagent.yaml              # two agents, nix-tools and mise-tools
ax apply -f ax.yaml && ax resume task nix-tools
ax ssh nix-tools -- cat /workspace/nix.log
```

| File | Holds |
|---|---|
| `nix/Dockerfile`, `nix/nix.conf` | Lix 2.95.4, single-user, with the store owned by the agent user |
| `mise/Dockerfile`, `mise/settings.toml` | mise, with settings that ignore an untrusted repository's config |
| `docker-bake.hcl` | A matrix: each tool over each of `kagent` and `ax`, and a `both` group that builds the mise layer over the Nix image |
| `kagent.yaml`, `ax.yaml` | An install of ripgrep with Nix and of Node with mise, written so that a second run shows what was kept |

What Nix installs is in `/nix/store`, on the root filesystem. Do not count on it after a suspend.
