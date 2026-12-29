# ova-pi

Image `ova-pi` for Pi Roam 1.12.0, one level above the ova repo. Configuration and data live in the volume `/var/lib/pi` (`pi-roam --dir`), not in the image. Secrets are environment variables of the stack. Do not bake tokens, API keys, or a copied data directory into the image.

`0.0.0.0` is the listen address inside the container so another container (nginx) can reach it. Do not publish port 8799 on the host. The hop from nginx to Pi is clear text, including sign-in tokens.

nginx must send the browser `Host` and upgrade WebSockets:

```nginx
proxy_set_header Host $http_host;
proxy_http_version 1.1;
proxy_set_header Upgrade $http_upgrade;
proxy_set_header Connection "upgrade";
proxy_pass http://ova-pi:8799;
```

Set `PI_PUBLIC_HOST` to that same host name (`pi.example.com` or `pi.example.com:443`). Pi rejects any other `Host`.

The image has git, a compiler, Python 3, and Node. It does not include a Docker daemon and does not mount the host socket. Agent shells run in this container only.

First start prints an owner link in the container logs. Open it through nginx, not by publishing 8799.
