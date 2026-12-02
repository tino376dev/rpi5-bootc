image := env("IMAGE", "ghcr.io/tino376dev/rpi5-bootc:latest")

# Flash Fedora IoT to an SD card
flash media="/dev/mmcblk0":
    scripts/flash.sh {{media}}

# Build the arm64 bootc image locally
build:
    podman build --platform linux/arm64 -t {{image}} .

# Build and push the image to the registry
push:
    IMAGE={{image}} scripts/push.sh

# Install Pi settings from config.env on the Pi and switch it to the image
deploy host user="root":
    IMAGE={{image}} scripts/deploy.sh {{host}} {{user}}

# Find SSH hosts (and Raspberry Pis) on the local network
scan cidr="":
    scripts/scan-ssh.sh {{cidr}}
