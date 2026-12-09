#!/usr/bin/env bash
# Two local kind clusters that pull from one registry on localhost:5001, each
# made by its own project's installer:
#   ./lab.sh ax       Agent Substrate and AX, from AX's release
#   ./lab.sh kagent   Agent Substrate and kagent, from a kagent checkout
#   ./lab.sh images   build the images of all three parts and print their digests
#   ./lab.sh down ax|kagent|all   delete the cluster named, or both
# A kind cluster is found by its name. If you already have one named `kagent`,
# set KAGENT_CLUSTER to another name, or `kagent` reuses it and `down` deletes it.
# Needs Docker with Buildx, kind, kubectl, make and, for kagent, what its
# DEVELOPMENT.md lists (Go, Helm, Node.js, uv) and the GitHub CLI.
set -euo pipefail

AX_VERSION=${AX_VERSION:-v0.4.0}
KAGENT_SRC=${KAGENT_SRC:-$PWD/.kagent}
# The pull request that adds capabilities to a Harness, which part 3 needs.
# Empty once it is in a release, or for parts 1 and 2 alone.
KAGENT_PR=${KAGENT_PR:-3816}
REGISTRY=localhost:5001
KAGENT_CLUSTER=${KAGENT_CLUSTER:-kagent}

registry() {
  # The name both installers look for.
  if [ "$(docker inspect -f '{{.State.Running}}' kind-registry 2>/dev/null || true)" != true ]; then
    docker run -d --restart=always -p 127.0.0.1:5001:5000 --name kind-registry registry:2
  fi
}

ax() {
  registry
  curl -fsSL "https://github.com/google/ax/releases/download/$AX_VERSION/install.sh" | AX_VERSION=$AX_VERSION sh
  # About three minutes: a kind cluster named ax-local, Agent Substrate, AX.
  "$HOME/.ax/bin/ax" local start
}

kagent() {
  : "${OPENAI_API_KEY:?set OPENAI_API_KEY, or MODEL_PROVIDER and its key: kagent makes a ModelConfig from it}"
  registry
  [ -d "$KAGENT_SRC" ] || git clone https://github.com/kagent-dev/kagent.git "$KAGENT_SRC"
  if [ -n "$KAGENT_PR" ]; then (cd "$KAGENT_SRC" && gh pr checkout "$KAGENT_PR"); fi
  # A kind cluster, kagent's images, then Agent Substrate, a development
  # PostgreSQL and kagent.
  make -C "$KAGENT_SRC" KIND_CLUSTER_NAME="$KAGENT_CLUSTER" create-kind-cluster build kagent-cli-deploy
}

images() {
  local runtime part image
  # kagent's runtime image as the cluster runs it, so the copy of /app matches.
  runtime=$(kubectl --context "kind-$KAGENT_CLUSTER" get harness -n kagent \
    -o jsonpath='{range .items[?(@.spec.kagent)]}{.spec.workload.image}{"\n"}{end}' 2>/dev/null | head -n 1)
  if [ -n "$runtime" ]; then export KAGENT_RUNTIME=$runtime; fi
  PLATFORM="linux/$(uname -m | sed 's/x86_64/amd64/; s/aarch64/arm64/')"
  export PLATFORM
  # Part 1 first: the other two take its images from the registry.
  for part in part-1 part-2 part-3; do
    (cd "$(dirname "$0")/$part" && docker buildx bake --push)
  done
  for image in kagent ax kagent-nix ax-nix kagent-mise ax-mise kagent-docker ax-docker; do
    echo "$REGISTRY/agent-images/$image@$(docker buildx imagetools inspect "$REGISTRY/agent-images/$image:dev" | awk '$1 == "Digest:" { print $2 }')"
  done
}

down() {
  case "${1:-}" in
    ax)     "$HOME/.ax/bin/ax" local delete ;;
    kagent) kind delete cluster --name "$KAGENT_CLUSTER" ;;
    all)    down ax || true; down kagent ;;
    *)      echo "usage: $0 down ax|kagent|all" >&2; exit 2 ;;
  esac
}

case "${1:-}" in
  ax|kagent|images|down) "$@" ;;
  *) sed -n '2,11p' "$0" >&2; exit 2 ;;
esac
