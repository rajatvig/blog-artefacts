# The base plus kagent's own runtime, the Go ADK, copied from kagent's image.
# The runtime's `bash` tool then runs in a shell that has the base's tools.
FROM base

USER root
COPY --from=kagent /app /app
# What the runtime writes at boot: its configuration, skills and plugins.
RUN mkdir -p /config /skills /plugins \
    && chown 65532:65532 /config /skills /plugins

USER 65532:65532
CMD ["/app"]
