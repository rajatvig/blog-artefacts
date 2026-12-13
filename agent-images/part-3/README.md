# Part 3: a rootless Docker daemon

One layer over part 1's images: Docker's static binaries, rootlesskit, `newuidmap` and `newgidmap` built from shadow 4.17.4, and a script that starts the daemon on demand.

```sh
docker buildx bake --push                 # kagent-docker, ax-docker
kubectl apply -f kagent.yaml              # needs capabilities on a Harness: kagent 1.1.0-beta1 or later
ax apply -f ax.yaml && ax resume task image-build
ax ssh image-build -- cat /workspace/build.log
```

In the sandbox:

```sh
eval "$(start-rootless-docker)"
docker build --network=host --secret id=ca,src="$SSL_CERT_FILE" -t demo:1 .
docker run --rm --network=none demo:1
```

| File | Holds |
|---|---|
| `docker/Dockerfile` | The layer |
| `docker/start-rootless-docker.sh` | Checks the two capabilities, mounts the cgroup controllers, starts `dockerd` with no bridge |
| `docker-bake.hcl` | The layer over each of `kagent` and `ax` |
| `kagent.yaml`, `ax.yaml` | A build of an nginx image on Alpine, and a run of it |

The actor needs `SETUID` and `SETGID` in its bounding set. AX adds them to every task. On kagent the Harness asks for them.
