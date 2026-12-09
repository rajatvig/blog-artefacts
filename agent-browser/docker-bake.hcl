# docker buildx bake --push
# The browser layer over two agent images, one for kagent and one for AX. The
# Dockerfile says `FROM base`; this binds the name.

variable "REGISTRY" { default = "localhost:5001/agent-images" }
variable "TAG"      { default = "dev" }
variable "PLATFORM" { default = "linux/amd64,linux/arm64" }

group "default" { targets = ["browser"] }
group "browser" { targets = ["browser-kagent", "browser-ax"] }

target "browser" {
  name      = "browser-${runtime}"
  platforms = split(",", PLATFORM)
  matrix    = { runtime = ["kagent", "ax"] }
  context   = "browser"
  # Any agent image that runs on the platform: uid 65532, HOME on the volume.
  contexts = { base = "docker-image://${REGISTRY}/${runtime}:${TAG}" }
  tags     = ["${REGISTRY}/${runtime}-browser:${TAG}"]
}
