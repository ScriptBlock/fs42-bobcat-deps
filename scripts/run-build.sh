#!/usr/bin/env bash
# Build the builder image, then run the full build inside a container.
# Sources + Qt tree land in ./work, wheels in ./dist (both git-ignored).
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE="fs42-bobcat-builder:24.04"

echo ">> building image $IMAGE"
docker build -t "$IMAGE" -f "$REPO/docker/Dockerfile.builder" "$REPO/docker"

echo ">> running full build in container"
docker run --rm \
    -v "$REPO":/work \
    -w /work \
    "$IMAGE" \
    bash scripts/build-all.sh
