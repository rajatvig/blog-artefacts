# syntax=docker/dockerfile:1
# A rootless Docker daemon that starts on demand inside an Agent Substrate
# actor, as a layer over any Ubuntu 24.04 image whose user is uid 65532:
#   eval "$(start-rootless-docker)"
# Nothing starts it at boot.

# newuidmap and newgidmap from a shadow release that gives up euid 0 before it
# opens the id map. Ubuntu 24.04 ships 4.13, which opens it as root, and root
# in an actor has no DAC_OVERRIDE, so that open is refused.
FROM ubuntu AS shadow
ARG SHADOW_VERSION=4.17.4
ARG SHADOW_SHA256=554801054694ff7d8a7abdf0d6ece34e2f16e111673cc01b8c9ee1278451181e
RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates curl gcc libc6-dev libcap-dev make pkg-config xz-utils
RUN cd /tmp \
    && curl -fsSL -o shadow.tar.xz "https://github.com/shadow-maint/shadow/releases/download/${SHADOW_VERSION}/shadow-${SHADOW_VERSION}.tar.xz" \
    && echo "${SHADOW_SHA256}  shadow.tar.xz" | sha256sum -c - \
    && tar -xf shadow.tar.xz && cd "shadow-${SHADOW_VERSION}" \
    && ./configure --disable-nls --disable-shared --disable-man --without-libbsd --without-selinux \
        --without-audit --without-libpam --without-acl --without-attr --without-tcb --without-nscd --without-sssd \
    && make -C lib && make -C src newuidmap newgidmap \
    && install -D -m 0755 -t /out src/newuidmap src/newgidmap

FROM base

ARG TARGETARCH
ARG DOCKER_VERSION=29.9.3
ARG DOCKER_AMD64_SHA256=3fb5d1f13014c18cc54945bc177c58a9056a482dada031e17d12cf2e6922c973
ARG DOCKER_ARM64_SHA256=1b27fd739378ef938401e81ce5afb73b7ad7432d4f598814a9ff5f826bb464d2
ARG DOCKER_ROOTLESS_AMD64_SHA256=c41b7194dca722fe929bc0225fc87f3166c97e67d50a521533b0b23f3c79a466
ARG DOCKER_ROOTLESS_ARM64_SHA256=867bbb01a3df1566681ccf53da8255434d4ca2cc84a304111604b6ee6130c349
ARG BUILDX_VERSION=0.38.1
ARG BUILDX_AMD64_SHA256=e25d5cd675092bb5d1d03632fdc46cdf3fede7b514dc5f023a105e00d3ce5ad4
ARG BUILDX_ARM64_SHA256=3b83b3731916ba433feccaaa689fe5bcdc81c641d92c8e6c2ea865dfa141c97a


USER root
# For the daemon: its network, and what its scripts call.
RUN apt-get update && apt-get install -y --no-install-recommends \
        iproute2 iptables procps slirp4netns \
    && rm -rf /var/lib/apt/lists/*

# Docker's static binaries: the client, the daemon and its runtime, rootlesskit,
# and buildx for `docker build`.
RUN case "${TARGETARCH}" in \
        amd64) arch=x86_64; docker_sum="${DOCKER_AMD64_SHA256}"; rootless_sum="${DOCKER_ROOTLESS_AMD64_SHA256}"; buildx_sum="${BUILDX_AMD64_SHA256}" ;; \
        arm64) arch=aarch64; docker_sum="${DOCKER_ARM64_SHA256}"; rootless_sum="${DOCKER_ROOTLESS_ARM64_SHA256}"; buildx_sum="${BUILDX_ARM64_SHA256}" ;; \
        *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac \
    && plugins=/usr/local/lib/docker/cli-plugins \
    && mkdir -p "${plugins}" \
    && cd /tmp \
    && curl -fsSL -o docker.tgz "https://download.docker.com/linux/static/stable/${arch}/docker-${DOCKER_VERSION}.tgz" \
    && echo "${docker_sum}  docker.tgz" | sha256sum -c - \
    && curl -fsSL -o rootless.tgz "https://download.docker.com/linux/static/stable/${arch}/docker-rootless-extras-${DOCKER_VERSION}.tgz" \
    && echo "${rootless_sum}  rootless.tgz" | sha256sum -c - \
    && tar -xzf docker.tgz --strip-components=1 -C /usr/local/bin \
        docker/docker docker/dockerd docker/containerd docker/containerd-shim-runc-v2 docker/runc docker/docker-init docker/docker-proxy \
    && tar -xzf rootless.tgz --strip-components=1 -C /usr/local/bin docker-rootless-extras/rootlesskit \
    && rm docker.tgz rootless.tgz \
    && curl -fsSL -o "${plugins}/docker-buildx" "https://github.com/docker/buildx/releases/download/v${BUILDX_VERSION}/buildx-v${BUILDX_VERSION}.linux-${TARGETARCH}" \
    && echo "${buildx_sum}  ${plugins}/docker-buildx" | sha256sum -c - \
    && chmod 0755 /usr/local/bin/docker "${plugins}/docker-buildx"

# The subordinate ids newuidmap may map for the agent user.
RUN echo "agent:100000:65536" > /etc/subuid \
    && echo "agent:100000:65536" > /etc/subgid

# Setuid root, and off PATH: only start-rootless-docker puts them there.
COPY --from=shadow --chown=root:root --chmod=4755 /out/newuidmap /out/newgidmap /usr/local/libexec/rootless-idmap/
COPY --chmod=0755 start-rootless-docker.sh /usr/local/bin/start-rootless-docker

USER 65532:65532
