# docker buildx bake --push
# One base, and a thin layer for each of kagent and AX.

variable "REGISTRY" { default = "localhost:5001/agent-images" }
variable "TAG"      { default = "dev" }
variable "PLATFORM" { default = "linux/amd64,linux/arm64" }

# Pinned by digest, and bound to the name `ubuntu` in the Dockerfiles.
variable "UBUNTU" {
  default = "docker-image://ubuntu:24.04@sha256:562111b88caa79c71391c0c4d3c2114a7d5c35915c20561fd893cb1e07929e6b"
}

# kagent's Go ADK runtime image at 1.0.1, the source of /app. Use the digest of
# the kagent release the cluster runs.
variable "KAGENT_RUNTIME" {
  default = "ghcr.io/kagent-dev/kagent/golang-adk@sha256:d3b1151d39c529a6f921a58a995ff699963012001d2e5075f69bf613abebc24d"
}

group "default" { targets = ["kagent", "ax"] }

target "_common" {
  platforms = split(",", PLATFORM)
}

target "base" {
  inherits = ["_common"]
  context  = "base"
  contexts = { ubuntu = UBUNTU }
  tags     = ["${REGISTRY}/base:${TAG}"]
}

target "kagent" {
  inherits = ["_common"]
  context  = "kagent"
  contexts = {
    base   = "target:base"
    kagent = "docker-image://${KAGENT_RUNTIME}"
  }
  tags = ["${REGISTRY}/kagent:${TAG}"]
}

target "ax" {
  inherits = ["_common"]
  context  = "ax"
  contexts = { base = "target:base" }
  tags     = ["${REGISTRY}/ax:${TAG}"]
}
