#!/usr/bin/env bash
# Build a fresh image (pulling the latest caddy:2-alpine base) and replace the
# running container with it. Safe to re-run: every invocation is a full redeploy.
set -euo pipefail

CONTAINER_NAME="electrum-plugins-website"
IMAGE_NAME="electrum-plugins-website"
PORT_HTTP=80
PORT_HTTPS=443
VOLUME_NAME="caddy_data"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SITE_DIR="$SCRIPT_DIR/site"

trap 'rm -rf "$SITE_DIR"' EXIT

# Copy site files into build context
echo "Preparing site files..."
rm -rf "$SITE_DIR"
mkdir -p "$SITE_DIR"
cp -r "$REPO_DIR/index.html" \
      "$REPO_DIR/plugins.html" \
      "$REPO_DIR/developers.html" \
      "$REPO_DIR/robots.txt" \
      "$REPO_DIR/sitemap.xml" \
      "$REPO_DIR/llms.txt" \
      "$REPO_DIR/llms-full.txt" \
      "$REPO_DIR/css" \
      "$REPO_DIR/assets" \
      "$REPO_DIR/plugin" \
      "$SITE_DIR/"

# Build before touching the running container, so a failed build leaves the site up.
# --pull fetches the current caddy:2-alpine instead of reusing a locally cached one.
echo "Building image '${IMAGE_NAME}'..."
docker build \
    --pull \
    --no-cache \
    -f "$SCRIPT_DIR/Dockerfile" \
    -t "${IMAGE_NAME}" \
    "$SCRIPT_DIR"

if docker container inspect "${CONTAINER_NAME}" >/dev/null 2>&1; then
    echo "Replacing existing container '${CONTAINER_NAME}'..."
    docker stop "${CONTAINER_NAME}" >/dev/null
    docker rm "${CONTAINER_NAME}" >/dev/null
fi

echo "Starting container '${CONTAINER_NAME}'..."
docker run -d \
    --name "${CONTAINER_NAME}" \
    --restart unless-stopped \
    -p "${PORT_HTTP}:${PORT_HTTP}" \
    -p "${PORT_HTTPS}:${PORT_HTTPS}" \
    -v "${VOLUME_NAME}:/data" \
    "${IMAGE_NAME}"

echo "Container '${CONTAINER_NAME}' is running on ports ${PORT_HTTP} and ${PORT_HTTPS}."
