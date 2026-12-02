FROM quay.io/fedora/fedora-iot:45

RUN curl -fsSL https://pkgs.tailscale.com/stable/fedora/tailscale.repo \
        -o /etc/yum.repos.d/tailscale.repo && \
    dnf -y install tailscale && \
    dnf clean all

COPY rootfs/ /

RUN systemctl enable tailscaled rpi5-tailscale-up && \
    bootc container lint
