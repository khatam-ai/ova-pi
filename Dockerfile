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
  && apt-get install -y --no-install-recommends gh \
  && rm -rf /var/lib/apt/lists/* \
  && ssh-keyscan -t ed25519 github.com > /etc/ssh/ssh_known_hosts

RUN npm install -g @earendil-works/pi-roam@1.12.0 \
  && pi-roam --help >/dev/null \
  && gh --version

RUN useradd --create-home --shell /bin/bash pi \
  && mkdir -p /var/lib/pi /home/pi/Projects/khatam-ai/ova \
  && chown -R pi:pi /var/lib/pi /home/pi

COPY entrypoint.sh /usr/local/bin/pi-roam-entrypoint
RUN chmod 755 /usr/local/bin/pi-roam-entrypoint

WORKDIR /home/pi
ENV HOME=/home/pi \
    PI_DIR=/var/lib/pi \
    PI_LISTEN=0.0.0.0 \
    PI_PORT=8799 \
    OVA_DIR=/home/pi/Projects/khatam-ai/ova

VOLUME /var/lib/pi
VOLUME /home/pi/Projects/khatam-ai/ova
EXPOSE 8799
ENTRYPOINT ["pi-roam-entrypoint"]
