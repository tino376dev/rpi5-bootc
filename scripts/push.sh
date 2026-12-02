#!/usr/bin/env bash
# Build the arm64 bootc image with Tailscale and push it to GHCR.
set -euo pipefail
cd "$(dirname "$0")/.."

IMAGE="${IMAGE:-ghcr.io/tino376dev/rpi5-bootc:latest}"

# Requires the gh token to have write:packages (gh auth refresh -s write:packages)
gh auth token | podman login ghcr.io -u "$(gh api user -q .login)" --password-stdin

podman build --platform linux/arm64 -t "$IMAGE" .
podman push "$IMAGE"
