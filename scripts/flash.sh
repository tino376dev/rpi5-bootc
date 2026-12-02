#!/usr/bin/env bash
# Flash the Fedora IoT raw image to an SD card with SSH key and Wi-Fi preconfigured.
# Usage: scripts/flash.sh [media] [image]
set -euo pipefail
cd "$(dirname "$0")/.."
source config.env

MEDIA="${1:-/dev/mmcblk0}"
IMAGE="${2:-$(ls images/Fedora-IoT-raw-*.aarch64.raw.xz | sort | tail -1)}"
SSH_PUBKEY="${SSH_PUBKEY:-$HOME/.ssh/rpi.pub}"

sudo arm-image-installer --image "$IMAGE" --media "$MEDIA" --addkey "$SSH_PUBKEY" \
    --resizefs --target none \
    --wifi-ssid "$WIFI_SSID" --wifi-pass "$WIFI_PASS" --wifi-security wpa-psk
