#!/usr/bin/env bash
# Install the Pi settings from config.env on the Pi, switch it to our bootc image and reboot.
# Usage: scripts/deploy.sh <pi-host> [ssh-user]
set -euo pipefail
cd "$(dirname "$0")/.."

HOST="${1:?usage: $0 <pi-host> [ssh-user]}"
USER_="${2:-root}"
IMAGE="${IMAGE:-ghcr.io/tino376dev/rpi5-bootc:latest}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/rpi}"
SSH=(ssh -i "$SSH_KEY" "$USER_@$HOST")

[[ -f config.env ]] || { echo "config.env missing (see config.env.example)" >&2; exit 1; }

# Only these keys are sent to the Pi; everything else (e.g. Wi-Fi creds for flashing) stays local
PI_KEYS='TS_AUTHKEY|TS_HOSTNAME|TS_UP_ARGS|HOSTNAME_STATIC'
pi_config=$(grep -E "^($PI_KEYS)=" config.env || true)
[[ -n "$pi_config" ]] || { echo "no Pi settings ($PI_KEYS) found in config.env" >&2; exit 1; }

SUDO=""
[[ "$USER_" != root ]] && SUDO="sudo"

"${SSH[@]}" "$SUDO install -d -m 700 /etc/rpi5 && $SUDO tee /etc/rpi5/config.env >/dev/null && $SUDO chmod 600 /etc/rpi5/config.env" <<<"$pi_config"
echo "Installed /etc/rpi5/config.env on $HOST"

# --apply reboots the Pi, which drops the SSH connection
"${SSH[@]}" "$SUDO bootc switch --apply $IMAGE" || true
echo "Rebooting $HOST into $IMAGE; Tailscale will come up on boot."
