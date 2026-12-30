# ova-pi: Pi Roam for Dockhand. Secrets stay in the environment or a mounted key, never in this image.
FROM node:26-bookworm

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    git \
    openssh-client \
    python3 \
    build-essential \
  && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
    -o /usr/share/keyrings/githubcli-archive-keyring.gpg \
  && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    > /etc/apt/sources.list.d/github-cli.list \
  && apt-get update \
  && apt-get install -y --no-install-recommends \
    gh \
    podman \
    fuse-overlayfs \
    uidmap \
    slirp4netns \
    catatonit \
    iptables \
  && rm -rf /var/lib/apt/lists/* \
  && ssh-keyscan -t ed25519 github.com > /etc/ssh/ssh_known_hosts \
  && ln -sf /usr/bin/podman /usr/local/bin/docker

RUN npm install -g @earendil-works/pi-roam@1.12.0 billion-context \
  && pi-roam --help >/dev/null \
  && gh --version \
  && bili --help >/dev/null

RUN useradd --create-home --shell /bin/bash pi \
  && mkdir -p /home/pi/.pi /home/pi/Projects/khatam-ai/ova /home/pi/.local/share/containers /home/pi/.config/containers \
  && sed -i '/^pi:/d' /etc/subuid /etc/subgid \
  && printf '%s\n' \
    '[storage]' \
    'driver = "overlay"' \
    'graphroot = "/home/pi/.local/share/containers/storage"' \
    '' \
    '[storage.options]' \
    'ignore_chown_errors = "true"' \
    '' \
    '[storage.options.overlay]' \
    'mount_program = "/usr/bin/fuse-overlayfs"' \
    > /home/pi/.config/containers/storage.conf \
  && printf '%s\n' \
    '[engine]' \
    'cgroup_manager = "cgroupfs"' \
    'events_logger = "file"' \
    > /home/pi/.config/containers/containers.conf \
  && chown -R pi:pi /home/pi

COPY entrypoint.sh /usr/local/bin/pi-roam-entrypoint
RUN chmod 755 /usr/local/bin/pi-roam-entrypoint

WORKDIR /home/pi
ENV HOME=/home/pi \
    PI_DIR=/home/pi/.pi \
    PI_LISTEN=0.0.0.0 \
    PI_PORT=8799 \
    OVA_DIR=/home/pi/Projects/khatam-ai/ova

VOLUME /home/pi/.pi
VOLUME /home/pi/Projects/khatam-ai/ova
VOLUME /home/pi/.local/share/containers
EXPOSE 8799
ENTRYPOINT ["pi-roam-entrypoint"]
