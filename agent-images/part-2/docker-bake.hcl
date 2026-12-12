# docker buildx bake --push
# Nix and mise, each as a layer over each of part 1's two images: four images
# from two Dockerfiles. Both Dockerfiles say `FROM base`; this binds the name.

variable "REGISTRY" { default = "localhost:5001/agent-images" }
variable "TAG"      { default = "dev" }
variable "PLATFORM" { default = "linux/amd64,linux/arm64" }

group "default" { targets = ["nix", "mise"] }
group "nix"     { targets = ["nix-kagent", "nix-ax"] }
group "mise"    { targets = ["mise-kagent", "mise-ax"] }
# Not in the default group: docker buildx bake --push both
group "both"    { targets = ["nix-mise-kagent", "nix-mise-ax"] }

target "layer" {
  name      = "${tool}-${runtime}"
  platforms = split(",", PLATFORM)
  matrix = {
    tool    = ["nix", "mise"]
    runtime = ["kagent", "ax"]
  }
  context = tool
  # Part 1's image, or any image that keeps its contract: uid 65532, and HOME
  # on the volume.
  contexts = { base = "docker-image://${REGISTRY}/${runtime}:${TAG}" }
  tags     = ["${REGISTRY}/${runtime}-${tool}:${TAG}"]
}

# Both tools in one image, with no Dockerfile of its own: the mise layer again,
# with `base` bound to the Nix image. mise goes on last so its shims lead PATH.
target "combined" {
  name      = "nix-mise-${runtime}"
  platforms = split(",", PLATFORM)
  matrix    = { runtime = ["kagent", "ax"] }
  context   = "mise"
  contexts  = { base = "target:nix-${runtime}" }
  tags      = ["${REGISTRY}/${runtime}-nix-mise:${TAG}"]
}
