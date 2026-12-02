# rpi5-bootc

A Raspberry Pi 5 running Fedora IoT, managed as a [bootc](https://bootc-dev.github.io/bootc/) image that adds Tailscale.

## Layout

| Path | Purpose |
| --- | --- |
| `Containerfile` | Image definition (Fedora IoT 45 + Tailscale) |
| `rootfs/` | Files copied into the image as-is |
| `scripts/` | Flash, push, and deploy helpers |
| `config.env.example` | Template for `config.env` (secrets, never committed or baked into the image) |
| `images/` | Downloaded Fedora raw images (ignored) |

## Usage

```sh
cp config.env.example config.env && chmod 600 config.env   # fill in values
just scan                # find the Pi on the LAN
just flash               # write images/Fedora-IoT-raw-*.raw.xz to /dev/mmcblk0
just push                # optional local build + push (gh token needs write:packages)
just deploy <pi-host>    # copy Pi settings to /etc/rpi5/config.env, bootc switch, reboot
```

## Image publishing

GitHub Actions builds and publishes the ARM64 image to
`ghcr.io/tino376dev/rpi5-bootc:latest` on pushes to `main`, weekly on Sundays,
and when manually run from the Actions tab. It also publishes a commit-specific
`sha-<commit>` tag. The workflow uses `GITHUB_TOKEN`; no personal package token
or repository secret is needed.

The workflow requires the repository `tino376dev/rpi5-bootc`. Its first run
creates the GHCR package. To let the Pi pull without registry credentials,
make the package public in the package's **Package settings** after that first
run. If it remains private, configure registry read credentials on the Pi
before deploying or upgrading.

On boot, `rpi5-tailscale-up.service` loads `/etc/rpi5/config.env` as a
systemd credential and runs `tailscale up` if the node is not logged in yet.
After a successful login (or if the node is already logged in), the one-time
`TS_AUTHKEY` is removed from the Pi's config file. Only the `TS_*` and
`HOSTNAME_STATIC` keys are sent to the Pi; Wi-Fi credentials stay local.

After a new image is published, update the Pi with `sudo bootc upgrade --apply`.
Use `just push` if you want to build and publish locally instead.
