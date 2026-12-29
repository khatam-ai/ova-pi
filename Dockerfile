# ova-pi: Pi Roam for Dockhand. Secrets stay in the environment, never in this image.
FROM node:26-bookworm

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    git \
    openssh-client \
    python3 \
    build-essential \
  && rm -rf /var/lib/apt/lists/*

RUN npm install -g @earendil-works/pi-roam@1.12.0 \
  && pi-roam --help >/dev/null

RUN useradd --create-home --shell /bin/bash pi \
  && mkdir -p /var/lib/pi \
  && chown -R pi:pi /var/lib/pi

COPY entrypoint.sh /usr/local/bin/pi-roam-entrypoint
RUN chmod 755 /usr/local/bin/pi-roam-entrypoint

USER pi
WORKDIR /home/pi
ENV HOME=/home/pi \
    PI_DIR=/var/lib/pi \
    PI_LISTEN=0.0.0.0 \
    PI_PORT=8799

VOLUME /var/lib/pi
EXPOSE 8799
ENTRYPOINT ["pi-roam-entrypoint"]
