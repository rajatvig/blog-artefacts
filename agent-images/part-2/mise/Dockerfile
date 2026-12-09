# mise, with what it installs kept under the home directory, which is on the
# actor's volume.
FROM base

ARG MISE_VERSION=2026.11.9
ARG MISE_AMD64_SHA256=f13f3e5ec88807e0161669b3aa07a91d84478cdf1e95b5b92b63f85a25d42395
ARG MISE_ARM64_SHA256=b8dd05af6447cee933928664982a8cb2fa646e6951cfc8539db23ce2554a7b04
ARG TARGETARCH

USER root
# libatomic1: the Node that mise downloads will not start without it.
RUN apt-get update && apt-get install -y --no-install-recommends libatomic1 \
    && rm -rf /var/lib/apt/lists/*
RUN case "${TARGETARCH}" in \
        amd64) arch=x64; checksum="${MISE_AMD64_SHA256}" ;; \
        arm64) arch=arm64; checksum="${MISE_ARM64_SHA256}" ;; \
        *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac \
    && curl -fsSL -o /usr/local/bin/mise "https://github.com/jdx/mise/releases/download/v${MISE_VERSION}/mise-v${MISE_VERSION}-linux-${arch}" \
    && echo "${checksum}  /usr/local/bin/mise" | sha256sum -c - \
    && chmod 0755 /usr/local/bin/mise

# System-wide, because the home directory is an empty volume at first. The file
# is not named config.toml here: a mise on the build machine would read it.
COPY settings.toml /etc/mise/config.toml

# mise keeps tools under $HOME/.local/share/mise, and HOME is the base's: on the
# volume. They are found through the shims on PATH, not `mise activate`, since
# an agent's shell is not interactive. MISE_YES answers prompts; it does not
# trust a config file.
ENV MISE_YES=1 \
    PATH=${HOME}/.local/share/mise/shims:${PATH}

USER 65532:65532
