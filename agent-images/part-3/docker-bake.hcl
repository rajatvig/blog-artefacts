# docker buildx bake --push
# A rootless Docker daemon as a layer over each of part 1's two images.

variable "REGISTRY" { default = "localhost:5001/agent-images" }
variable "TAG"      { default = "dev" }
variable "PLATFORM" { default = "linux/amd64,linux/arm64" }

group "default" { targets = ["docker-kagent", "docker-ax"] }

target "docker" {
  name      = "docker-${runtime}"
  platforms = split(",", PLATFORM)
  matrix    = { runtime = ["kagent", "ax"] }
  context   = "docker"
  contexts = {
    # Part 1's image, or any Ubuntu 24.04 image whose user is uid 65532 with
    # HOME on the volume.
    base = "docker-image://${REGISTRY}/${runtime}:${TAG}"
    # The build stage that compiles the two id-map helpers.
    ubuntu = "docker-image://ubuntu:24.04@sha256:562111b88caa79c71391c0c4d3c2114a7d5c35915c20561fd893cb1e07929e6b"
  }
  tags = ["${REGISTRY}/${runtime}-docker:${TAG}"]
}
