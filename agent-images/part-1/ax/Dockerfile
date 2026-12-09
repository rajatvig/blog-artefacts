# The base for an AX task. It holds no AX binary: AX mounts its runner into
# every task and starts it in place of the image's own command.
FROM base

USER root
RUN mkdir -p /workspace && chown agent:agent /workspace

# /workspace is the one volume a task has, so the home moves there.
ENV HOME=/workspace/.home

USER 65532:65532
WORKDIR /workspace
