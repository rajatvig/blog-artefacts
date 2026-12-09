# Lix, an implementation of Nix, single-user: the store belongs to the agent
# user, so there is no daemon and no root. Lix because a build by Nix fails
# under gVisor.
FROM base

ARG LIX_VERSION=2.95.4
ARG LIX_AMD64_SHA256=5cae5282f22f9129a3f08fa440287a70d6064b411a3aae9f499f20786e319d2a
ARG LIX_ARM64_SHA256=03e0c70f91728fcbd97ac7c7c1551c0d9b2a36f777556d5f5d636fd39f386c2b
ARG TARGETARCH

USER root
COPY nix.conf /etc/nix/nix.conf
RUN mkdir -m 0755 /nix && chown 65532:65532 /nix

USER 65532:65532
# Lix's release is a store and its registration, with no install script: copy
# the store, load the registration, and put Lix in a profile on PATH.
RUN case "${TARGETARCH}" in \
        amd64) system=x86_64-linux; checksum="${LIX_AMD64_SHA256}" ;; \
        arm64) system=aarch64-linux; checksum="${LIX_ARM64_SHA256}" ;; \
        *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac \
    && export HOME=/tmp/lix-install USER=agent \
    && mkdir -p "$HOME" && cd "$HOME" \
    && curl -fsSL -o lix.tar.xz "https://releases.lix.systems/lix/lix-${LIX_VERSION}/lix-${LIX_VERSION}-${system}.tar.xz" \
    && echo "${checksum}  lix.tar.xz" | sha256sum -c - \
    && tar -xJf lix.tar.xz --strip-components=1 \
    && mkdir -p /nix/store /nix/var/nix \
    && cp -R store/* /nix/store/ \
    && lix="$(echo /nix/store/*-lix-"${LIX_VERSION}")" \
    && "$lix/bin/nix-store" --load-db < .reginfo \
    && "$lix/bin/nix" profile install --profile /nix/var/nix/profiles/default "$lix" \
    && cd / && rm -rf "$HOME"

# Lix itself, then the user's own profile: what `nix profile install` adds. The
# profile is a link under HOME that points into /nix/store.
ENV PATH=${HOME}/.nix-profile/bin:/nix/var/nix/profiles/default/bin:${PATH}
