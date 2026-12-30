# ova-pi

Image `ova-pi` for Pi Roam 1.12.0, one level above the ova repo. Secrets are environment variables or a mounted key. Never bake a token, a key, or a copied Pi data directory into the image.

## What starts ready

On an empty volume the entrypoint clones `git@github.com:khatam-ai/ova.git` into `/home/pi/Projects/khatam-ai/ova` and writes `pi.json` so new sessions start in that folder on This device, on Grok (`grok-4.7`, thinking `high`, overridable with `PI_MODEL` and `PI_THINKING`). The clone stays under the container user's home, which is what the project picker can see, and outside Pi's data directory, which agents are told not to touch.

`models.json` keeps an xAI provider with no API key. A key would bill xAI separately from a SuperGrok subscription. After the first start, an owner signs that provider in from its Settings (Sign in with SuperGrok or X Premium). Pi shows a device code and a URL; approve it in a browser with the subscribed account. Until that sign-in, Grok calls have no credential. Model calls go through billion-context on `127.0.0.1:8787` (`bili start`). Pi Roam does not load pi.dev extensions, so the image uses the package's proxy, not an in-process plugin.

Pi has no file that creates a project or a session. Both appear after the first owner signs in. New project: folder `/home/pi/Projects/khatam-ai/ova` (`~/Projects/khatam-ai/ova` in the container). The first session opened there is already the Grok agent, in that checkout. That is the place for the pipeline setup. Do not point a project at `/home/pi/.pi`. That directory is the Pi's data. Its parent must stay writable by `pi`: the sign-in vault key is created beside it, and `/var/lib` is not.

## GitHub login

An SSH deploy key is enough to clone, fetch, and push. It cannot list or close GitHub Project items, and it cannot see Actions.

`GH_TOKEN` is the credential for that. `gh` is in the image and reads the variable itself (`gh issue`, `gh project`, `gh run list` / `gh run watch`). A classic PAT with `repo`, `project`, and `workflow` covers commits over HTTPS, tickets, Projects, and pipeline status. A fine-grained token works for the repo and Actions; Projects still often need the classic `project` scope. Prefer a bot user or a GitHub App token over a personal owner token. The agent can read this variable. That is the access you are giving it.

Clone uses `git@github.com:` when `GITHUB_SSH_KEY_B64` or `/run/secrets/github_ssh_key` is set. That key does not grant GitHub Projects or Actions. Those need `GH_TOKEN`, which `gh` reads from the environment. If only `GH_TOKEN` is set, git rewrites `git@github.com:` to HTTPS and `gh auth setup-git` supplies the token. It is not written into `~/.gitconfig`. The entrypoint drops `GITHUB_SSH_KEY_B64` from the process environment after writing the key file. The file is still on disk for git.

Pi's own `mcp.json` does not expand `${GH_TOKEN}` and refuses credentials in an agent's file. Do not put the token there. The official GitHub MCP server is a person signing in once (OAuth, kept by Pi). Agents cannot complete that sign-in. Use it later if you want MCP tools; `gh` is what works unattended.

## nginx

`0.0.0.0` is the listen address inside the container so nginx can reach it. Do not publish port 8799 on the host. The hop is clear text, including sign-in tokens.

```nginx
proxy_set_header Host $http_host;
proxy_http_version 1.1;
proxy_set_header Upgrade $http_upgrade;
proxy_set_header Connection "upgrade";
proxy_pass http://ova-pi:8799;
```

`PI_PUBLIC_HOST` must be the host nginx sends (`pi.example.com` or `pi.example.com:443`).

The image has git, `gh`, a compiler, Python 3, Node, and rootless Podman. `docker` is Podman. It does not mount the host socket. The outer container is privileged so nested `podman run` can open `/dev/net/tun`, write `ping_group_range`, and mount `proc`. That is not the host daemon. Podman uses one uid mapping. Image extracts ignore chown errors. Pulled images stay in the `podman-data` volume.
