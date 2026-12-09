# syntax=docker/dockerfile:1
# The least an Agent Substrate actor needs from an image: a shell, the tools an
# agent's shell is expected to have, and a non-root user whose home is where
# the durable volume is mounted.
FROM ubuntu

RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates curl git jq less unzip xz-utils \
    && rm -rf /var/lib/apt/lists/*

# uid 65532, the user kagent's own runtime images run as. Its home is /data,
# where kagent mounts the volume; nothing is there until the actor starts.
RUN groupadd -g 65532 agent \
    && useradd -u 65532 -g agent -d /data -s /bin/bash -M agent \
    && mkdir -p /data \
    && chown agent:agent /data

ENV HOME=/data \
    LANG=C.UTF-8

USER 65532:65532
WORKDIR /data
CMD ["/bin/bash"]
