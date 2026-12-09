# docker buildx bake --push
# Nix and mise, each as a layer over each of part 1's two images: four images
# from two Dockerfiles. Both Dockerfiles say `FROM base`; this binds the name.

variable "REGISTRY" { default = "localhost:5001/agent-images" }
variable "TAG"      { default = "dev" }
variable "PLATFORM" { default = "linux/amd64,linux/arm64" }

group "default" { targets = ["nix", "mise"] }
group "nix"     { targets = ["nix-kagent", "nix-ax"] }
group "mise"    { targets = ["mise-kagent", "mise-ax"] }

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
